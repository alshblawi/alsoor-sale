/// Remembers one successful result for a few seconds and joins an in-flight
/// request, so the splash and the first screen share a single fetch.
class RecentValue<T> {
  RecentValue({this.life = const Duration(seconds: 8)});

  final Duration life;
  T? _value;
  DateTime? _at;
  Future<T>? _flight;
  var _epoch = 0;

  void forget() {
    _epoch += 1;
    _value = null;
    _at = null;
    _flight = null;
  }

  Future<T> remember(Future<T> Function() load) {
    final cached = _value;
    final at = _at;
    if (cached != null && at != null && DateTime.now().difference(at) < life) {
      return Future<T>.value(cached);
    }
    final running = _flight;
    if (running != null) return running;
    final epoch = _epoch;
    final run = load().then((value) {
      if (epoch != _epoch) return value;
      _value = value;
      _at = DateTime.now();
      return value;
    });
    _flight = run;
    return run.whenComplete(() {
      if (epoch == _epoch && identical(_flight, run)) _flight = null;
    });
  }
}
