import 'package:flutter/widgets.dart';

/// True on the public website, including layout tests that opt in.
///
/// Native iOS and Android builds leave this disabled, so their screens stay
/// on the mobile shell.
class WebsiteChrome extends InheritedWidget {
  const WebsiteChrome({super.key, required this.enabled, required super.child});

  final bool enabled;

  static bool isEnabled(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<WebsiteChrome>();
    return scope?.enabled ?? false;
  }

  @override
  bool updateShouldNotify(WebsiteChrome oldWidget) =>
      oldWidget.enabled != enabled;
}
