import 'package:flutter/widgets.dart';

/// Index of the visible bottom-tab branch. Home is 0.
class ActiveBranch extends InheritedWidget {
  const ActiveBranch({super.key, required this.index, required super.child});

  final int index;

  static int? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ActiveBranch>()?.index;
  }

  @override
  bool updateShouldNotify(ActiveBranch oldWidget) => oldWidget.index != index;
}
