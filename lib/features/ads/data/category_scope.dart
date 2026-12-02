/// One category row used to keep a listing inside its original branch.
class CategoryNode {
  const CategoryNode({required this.id, required this.slug, this.parentId});

  final String id;
  final String slug;
  final String? parentId;
}

/// [rootIds] plus every descendant. A cycle cannot walk forever.
///
/// Parent feeds used to stop at the first child. Listings filed under a
/// grandchild, such as a phone model under phones under electronics, then
/// disappeared from the category they were published in.
List<String> categoryIdsInScope({
  required Iterable<String> rootIds,
  required List<CategoryNode> categories,
}) {
  final children = <String, List<String>>{};
  for (final row in categories) {
    final parent = row.parentId;
    if (parent == null || parent.isEmpty) continue;
    children.putIfAbsent(parent, () => []).add(row.id);
  }
  final ordered = <String>[];
  final seen = <String>{};
  final queue = <String>[...rootIds.where((id) => id.isNotEmpty)];
  while (queue.isNotEmpty) {
    final current = queue.removeAt(0);
    if (!seen.add(current)) continue;
    ordered.add(current);
    queue.addAll(children[current] ?? const <String>[]);
  }
  return ordered;
}
