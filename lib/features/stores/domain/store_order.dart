/// Moves [id] to a 1-based [position] and shifts the stores in between.
/// Names are ignored. The result keeps every store exactly once.
List<T> moveStorePosition<T>(
  List<T> stores,
  String Function(T store) idOf,
  String id,
  int position,
) {
  final current = stores.indexWhere((store) => idOf(store) == id);
  if (current < 0) {
    throw StateError('store_unavailable');
  }
  final target = position.clamp(1, stores.length) - 1;
  if (current == target) return List<T>.of(stores);
  final next = List<T>.of(stores);
  final store = next.removeAt(current);
  next.insert(target, store);
  return next;
}
