import 'db/library_db.dart';

/// Album nesting as every device resolves it from the same rows.
///
/// `parent_id` is a last-writer-wins field per collection, so the stored
/// links can disagree with a tree in two ways, and both are settled here on
/// read rather than by writing anything back:
///
/// - A parent that was deleted hands its children to its own parent; the
///   tombstone keeps `parent_id` for this. A parent never seen, or not created
///   yet, counts as no parent, so the child shows at the top level meanwhile.
/// - Two devices moving X into Y and Y into X while offline leave a loop. The
///   member with the newest `parent_hlc` in the loop is detached to the top
///   level, which leaves the older move standing.
///
/// Only live collections are nodes. Order within [childrenOf] is unspecified;
/// the caller sorts by what it displays.
class CollectionTree {
  CollectionTree._(this._parents, this._children);

  factory CollectionTree(Iterable<CollectionRow> rows) {
    final byId = {for (final r in rows) r.id: r};
    bool live(CollectionRow r) => r.deletedHlc == null && r.createdHlc != '';

    String? liveParent(CollectionRow row) {
      final seen = <String>{};
      var next = row.parentId;
      while (next != null && seen.add(next)) {
        final parent = byId[next];
        if (parent == null) return null;
        if (parent.deletedHlc == null) return live(parent) ? next : null;
        next = parent.parentId;
      }
      return null;
    }

    final parents = <String, String>{};
    for (final row in byId.values) {
      if (!live(row)) continue;
      final parent = liveParent(row);
      if (parent != null) parents[row.id] = parent;
    }
    _breakLoops(parents, byId);

    final children = <String?, List<String>>{};
    for (final row in byId.values) {
      if (live(row)) {
        (children[parents[row.id]] ??= []).add(row.id);
      }
    }
    return CollectionTree._(parents, children);
  }

  /// Every node has at most one parent, so a connected group holds at most
  /// one loop, and removing one link from it leaves a tree.
  static void _breakLoops(
    Map<String, String> parents,
    Map<String, CollectionRow> byId,
  ) {
    final done = <String>{};
    for (final start in parents.keys.toList()) {
      final path = <String>[];
      final onPath = <String>{};
      String? node = start;
      while (node != null && !done.contains(node) && onPath.add(node)) {
        path.add(node);
        node = parents[node];
      }
      if (node != null && !done.contains(node)) {
        final loop = path.sublist(path.indexOf(node));
        loop.sort((a, b) {
          final byHlc = byId[b]!.parentHlc.compareTo(byId[a]!.parentHlc);
          return byHlc != 0 ? byHlc : b.compareTo(a);
        });
        parents.remove(loop.first);
      }
      done.addAll(path);
    }
  }

  final Map<String, String> _parents;
  final Map<String?, List<String>> _children;

  /// Null for a top-level collection.
  String? parentOf(String id) => _parents[id];

  /// Direct children of [id]; with null, the top-level collections.
  List<String> childrenOf(String? id) => _children[id] ?? const [];

  /// From the top level down to the parent of [id].
  List<String> ancestorsOf(String id) {
    final path = <String>[];
    for (var p = _parents[id]; p != null; p = _parents[p]) {
      path.add(p);
    }
    return path.reversed.toList();
  }

  /// [id] and everything below it.
  Set<String> subtreeOf(String id) {
    final result = <String>{};
    final stack = [id];
    while (stack.isNotEmpty) {
      final next = stack.removeLast();
      if (result.add(next)) stack.addAll(childrenOf(next));
    }
    return result;
  }
}
