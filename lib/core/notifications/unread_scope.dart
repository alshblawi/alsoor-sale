import 'package:flutter/widgets.dart';

import 'unread_counts.dart';

class UnreadScope extends InheritedNotifier<UnreadCounts> {
  const UnreadScope({
    super.key,
    required UnreadCounts counts,
    required super.child,
  }) : super(notifier: counts);

  static UnreadCounts of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<UnreadScope>();
    assert(scope != null, 'UnreadScope is missing');
    return scope!.notifier!;
  }
}
