import Foundation

/// Shared wall-clock marks for native cold-start investigation (debug only).
enum StartupTrace {
  #if DEBUG
  static let t0 = CFAbsoluteTimeGetCurrent()
  #endif

  static func mark(_ name: String) {
    #if DEBUG
    let ms = Int(((CFAbsoluteTimeGetCurrent() - t0) * 1000.0).rounded())
    NSLog("[startup-native] \(name)_ms=\(ms)")
    #endif
  }
}
