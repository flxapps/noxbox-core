import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:core_crypto/core_crypto.dart';
import 'package:core_storage/core_storage.dart';
import 'package:crypto/crypto.dart' as hash;

import 'link_access.dart';
import 'link_crypto.dart';
import 'link_format.dart';

/// The library as a link sees it. The app answers from its index.
abstract interface class LinkLibrary {
  /// What [config] should show right now.
  Future<LinkContent> contentOf(LinkConfig config);

  /// The file's key under [linkKey], null when this device cannot open it yet.
  Future<Wrapped?> wrapFileKey(String fileId, Uint8List linkKey);
}

/// Where links are written down. The app keeps them in library settings, so they
/// reach every device. Three separate values per link: the settings, the state
/// and the size, because last-writer-wins on one value would let a device that
/// has not heard of a withdrawal undo it by updating the size.
abstract interface class LinkRecords {
  /// Every link that is not [LinkState.gone].
  Future<List<LinkRecord>> all();

  /// Null once [LinkState.gone] or unknown.
  Future<LinkRecord?> byId(String id);

  Future<void> saveConfig(LinkConfig config);

  /// Writes [LinkState.withdrawn]. Never undone.
  Future<void> markWithdrawn(String id);

  /// Writes [LinkState.gone] and clears the settings, which hold the keys.
  Future<void> markGone(String id);

  Future<void> saveSize(String id, int count, int bytes);

  Future<void> saveReport(String id, LinkReport report);

  /// Links another device finished removing that this device has not looked at
  /// since. It may have copied something while the other was removing.
  Future<List<String>> goneNotSwept();

  Future<void> markSwept(String id);

  /// What this device last made the link match, so an idle pass costs no request.
  Future<String?> digestOf(String id);

  Future<void> saveDigest(String id, String digest);

  /// When the upload form this device last saw in the link's manifest expires,
  /// so a pass knows without a request whether it is time for a new one.
  Future<int?> addUntilOf(String id);

  /// Null forgets it.
  Future<void> saveAddUntil(String id, int? untilMs);

  /// How many uploads to the link wait for the owner, as the last collection
  /// on this device found them. Goes into the manifest for the page to show.
  Future<int> addWaitingOf(String id);
}

class LinkProgress {
  const LinkProgress(this.done, this.total);

  final int done;
  final int total;
}

/// What a pass over one link did, for the person when they asked for it.
class LinkOutcome {
  const LinkOutcome({
    this.count = 0,
    this.bytes = 0,
    this.originalsSkipped = 0,
    this.skipReason,
    this.skipCode,
    this.wrote = false,
    this.incomplete = false,
  });

  final int count;
  final int bytes;

  /// Originals that could not be copied, say too large for a provider without
  /// part copy. Their previews still went in.
  final int originalsSkipped;
  final LinkSkipReason? skipReason;
  final String? skipCode;
  final bool wrote;

  /// A file's key could not be opened here yet, so it stayed out. Not remembered
  /// as settled, so the next pass tries again.
  final bool incomplete;
}

/// The manifest is sealed under a key this device has not heard of. The only way
/// that happens to a link without a password is another device having added one,
/// and writing now would bring back the key that was meant to go.
class LinkConfigBehind implements Exception {
  const LinkConfigBehind();
}

/// Keeps what is under `links/<id>/` true to its album, and removes it.
///
/// Every step can be repeated and any device can take over at any point. Object
/// names are a keyed hash of file and slot, so two devices copy onto the same
/// keys. Order within a pass: copies, manifest, old objects. A link is dead the
/// moment its manifest and lock are gone, so those go first on a removal.
class LinkEngine {
  LinkEngine({
    required this.store,
    required this.crypto,
    required this.library,
    required this.records,
    int Function()? nowMs,
    this.copyConcurrency = 8,
    this.sweepAge = const Duration(hours: 1),
    bool Function()? renewsAdds,
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _renewsAdds = renewsAdds ?? (() => true);

  final ObjectStore store;
  final LinkCrypto crypto;
  final LinkLibrary library;
  final LinkRecords records;
  final int Function() _nowMs;

  /// False while the app holds back new upload forms: a form out there runs
  /// until its end and is not replaced, so friends adding photos stops.
  final bool Function() _renewsAdds;
  final int copyConcurrency;

  /// An object in no manifest goes once it is this old. A younger one may be
  /// another device's copy on its way into a manifest.
  final Duration sweepAge;

  static const _maxAttempts = 3;

  /// Object names by link id, kept with the name key they came from. A name
  /// never changes for a link, and working one out costs a guarded key and a
  /// hash, so each is worked out once and kept while its file is in the link.
  final _names = <String, _Names>{};

  /// The time as the bucket sees it, so one wrong clock does not expire a link.
  int get _serverNowMs {
    final offset = switch (store) {
      ServerClock(:final serverTimeOffsetMs) => serverTimeOffsetMs ?? 0,
      _ => 0,
    };
    return _nowMs() + offset;
  }

  /// One pass over every link. Failures are per link, whatever their kind: one
  /// link never stops the others, and the next pass tries it again. A failure
  /// the bucket did not answer with goes on the link's row as its type, and to
  /// [onFailure]. Returns how many links failed.
  ///
  /// With [collected], a link that takes photos and ends here loses its inbox
  /// only when it is named there, which says what friends sent through it was
  /// opened in full. Any other stops working all the same and keeps its inbox
  /// and its record, withdrawn, for a later pass.
  Future<int> pass(
    LinkAccess? access, {
    void Function(Object error, StackTrace stack)? onFailure,
    Set<String>? collected,
  }) async {
    var failed = 0;
    for (final id in await records.goneNotSwept()) {
      try {
        await _removeObjects(id);
        await records.markSwept(id);
      } on Object catch (e, st) {
        failed++;
        onFailure?.call(e, st);
      }
    }
    for (final record in await records.all()) {
      try {
        final expires = record.config.expiresMs;
        final keepInbox =
            collected != null &&
            record.config.add != null &&
            !collected.contains(record.id);
        if (record.state == LinkState.live &&
            expires != null &&
            expires <= _serverNowMs) {
          await records.markWithdrawn(record.id);
          await _end(record.id, keepInbox: keepInbox);
        } else if (record.state != LinkState.live) {
          await _end(record.id, keepInbox: keepInbox);
        } else if (access != null) {
          await reconcile(record.config, access);
        }
      } on UnsupportedManifest {
        // A newer build wrote it, and only that build should touch it.
      } on LinkConfigBehind {
        // The next sync brings the new settings.
      } on StoreException catch (e, st) {
        // Written on the row inside the pass when it says anything.
        failed++;
        onFailure?.call(e, st);
      } on Object catch (e, st) {
        failed++;
        onFailure?.call(e, st);
        await _noteError(record.id, '${e.runtimeType}');
      }
    }
    return failed;
  }

  /// A stable summary of what the manifest should say. Same digest, same
  /// manifest, no request. [add] is whether the manifest offers uploads, with
  /// how many wait and [signer], the access key id a form is signed with; the
  /// form itself changes with every renewal and is not in here.
  static String digest(
    LinkConfig config,
    LinkContent content, {
    bool add = false,
    int waiting = 0,
    String? signer,
  }) {
    final doc = {
      'viewer': config.viewer,
      if (add)
        'add': [
          config.add!.publicKeyText,
          config.add!.maxBytes,
          // Left out at their defaults, so a link from before keeps its digest.
          if (waiting > 0 || config.addsWithoutAsking) waiting,
          if (config.addsWithoutAsking) 'auto',
        ],
      if (add && signer != null) 'signer': signer,
      'key': base64Encode(config.linkKey),
      'title': config.title,
      'expires': config.expiresMs,
      'originals': config.originals,
      'locked': config.hasPassword,
      // Left out when off, so a link from before keeps its digest.
      if (config.details) 'details': config.place ? 'place' : true,
      'sections': [
        for (final s in content.sections) [s.title, s.fileIds],
      ],
      'files': [
        for (final s in content.sections)
          for (final id in s.fileIds) _fileFacts(content.files[id]),
      ],
    };
    return hash.sha256.convert(utf8.encode(jsonEncode(doc))).toString();
  }

  static List<Object?> _fileFacts(LinkFile? f) => f == null
      ? const []
      : [
          f.id,
          f.kind,
          f.mime,
          f.fileName,
          f.captureMs,
          f.caption,
          f.width,
          f.height,
          f.durationMs,
          f.quarterTurns,
          // Left out without an edit, so a file without one keeps its digest.
          if (f.edit case final e?) e.toJson(),
          f.sizeBytes,
          f.fileEncVersion,
          f.thumbSBytes,
          f.thumbLBytes,
          f.originalBytes,
          // Left out without one, so a file that came from nobody keeps its
          // digest.
          if (f.uploadIds.isNotEmpty) 'up:${f.uploadIds.join(',')}',
          if (f.details case final d?) d.toJson(),
        ];

  /// Brings the link's objects and manifest in line with its album.
  ///
  /// Without [force] a pass whose digest matches the last one does nothing. A
  /// manifest changed by another device in between fails the conditional write
  /// and the pass starts over, up to three times. Where the provider has no
  /// conditional write the last writer wins, which is harmless: both wrote what
  /// the album says as far as they knew, and the next pass settles any difference.
  Future<LinkOutcome> reconcile(
    LinkConfig config,
    LinkAccess access, {
    bool force = false,
    void Function(LinkProgress)? onProgress,
  }) async {
    final content = await library.contentOf(config);
    final add = _offersAdd(config, access);
    final waiting = add ? await records.addWaitingOf(config.id) : 0;
    final signer = add ? _signerOf(config) : null;
    final digest = LinkEngine.digest(
      config,
      content,
      add: add,
      waiting: waiting,
      signer: signer,
    );
    if (!force &&
        await records.digestOf(config.id) == digest &&
        !(add && await addRenewalDue(config))) {
      return const LinkOutcome();
    }
    for (var attempt = 1; ; attempt++) {
      try {
        final outcome = await _reconcileOnce(
          config,
          content,
          access,
          onProgress,
          add: add,
          waiting: waiting,
          signer: signer,
        );
        if (!outcome.incomplete) await records.saveDigest(config.id, digest);
        return outcome;
      } on PreconditionFailed {
        // Each attempt reads the manifest again. Three refusals in a row are
        // seldom three other devices; the row says so.
        if (attempt >= _maxAttempts) {
          await _noteError(config.id, 'PreconditionFailed');
          rethrow;
        }
      } on StoreException catch (e) {
        if (!e.retryable) {
          await _noteError(config.id, e.code ?? '${e.statusCode ?? 'refused'}');
        }
        rethrow;
      }
    }
  }

  /// Whether the manifest should carry an upload form: the link takes photos,
  /// the probe saw a page's POST land, and this store can sign one.
  bool _offersAdd(LinkConfig config, LinkAccess access) =>
      config.takesAdds &&
      access.postUpload == true &&
      publicAccessOf(store) != null;

  /// When a form signed now would expire: three days on, or the link's end.
  int _addUntil(LinkConfig config, int nowMs) {
    final life = nowMs + kLinkAddPolicyLife.inMilliseconds;
    final expires = config.expiresMs;
    final until = expires == null || expires > life ? life : expires;
    return until ~/ 1000 * 1000;
  }

  /// Whether a form expiring at [untilMs] wants a new one: under 36 hours left
  /// and a new one would last longer, or it outlives the link.
  bool _renew(LinkConfig config, int untilMs, int nowMs) {
    final expires = config.expiresMs;
    if (expires != null && untilMs > expires) return true;
    if (!_renewsAdds()) return false;
    return untilMs - nowMs < kLinkAddRenewal.inMilliseconds &&
        _addUntil(config, nowMs) > untilMs;
  }

  /// Whether a link that takes photos is due for a new form, by what this
  /// device last saw. Costs no request. A device that never saw one makes a
  /// pass, which reads the manifest and keeps a form that still has time.
  Future<bool> addRenewalDue(LinkConfig config) async {
    final until = await records.addUntilOf(config.id);
    return until == null || _renew(config, until, _serverNowMs);
  }

  /// The access key id a form signed now names. The provider refuses a form
  /// naming keys it no longer has, so new storage keys need a new form.
  /// Signing is local and costs no request.
  String? _signerOf(LinkConfig config) =>
      _keyIdOf(_sign(config, linkInboxPrefix(config.id), _serverNowMs).fields);

  /// The access key id in a form's `x-amz-credential`: what comes before the
  /// first slash.
  static String? _keyIdOf(Map<String, String> fields) {
    final credential = fields['x-amz-credential'];
    if (credential == null) return null;
    final slash = credential.indexOf('/');
    return slash < 0 ? credential : credential.substring(0, slash);
  }

  PostPolicy _sign(LinkConfig config, String prefix, int nowMs) =>
      publicAccessOf(store)!.signPostPolicy(
        keyPrefix: prefix,
        maxBytes: config.add!.maxBytes,
        expires: DateTime.fromMillisecondsSinceEpoch(
          _addUntil(config, nowMs),
          isUtc: true,
        ),
      );

  /// The manifest's `add`: [kept] while it still has time and was signed with
  /// the keys of [signer], else a form signed now for `inbox/<id>/` alone, with
  /// [waiting] and whether uploads go in without asking.
  ManifestAdd _addFor(
    LinkConfig config,
    ManifestAdd? kept,
    int waiting,
    String? signer,
  ) {
    final add = config.add!;
    final prefix = linkInboxPrefix(config.id);
    final now = _serverNowMs;
    final auto = config.addsWithoutAsking;
    if (kept != null &&
        kept.publicKey == add.publicKeyText &&
        kept.prefix == prefix &&
        kept.maxBytes == add.maxBytes &&
        _keyIdOf(kept.fields) == signer &&
        !_renew(config, kept.untilMs, now)) {
      return kept.withState(waiting: waiting, auto: auto);
    }
    final until = _addUntil(config, now);
    final form = _sign(config, prefix, now);
    return ManifestAdd(
      publicKey: add.publicKeyText,
      prefix: prefix,
      fields: form.fields,
      maxBytes: add.maxBytes,
      untilMs: until,
      waiting: waiting,
      auto: auto,
    );
  }

  /// Written down for every device's list. Clearing it is the next pass's report.
  Future<void> _noteError(String id, String code) async {
    try {
      final known = await records.byId(id);
      if (known == null) return;
      final was = known.report;
      if (was.error == code) return;
      await records.saveReport(
        id,
        LinkReport(
          syncedMs: was.syncedMs,
          skipped: was.skipped,
          skipReason: was.skipReason,
          skipCode: was.skipCode,
          error: code,
          errorMs: _serverNowMs,
        ),
      );
    } on Object {
      // The list goes without it; the failure itself still reaches the caller.
    }
  }

  /// The manifest and its ETag, both null when there is none.
  Future<(LinkManifest?, String?)> _readManifest(LinkConfig config) async {
    final ObjectData data;
    try {
      data = await store.getWithInfo(linkManifestKey(config.id));
    } on ObjectNotFound {
      return (null, null);
    }
    final String json;
    try {
      json = crypto.openManifest(data.bytes, config.linkKey, config.id);
    } on CryptoFailure {
      if (!config.hasPassword) throw const LinkConfigBehind();
      // Sealed under the key from before the password: that rewrite did not
      // finish. Everything is made anew.
      return (null, data.etag);
    } on FormatException {
      return (null, data.etag);
    }
    // It opened under this link's key, so this link wrote it, and wrong: it is
    // made anew like a missing one, over its ETag.
    final doc = await _decode(json);
    if (doc == null) return (null, data.etag);
    try {
      return (LinkManifest.fromJson(doc), data.etag);
    } on FormatException {
      return (null, data.etag);
    }
  }

  Future<LinkOutcome> _reconcileOnce(
    LinkConfig config,
    LinkContent content,
    LinkAccess access,
    void Function(LinkProgress)? onProgress, {
    required bool add,
    required int waiting,
    required String? signer,
  }) async {
    final (current, etag) = await _readManifest(config);
    final oldItems = {
      for (final i in current?.items ?? const <LinkItem>[]) i.fileId: i,
    };

    // Copies first. A file already in the manifest with its object named there
    // has its copy, so this costs nothing for what did not change.
    final wanted = <String, LinkFile>{};
    for (final s in content.sections) {
      for (final id in s.fileIds) {
        final f = content.files[id];
        if (f != null) wanted[id] = f;
      }
    }
    final nameOf = await _namesOf(config, [
      for (final f in wanted.values) ...[
        if (f.thumbSBytes > 0) (f.id, LinkSlot.thumbS),
        if (f.thumbLBytes > 0) (f.id, LinkSlot.thumbL),
        if (config.originals && !f.originalElsewhere && f.originalBytes > 0)
          (f.id, LinkSlot.original),
      ],
    ]);
    final jobs = <_CopyJob>[];
    for (final f in wanted.values) {
      final old = oldItems[f.id];
      void need(LinkSlot slot, int bytes, String? have) {
        if (bytes <= 0) return;
        final name = nameOf[(f.id, slot)]!;
        if (have == name) return;
        jobs.add(_CopyJob(f.id, slot, name, bytes));
      }

      need(LinkSlot.thumbS, f.thumbSBytes, old?.thumbS);
      need(LinkSlot.thumbL, f.thumbLBytes, old?.thumbL);
      if (config.originals && !f.originalElsewhere) {
        need(LinkSlot.original, f.originalBytes, old?.original);
      }
    }
    final copied = await _copyAll(config, jobs, access, onProgress);
    final missing = copied.missing;

    final items = <LinkItem>[];
    final positions = <String, int>{};
    var originalsSkipped = 0;
    var incomplete = false;
    for (final f in wanted.values) {
      final old = oldItems[f.id];
      final wrap =
          old?.wrappedKey ?? await library.wrapFileKey(f.id, config.linkKey);
      if (wrap == null) {
        incomplete = true;
        continue;
      }
      String? slotName(LinkSlot slot, int bytes) {
        if (bytes <= 0) return null;
        return missing.contains((f.id, slot)) ? null : nameOf[(f.id, slot)]!;
      }

      final thumbS = slotName(LinkSlot.thumbS, f.thumbSBytes);
      final thumbL = slotName(LinkSlot.thumbL, f.thumbLBytes);
      final original = config.originals && !f.originalElsewhere
          ? slotName(LinkSlot.original, f.originalBytes)
          : null;
      if (config.originals &&
          f.originalBytes > 0 &&
          original == null &&
          !copied.sourceGone.contains(f.id)) {
        originalsSkipped++;
        if (f.originalElsewhere) copied.elsewhere = true;
      }
      // Both previews gone from the source means the file itself is going.
      if (thumbS == null && thumbL == null && original == null) continue;
      positions[f.id] = items.length;
      items.add(
        LinkItem(
          fileId: f.id,
          kind: f.kind,
          wrappedKey: wrap,
          fileEncVersion: f.fileEncVersion,
          thumbS: thumbS,
          thumbL: thumbL,
          original: original,
          mime: f.mime,
          fileName: f.fileName,
          captureMs: f.captureMs,
          caption: f.caption,
          width: f.width,
          height: f.height,
          durationMs: f.durationMs,
          quarterTurns: f.quarterTurns,
          edit: f.edit,
          sizeBytes: f.sizeBytes,
          thumbSBytes: f.thumbSBytes,
          thumbLBytes: f.thumbLBytes,
          originalBytes: f.originalBytes,
          uploadIds: f.uploadIds,
          details: config.details ? f.details : null,
        ),
      );
    }
    final offer = add ? _addFor(config, current?.add, waiting, signer) : null;
    final manifest = LinkManifest(
      title: config.title,
      createdMs: config.createdMs,
      expiresMs: config.expiresMs,
      originals: config.originals,
      add: offer,
      details: config.details,
      items: items,
      sections: [
        for (final s in content.sections)
          ManifestSection(s.title, [
            for (final id in s.fileIds) ?positions[id],
          ]),
      ],
    );

    final json = await _encode(manifest.toJson());
    final previous = current == null ? null : await _encode(current.toJson());
    var wrote = false;
    if (json != previous) {
      await _writeManifest(config, json, etag, access);
      wrote = true;
      // A withdrawal this device had not seen may have run meanwhile, and this
      // write would have brought the link back. The inbox stays for the pass
      // that ends the link, which opens what is in there first.
      if (await records.byId(config.id) case final fresh?
          when fresh.state == LinkState.live) {
        // Still live.
      } else {
        await _removeObjects(config.id, inbox: false);
        return const LinkOutcome();
      }
    }

    await records.saveAddUntil(config.id, offer?.untilMs);

    final names = manifest.objectNames;
    final doomed = [
      for (final name in current?.objectNames ?? const <String>{})
        if (!names.contains(name)) '${linkPrefixOf(config.id)}$name',
    ];
    if (doomed.isNotEmpty) await store.deleteMany(doomed);
    await _sweep(config, names);

    var bytes = 0;
    for (final i in items) {
      bytes += i.storedBytes;
    }
    final known = await records.byId(config.id);
    if (known != null &&
        (known.count != items.length || known.bytes != bytes)) {
      await records.saveSize(config.id, items.length, bytes);
    }
    final skipReason = originalsSkipped > 0
        ? copied.reason ?? (copied.elsewhere ? LinkSkipReason.elsewhere : null)
        : null;
    final skipCode = originalsSkipped > 0 ? copied.code : null;
    if (known != null) {
      final was = known.report;
      final report = LinkReport(
        syncedMs: wrote || was.syncedMs == null ? _serverNowMs : was.syncedMs,
        skipped: originalsSkipped,
        skipReason: skipReason,
        skipCode: skipCode,
        error: copied.previewCode,
        errorMs: copied.previewCode == null ? null : _serverNowMs,
      );
      if (report.encode() != was.encode()) {
        await records.saveReport(config.id, report);
      }
    }
    return LinkOutcome(
      count: items.length,
      bytes: bytes,
      originalsSkipped: originalsSkipped,
      skipReason: skipReason,
      skipCode: skipCode,
      wrote: wrote,
      incomplete: incomplete,
    );
  }

  /// What a provider's refusal of a copy of [bytes] means for the person.
  static LinkSkipReason _reasonOf(StoreException e, int bytes) {
    final code = e.code ?? '';
    if (code == 'EntityTooLarge' || e.statusCode == 413) {
      return LinkSkipReason.tooLarge;
    }
    if (bytes >= kLinkPartCopySize &&
        (e.statusCode == 501 ||
            e.statusCode == 405 ||
            const {
              'NotImplemented',
              'NotSupported',
              'XNotImplemented',
              'MethodNotAllowed',
            }.contains(code))) {
      return LinkSkipReason.noPartCopy;
    }
    return LinkSkipReason.refused;
  }

  /// Copies what [jobs] names, a few at a time, leaving out what an earlier pass
  /// that was killed already copied. Says what is not there: the source is gone,
  /// or a provider will not copy it. A network failure is thrown and the next
  /// pass carries on.
  Future<_Copied> _copyAll(
    LinkConfig config,
    List<_CopyJob> jobs,
    LinkAccess access,
    void Function(LinkProgress)? onProgress,
  ) async {
    final result = _Copied();
    if (jobs.isEmpty) return result;
    final prefix = linkPrefixOf(config.id);
    final there = <String, int>{};
    await for (final o in store.listAll(prefix: prefix)) {
      there[o.key.substring(prefix.length)] = o.size;
    }
    final todo = [
      for (final job in jobs)
        if (there[job.name] != job.bytes) job,
    ];
    var next = 0;
    var done = jobs.length - todo.length;
    onProgress?.call(LinkProgress(done, jobs.length));
    Future<void> worker() async {
      while (next < todo.length) {
        final job = todo[next++];
        final tooLargeHere =
            access.partCopy == false && job.bytes >= kLinkPartCopySize;
        if (tooLargeHere) {
          result.refused(job, LinkSkipReason.noPartCopy, null);
        } else {
          try {
            await store.copy(
              linkSourceKey(job.fileId, job.slot),
              '$prefix${job.name}',
              size: job.bytes,
              publicRead: access.publicRead,
            );
          } on ObjectNotFound {
            result.missing.add((job.fileId, job.slot));
            result.sourceGone.add(job.fileId);
          } on StoreAuthFailure {
            rethrow;
          } on StoreException catch (e) {
            if (e.retryable) rethrow;
            result.refused(
              job,
              _reasonOf(e, job.bytes),
              e.code ?? '${e.statusCode ?? 'refused'}',
            );
          }
        }
        done++;
        onProgress?.call(LinkProgress(done, jobs.length));
      }
    }

    await Future.wait([
      for (var i = 0; i < copyConcurrency && i < todo.length; i++) worker(),
    ]);
    return result;
  }

  Future<void> _writeManifest(
    LinkConfig config,
    String json,
    String? etag,
    LinkAccess access,
  ) async {
    final sealed = crypto.sealManifest(json, config.linkKey, config.id);
    final key = linkManifestKey(config.id);
    try {
      await store.put(
        key,
        sealed,
        ifMatch: etag,
        ifNoneMatch: etag == null,
        publicRead: access.publicRead,
      );
    } on UnsupportedCondition {
      await store.put(key, sealed, publicRead: access.publicRead);
    }
  }

  /// Objects in no manifest: a copy left by a kill, a file that left the album
  /// while a pass was on its way, a lock on a link that no longer has a password.
  Future<void> _sweep(LinkConfig config, Set<String> names) async {
    final prefix = linkPrefixOf(config.id);
    final cutoff = _serverNowMs - sweepAge.inMilliseconds;
    final doomed = <String>[];
    await for (final o in store.listAll(prefix: prefix)) {
      final name = o.key.substring(prefix.length);
      if (name == 'manifest' || names.contains(name)) continue;
      if (name == 'lock' && config.hasPassword) continue;
      final at = o.lastModified?.millisecondsSinceEpoch;
      if (at != null && at <= cutoff) doomed.add(o.key);
    }
    if (doomed.isNotEmpty) await store.deleteMany(doomed);
  }

  /// Withdraws a link: the state first, so any device can finish this, then
  /// everything else. [onMarked] runs in between, to get the state out to the
  /// bucket. A failure leaves the state in place for the next pass. With
  /// [keepInbox] the link stops working and its inbox and record stay for a
  /// pass to finish, once what friends sent through it is opened.
  Future<void> withdraw(
    String id, {
    Future<void> Function()? onMarked,
    bool keepInbox = false,
  }) async {
    await records.markWithdrawn(id);
    if (onMarked != null) await onMarked();
    await _end(id, keepInbox: keepInbox);
  }

  /// Removes everything of a link already marked as withdrawn and writes it off.
  Future<void> remove(String id) async {
    await _removeObjects(id);
    await records.markGone(id);
    _names.remove(id);
  }

  /// [remove], or with [keepInbox] everything but `inbox/<id>/`, and the record
  /// stays as it is.
  Future<void> _end(String id, {required bool keepInbox}) =>
      keepInbox ? _removeObjects(id, inbox: false) : remove(id);

  /// Manifest and lock first: the URL is dead from here on, whatever else fails.
  /// Then whatever is there, with [inbox] the uploads from visitors too, until a
  /// listing finds nothing. A form already signed can still drop an upload into
  /// the inbox until it expires; the next sweep of a gone link takes that.
  Future<void> _removeObjects(String id, {bool inbox = true}) async {
    await store.deleteMany([linkManifestKey(id), linkLockKey(id)]);
    if (inbox) await deleteUnder(linkInboxPrefix(id));
    final prefix = linkPrefixOf(id);
    await deleteUnder(prefix);
    final s = store;
    if (s is MultipartLister) {
      await for (final u in (s as MultipartLister).listMultipartUploads(
        prefix: prefix,
      )) {
        await store.abortMultipartUpload(u.key, u.uploadId);
      }
    }
    final left = await store.list(prefix: prefix, maxKeys: 1);
    if (left.objects.isNotEmpty) {
      throw StoreException('objects left under a removed link');
    }
  }

  /// Deletes every object under [prefix], a thousand at a time.
  Future<void> deleteUnder(String prefix) async {
    final batch = <String>[];
    await for (final o in store.listAll(prefix: prefix)) {
      batch.add(o.key);
      if (batch.length >= 1000) {
        await store.deleteMany(List.of(batch));
        batch.clear();
      }
    }
    if (batch.isNotEmpty) await store.deleteMany(batch);
  }

  /// What a file's copies are called in every link, whatever its state, so a
  /// purge removes them in the same request as the file. Costs no request.
  List<String> copiesOf(String fileId, Iterable<LinkConfig> links) => [
    for (final config in links)
      for (final slot in LinkSlot.values)
        '${linkPrefixOf(config.id)}${_nameOf(config, fileId, slot)}',
  ];

  String _nameOf(LinkConfig config, String fileId, LinkSlot slot) =>
      _knownNames(config).putIfAbsent((
        fileId,
        slot,
      ), () => crypto.objectName(config.nameKey, fileId, slot));

  /// The names [slots] have in [config]'s link. Those this engine has not seen
  /// yet are worked out in one go; names of files no longer in [slots] are let
  /// go, so files that left the link do not pile up.
  Future<Map<(String, LinkSlot), String>> _namesOf(
    LinkConfig config,
    List<(String, LinkSlot)> slots,
  ) async {
    final known = _knownNames(config);
    final missing = [
      for (final s in slots)
        if (!known.containsKey(s)) s,
    ];
    if (missing.isNotEmpty) {
      final names = await crypto.objectNames(config.nameKey, missing);
      for (var i = 0; i < missing.length; i++) {
        known[missing[i]] = names[i];
      }
    }
    final of = {for (final s in slots) s: known[s]!};
    _names[config.id] = (key: base64Encode(config.nameKey), of: of);
    return of;
  }

  /// This engine's names for [config]'s link, started afresh when they came
  /// from another name key.
  Map<(String, LinkSlot), String> _knownNames(LinkConfig config) {
    final key = base64Encode(config.nameKey);
    final cached = _names[config.id];
    if (cached != null && cached.key == key) return cached.of;
    final of = <(String, LinkSlot), String>{};
    _names[config.id] = (key: key, of: of);
    return of;
  }

  /// Writes the current page as [kLinkPageKey], where links from version 7 on
  /// point, and under every numbered name up to this version, so a URL made by
  /// an older build opens it too. The worker goes first as [kLinkWorkerKey]: a
  /// page that finds no worker falls back to decrypting a video whole, a worker
  /// without its page is never asked. Both carry [kLinkPageCacheControl], so a
  /// browser asks each time whether they changed. Workers under the numbered
  /// names of before stay as they are, for a page a browser still holds.
  /// Overwrites, so the caller runs it once per version per bucket and
  /// remembers that in [LinkAccess.pages].
  Future<void> publishViewer(
    Uint8List page,
    Uint8List worker,
    LinkAccess access,
  ) async {
    final public = publicAccessOf(store);
    Future<void> put(String key, Uint8List bytes, String type) async {
      if (public != null) {
        await public.putPage(
          key,
          bytes,
          contentType: type,
          cacheControl: kLinkPageCacheControl,
          publicRead: access.publicRead,
        );
      } else {
        await store.put(
          key,
          bytes,
          contentType: type,
          publicRead: access.publicRead,
        );
      }
    }

    await put(kLinkWorkerKey, worker, 'text/javascript');
    const html = 'text/html; charset=utf-8';
    await put(kLinkPageKey, page, html);
    final forward = Uint8List.fromList(utf8.encode(kLinkPageForward));
    for (var v = 1; v <= kLinkViewerVersion; v++) {
      await put(linkViewerKey(v), forward, html);
    }
  }

  /// Writes `lock` alone, for a new password on a link that has one. People keep
  /// their URL, the old password stops working.
  Future<void> changePassword(
    LinkConfig config,
    Uint8List lock,
    LinkAccess access,
  ) => store.put(linkLockKey(config.id), lock, publicRead: access.publicRead);

  /// Puts a password on a link that had none. The URL held the key, so that key
  /// has to go: a new one, a new lock, the manifest sealed anew. The old URL then
  /// reads as no longer available. People who opened it before keep what they
  /// already fetched, and nothing added afterwards.
  ///
  /// The lock comes first. A kill before the settings are written leaves the link
  /// as it was with an unused lock beside it, which a later pass sweeps; a kill
  /// after leaves a manifest that the next pass rewrites, with the copies already
  /// there left as they are.
  Future<LinkConfig> addPassword(
    LinkConfig config,
    Uint8List newKey,
    Uint8List salt,
    Uint8List lock,
    LinkAccess access, {
    void Function(LinkProgress)? onProgress,
  }) async {
    final (current, etag) = await _readManifest(config);
    await store.put(
      linkLockKey(config.id),
      lock,
      publicRead: access.publicRead,
    );
    final next = config.withKey(newKey, salt);
    await records.saveConfig(next);
    if (current != null) {
      final wraps = await crypto.rewrapAll(
        [for (final i in current.items) i.wrappedKey],
        config.linkKey,
        newKey,
      );
      final rewrapped = LinkManifest(
        title: current.title,
        createdMs: current.createdMs,
        expiresMs: current.expiresMs,
        originals: current.originals,
        add: current.add,
        details: current.details,
        sections: current.sections,
        items: [
          for (var n = 0; n < current.items.length; n++)
            current.items[n].withWrappedKey(wraps[n]),
        ],
      );
      await _writeManifest(
        next,
        await _encode(rewrapped.toJson()),
        etag,
        access,
      );
    }
    await reconcile(next, access, force: true, onProgress: onProgress);
    return next;
  }

  /// Takes the password off. The key stays: everyone who could open the link
  /// before held it, and a device that has not heard of this keeps writing a
  /// manifest the new URL opens. Without `lock` the old URL reads as no longer
  /// available. A kill before the lock is deleted leaves both URLs working until
  /// the next pass sweeps it.
  Future<LinkConfig> removePassword(
    LinkConfig config,
    LinkAccess access,
  ) async {
    final next = config.withKey(config.linkKey, null);
    await records.saveConfig(next);
    await store.delete(linkLockKey(config.id));
    await reconcile(next, access, force: true);
    return next;
  }

  static Future<String> _encode(Map<String, dynamic> doc) =>
      Isolate.run(() => jsonEncode(doc));

  /// Null for anything that is not a JSON object.
  static Future<Map<String, dynamic>?> _decode(String json) => Isolate.run(() {
    try {
      final doc = jsonDecode(json);
      return doc is Map<String, dynamic> ? doc : null;
    } on FormatException {
      return null;
    }
  });
}

/// A link's object names by file and slot, with the name key, in base64, that
/// they came from.
typedef _Names = ({String key, Map<(String, LinkSlot), String> of});

/// What a round of copies left undone.
class _Copied {
  final Set<(String, LinkSlot)> missing = {};
  final Set<String> sourceGone = {};
  LinkSkipReason? reason;

  /// Some original stayed out because it is kept only in another store.
  bool elsewhere = false;
  String? code;
  String? previewCode;

  void refused(_CopyJob job, LinkSkipReason why, String? providerCode) {
    missing.add((job.fileId, job.slot));
    if (job.slot == LinkSlot.original) {
      // The clearest reason wins over the provider's own code.
      if (reason == null || reason == LinkSkipReason.refused) {
        reason = why;
        code = providerCode;
      }
    } else {
      previewCode ??= providerCode;
    }
  }
}

class _CopyJob {
  const _CopyJob(this.fileId, this.slot, this.name, this.bytes);

  final String fileId;
  final LinkSlot slot;
  final String name;
  final int bytes;
}
