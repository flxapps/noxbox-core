import 'package:drift/drift.dart';

import 'collection_tree.dart';
import 'db/library_db.dart';

/// The `scope` of a placement rule row.
abstract final class PlacementScope {
  static const collection = 'collection';
  static const file = 'file';
}

/// What placement needs to know about the library's stores.
class StorePlan {
  StorePlan({
    required this.originId,
    String? homeId,
    required Set<String> libraryStores,
    required Set<String> usable,
  }) : homeId = homeId ?? originId,
       libraryStores = {homeId ?? originId, ...libraryStores},
       usable = {homeId ?? originId, ...libraryStores, ...usable};

  /// One store, the one the library was created on: no `fileStored` row for
  /// it means the original is there.
  final String originId;

  /// The store every device starts from. The origin until the home moves, and
  /// then a store like the others for placement, which a rule may leave out.
  final String homeId;

  /// The default for a file no rule names: every library store.
  final Set<String> libraryStores;

  /// Every store a rule may send originals to. A rule that names only others,
  /// a removed store or one being removed, reads as no rule.
  final Set<String> usable;
}

/// The stores the original of a file should be in. [fileRule] is "Keep in..."
/// on the file and wins; otherwise the union of [collectionRules], one per
/// album and source folder it is in, each the rule that reaches the file
/// through that collection ([nearestRule]); otherwise every library store.
Set<String> wantedStores(
  StorePlan plan, {
  Set<String>? fileRule,
  Iterable<Set<String>> collectionRules = const [],
}) {
  if (fileRule != null) {
    final wanted = fileRule.intersection(plan.usable);
    if (wanted.isNotEmpty) return wanted;
  }
  final union = <String>{};
  for (final rule in collectionRules) {
    union.addAll(rule.intersection(plan.usable));
  }
  return union.isNotEmpty ? union : {...plan.libraryStores};
}

/// The first rule of [chain] that names a store [plan] can use, cut down to
/// those stores. Null when none does: a rule naming only removed stores, or
/// ones being removed, reads as no rule, and the one above it counts.
Set<String>? nearestRule(StorePlan plan, Iterable<Set<String>> chain) {
  for (final rule in chain) {
    final usable = rule.intersection(plan.usable);
    if (usable.isNotEmpty) return usable;
  }
  return null;
}

/// Album and folder rules over the album tree. A rule reaches the albums and
/// folders inside its collection, down to the next one with a rule of its own:
/// the nearest rule wins. The tree is [CollectionTree]'s, which every device
/// resolves alike from the same rows: loops from moves that crossed are broken
/// there, and a deleted collection hands what was inside it to its own parent.
class RuleTree {
  RuleTree(this.own, this.tree);

  /// Rules as stored, by collection, without the cleared ones.
  final Map<String, Set<String>> own;
  final CollectionTree tree;
  final _chains = <String, List<Set<String>>>{};

  /// The rules that could reach what is in [id]: its own first, then those of
  /// the collections above it, nearest first. Empty when there are none.
  List<Set<String>> chainOf(String id) {
    final known = _chains[id];
    if (known != null) return known;
    // Up to the first collection already known, then filled in going down,
    // so a deep tree is walked once however many collections it holds.
    final path = <String>[];
    final seen = <String>{};
    var above = const <Set<String>>[];
    for (String? node = id; node != null && seen.add(node);) {
      final chain = _chains[node];
      if (chain != null) {
        above = chain;
        break;
      }
      path.add(node);
      node = tree.parentOf(node);
    }
    for (final node in path.reversed) {
      final rule = own[node];
      if (rule != null) above = [rule, ...above];
      _chains[node] = above;
    }
    return above;
  }

  /// The rules above [id], nearest first: what it follows without one of its
  /// own.
  List<Set<String>> aboveOf(String id) {
    final parent = tree.parentOf(id);
    return parent == null ? const [] : chainOf(parent);
  }

  /// [id] and every collection below it that follows a rule on [id]: down to,
  /// and without, those with a rule of their own that names a store [plan]
  /// can use.
  Set<String> reachOf(String id, StorePlan plan) {
    final out = {id};
    final next = [...tree.childrenOf(id)];
    while (next.isNotEmpty) {
      final c = next.removeLast();
      if (out.contains(c)) continue;
      if (own[c]?.intersection(plan.usable).isNotEmpty ?? false) continue;
      out.add(c);
      next.addAll(tree.childrenOf(c));
    }
    return out;
  }
}

/// The stores that hold the original per [rows], `fileStored` by store id.
Set<String> heldStores(String originId, Map<String, bool> rows) => {
  for (final e in rows.entries)
    if (e.value) e.key,
  if (!rows.containsKey(originId)) originId,
};

/// A rule's stores as stored.
Set<String> parseStoreIds(String raw) =>
    raw.isEmpty ? <String>{} : raw.split(',').toSet();

/// One original and what placement says about it.
class PlacedFile {
  const PlacedFile({
    required this.id,
    required this.originalBytes,
    required this.rows,
    this.sizeBytes,
    this.contentHash,
    this.captureMs,
    this.deleted = false,
    this.fileRule,
    this.collectionRules = const {},
    this.leaving = const {},
  });

  final String id;

  /// Bytes of the encrypted object.
  final int originalBytes;

  /// Bytes and BLAKE2b-256 of the plaintext, from the metadata, null while it
  /// is not opened.
  final int? sizeBytes;
  final String? contentHash;
  final int? captureMs;

  /// Tombstoned: it should be in no store.
  final bool deleted;

  /// `fileStored` by store id.
  final Map<String, bool> rows;
  final Set<String>? fileRule;

  /// The rules that could reach it, per album and source folder it is in, by
  /// that collection's id: its own rule first, then those above it, nearest
  /// first ([RuleTree.chainOf]). Only collections some rule reaches.
  final Map<String, List<Set<String>>> collectionRules;

  /// Copies that wait out their time before they leave, by store: when it
  /// began. Only stores that hold the file, per a `fileLeaving` newer than
  /// their `fileStored`.
  final Map<String, int> leaving;

  Set<String> held(StorePlan plan) => heldStores(plan.originId, rows);

  /// Copies whose wait should end, because the rules want them where they are.
  Set<String> leavingWanted(StorePlan plan) => deleted || leaving.isEmpty
      ? const {}
      : leaving.keys.toSet().intersection(wanted(plan));

  Set<String> wanted(StorePlan plan) => deleted
      ? <String>{}
      : wantedStores(
          plan,
          fileRule: fileRule,
          collectionRules: [
            for (final chain in collectionRules.values)
              nearestRule(plan, chain) ?? const <String>{},
          ],
        );
}

/// How many originals one store holds, and their encrypted bytes.
class StoreHolding {
  const StoreHolding(this.count, this.bytes);

  final int count;
  final int bytes;
}

extension PlacementQueries on LibraryDb {
  /// Rules by target id for one scope, without the cleared ones.
  Future<Map<String, Set<String>>> rulesIn(String scope) async {
    final rows = await (select(
      placementRules,
    )..where((r) => r.scope.equals(scope) & r.stores.equals('').not())).get();
    return {for (final r in rows) r.targetId: parseStoreIds(r.stores)};
  }

  /// The album and folder rules with the tree they reach down.
  Future<RuleTree> ruleTree() async => RuleTree(
    await rulesIn(PlacementScope.collection),
    CollectionTree(await select(collections).get()),
  );

  Future<Set<String>?> collectionPlacement(String collectionId) async {
    final row =
        await (select(placementRules)..where(
              (r) =>
                  r.scope.equals(PlacementScope.collection) &
                  r.targetId.equals(collectionId),
            ))
            .getSingleOrNull();
    if (row == null || row.stores.isEmpty) return null;
    return parseStoreIds(row.stores);
  }

  /// Every live original, or those of [ids], with its rows and rules, plus the
  /// tombstoned files some store other than [originId] still holds. In capture
  /// order, newest first, so a store short of room takes the newest first.
  ///
  /// With [originTombstonesAfter], an HLC, the files tombstoned after it that
  /// the origin holds without a row come too: once the home has moved, the
  /// purge clears the home and no longer the origin.
  Future<List<PlacedFile>> placedFiles(
    String originId, {
    Iterable<String>? ids,
    String? originTombstonesAfter,
  }) async {
    final only = ids?.toSet();
    if (only != null && only.isEmpty) return const [];
    final fileRules = await rulesIn(PlacementScope.file);
    final collectionRules = await rulesIn(PlacementScope.collection);
    // Every collection a rule reaches, its own or one from above.
    RuleTree? tree;
    var reached = const <String>{};
    if (collectionRules.isNotEmpty) {
      final rows = await select(collections).get();
      final t = tree = RuleTree(collectionRules, CollectionTree(rows));
      reached = {
        for (final r in rows)
          if (t.chainOf(r.id).isNotEmpty) r.id,
      };
    }

    final stored = <String, Map<String, bool>>{};
    final storedHlc = <String, Map<String, String>>{};
    final leavingRows = <String, Map<String, LeavingCopyRow>>{};
    Future<void> readRows(List<String>? part) async {
      final q = select(fileStores);
      if (part != null) q.where((r) => r.fileId.isIn(part));
      for (final r in await q.get()) {
        (stored[r.fileId] ??= {})[r.storeId] = r.present;
        (storedHlc[r.fileId] ??= {})[r.storeId] = r.hlc;
      }
      final l = select(leavingCopies)..where((r) => r.sinceMs.isNotNull());
      if (part != null) l.where((r) => r.fileId.isIn(part));
      for (final r in await l.get()) {
        (leavingRows[r.fileId] ??= {})[r.storeId] = r;
      }
    }

    /// The waits of [fileId] that still count: newer than the store's
    /// `fileStored`, in a store that holds it.
    Map<String, int> leavingOf(String fileId) {
      final rows = leavingRows[fileId];
      if (rows == null) return const {};
      final held = heldStores(originId, stored[fileId] ?? const {});
      return {
        for (final r in rows.values)
          if (held.contains(r.storeId) &&
              r.hlc.compareTo(storedHlc[fileId]?[r.storeId] ?? '') > 0)
            r.storeId: r.sinceMs!,
      };
    }

    final memberships = <String, Map<String, List<Set<String>>>>{};
    Future<void> readMemberships(List<String>? part) async {
      final rules = tree;
      if (rules == null || reached.isEmpty) return;
      final q =
          select(fileCollections).join([
            innerJoin(
              collections,
              collections.id.equalsExp(fileCollections.collectionId),
            ),
          ])..where(
            fileCollections.removed.equals(false) &
                collections.deletedHlc.isNull(),
          );
      // A rule on a folder of thousands of albums would name more ids than
      // SQLite takes in one statement; those are sorted out below.
      if (reached.length <= 500) {
        q.where(fileCollections.collectionId.isIn(reached));
      }
      if (part != null) q.where(fileCollections.fileId.isIn(part));
      for (final row in await q.get()) {
        final m = row.readTable(fileCollections);
        if (!reached.contains(m.collectionId)) continue;
        (memberships[m.fileId] ??= {})[m.collectionId] = rules.chainOf(
          m.collectionId,
        );
      }
    }

    final live = <FileRow>[];
    if (only == null) {
      await readRows(null);
      await readMemberships(null);
      live.addAll(
        await (select(files)..where(
              (f) =>
                  f.deletedHlc.isNull() &
                  f.createdHlc.equals('').not() &
                  f.originalBytes.isBiggerThanValue(0),
            ))
            .get(),
      );
    } else {
      final list = only.toList();
      for (var i = 0; i < list.length; i += 500) {
        final part = list.sublist(
          i,
          i + 500 > list.length ? list.length : i + 500,
        );
        await readRows(part);
        await readMemberships(part);
        live.addAll(
          await (select(files)..where(
                (f) =>
                    f.id.isIn(part) &
                    f.deletedHlc.isNull() &
                    f.createdHlc.equals('').not() &
                    f.originalBytes.isBiggerThanValue(0),
              ))
              .get(),
        );
      }
    }

    final out = <PlacedFile>[
      for (final f in live)
        PlacedFile(
          id: f.id,
          originalBytes: f.originalBytes,
          sizeBytes: f.sizeBytes,
          contentHash: f.contentHash,
          captureMs: f.captureMs,
          rows: stored[f.id] ?? const {},
          fileRule: fileRules[f.id],
          collectionRules: memberships[f.id] ?? const {},
          leaving: leavingOf(f.id),
        ),
    ];
    out.sort((a, b) {
      final at = a.captureMs ?? 0;
      final bt = b.captureMs ?? 0;
      return at != bt ? bt.compareTo(at) : a.id.compareTo(b.id);
    });

    final liveIds = {for (final f in live) f.id};
    final gone = [
      for (final e in stored.entries)
        if (!liveIds.contains(e.key) &&
            e.value.entries.any((s) => s.value && s.key != originId))
          e.key,
    ];
    final listed = <String>{};
    for (var i = 0; i < gone.length; i += 500) {
      final part = gone.sublist(
        i,
        i + 500 > gone.length ? gone.length : i + 500,
      );
      final tombstoned = await (select(
        files,
      )..where((f) => f.id.isIn(part) & f.deletedHlc.isNotNull())).get();
      for (final f in tombstoned) {
        listed.add(f.id);
        out.add(
          PlacedFile(
            id: f.id,
            originalBytes: 0,
            rows: stored[f.id]!,
            deleted: true,
          ),
        );
      }
    }
    if (originTombstonesAfter != null && only == null) {
      final rows = await customSelect(
        // A tombstone keeps no sizes, so a file that never had an original
        // comes too; its delete finds nothing and records that.
        'SELECT f.id AS id FROM files f WHERE f.deleted_hlc > ? '
        'AND NOT EXISTS (SELECT 1 FROM file_stores s WHERE s.file_id = f.id '
        'AND s.store_id = ?)',
        variables: [
          Variable<String>(originTombstonesAfter),
          Variable<String>(originId),
        ],
        readsFrom: {files, fileStores},
      ).get();
      for (final r in rows) {
        final id = r.read<String>('id');
        if (listed.contains(id)) continue;
        out.add(
          PlacedFile(
            id: id,
            originalBytes: 0,
            rows: stored[id] ?? const {},
            deleted: true,
          ),
        );
      }
    }
    return out;
  }

  /// Originals per store, live files only. [originId] counts every file
  /// without a row for it.
  Future<Map<String, StoreHolding>> storeHoldings(String originId) async {
    const live =
        "f.deleted_hlc IS NULL AND f.created_hlc <> '' AND f.original_bytes > 0";
    final out = <String, StoreHolding>{};
    final grouped = await customSelect(
      'SELECT s.store_id AS store, COUNT(*) AS n, '
      'COALESCE(SUM(f.original_bytes), 0) AS bytes '
      'FROM file_stores s JOIN files f ON f.id = s.file_id '
      'WHERE s.present = 1 AND $live GROUP BY s.store_id',
      readsFrom: {fileStores, files},
    ).get();
    for (final r in grouped) {
      out[r.read<String>('store')] = StoreHolding(
        r.read<int>('n'),
        r.read<int>('bytes'),
      );
    }
    final implicit = await customSelect(
      'SELECT COUNT(*) AS n, COALESCE(SUM(f.original_bytes), 0) AS bytes '
      'FROM files f WHERE $live AND NOT EXISTS (SELECT 1 FROM file_stores s '
      'WHERE s.file_id = f.id AND s.store_id = ?)',
      variables: [Variable<String>(originId)],
      readsFrom: {fileStores, files},
    ).getSingle();
    final rowed = out[originId];
    out[originId] = StoreHolding(
      implicit.read<int>('n') + (rowed?.count ?? 0),
      implicit.read<int>('bytes') + (rowed?.bytes ?? 0),
    );
    return out;
  }

  /// The files with a wait to leave that still counts: newer than the
  /// `fileStored` of the same file and store.
  Future<Set<String>> filesWithWaits() async {
    final rows = await customSelect(
      'SELECT DISTINCT l.file_id AS id FROM leaving_copies l '
      'LEFT JOIN file_stores s ON s.file_id = l.file_id '
      'AND s.store_id = l.store_id '
      'WHERE l.since_ms IS NOT NULL AND (s.hlc IS NULL OR l.hlc > s.hlc)',
      readsFrom: {leavingCopies, fileStores},
    ).get();
    return {for (final r in rows) r.read<String>('id')};
  }
}
