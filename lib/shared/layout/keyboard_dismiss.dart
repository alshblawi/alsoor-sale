import 'package:flutter/widgets.dart';

/// Drops the current input focus so a numeric keyboard cannot stay up after
/// the field that opened it is no longer on screen.
void dismissKeyboard() {
  FocusManager.instance.primaryFocus?.unfocus();
}

/// Route changes keep an offstage tab alive. Unfocus before the next route
/// is shown so the keyboard follows the field that actually has focus.
class KeyboardDismissObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    dismissKeyboard();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    dismissKeyboard();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    dismissKeyboard();
  }
}
