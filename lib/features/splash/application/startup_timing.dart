import 'package:flutter/foundation.dart';

/// Shared cold-start stopwatch for splash / main timing logs.
class StartupTiming {
  StartupTiming._();

  static final Stopwatch clock = Stopwatch();

  static bool loggedOrbitTick = false;
  static bool loggedIconsPainted = false;
  static bool loggedContentFrame = false;

  static void start() {
    clock
      ..reset()
      ..start();
    loggedOrbitTick = false;
    loggedIconsPainted = false;
    loggedContentFrame = false;
  }

  static void mark(String name, {String? extra}) {
    if (!kDebugMode) return;
    final suffix = extra == null ? '' : ' $extra';
    debugPrint('[startup] ${name}_ms=${clock.elapsedMilliseconds}$suffix');
  }
}
