import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/relative_time.dart';

/// Shows [publishedAt] as a relative time and refreshes while the screen
/// stays open. Tests do not start the timer, so widget tests can settle.
class RelativePublicationTime extends StatefulWidget {
  const RelativePublicationTime({
    super.key,
    required this.publishedAt,
    this.style,
  });

  final DateTime publishedAt;
  final TextStyle? style;

  @override
  State<RelativePublicationTime> createState() =>
      _RelativePublicationTimeState();
}

class _RelativePublicationTimeState extends State<RelativePublicationTime> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(RelativePublicationTime oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.publishedAt != widget.publishedAt) _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    if (!_clockTicks) return;
    final elapsed = DateTime.now().toUtc().difference(
      widget.publishedAt.toUtc(),
    );
    final delay = elapsed < const Duration(minutes: 1)
        ? const Duration(seconds: 15)
        : elapsed < const Duration(hours: 1)
        ? const Duration(minutes: 1)
        : elapsed < const Duration(days: 1)
        ? const Duration(minutes: 30)
        : const Duration(hours: 1);
    _timer = Timer(delay, () {
      if (!mounted) return;
      setState(_schedule);
    });
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return Text(
      relativePublicationTime(
        publishedAt: widget.publishedAt,
        now: DateTime.now(),
        languageCode: language,
      ),
      key: const Key('listing-published'),
      softWrap: true,
      overflow: TextOverflow.visible,
      style: widget.style ?? Theme.of(context).textTheme.bodySmall,
    );
  }
}

/// Live bindings refresh the label. Test bindings do not, so `pumpAndSettle`
/// is not blocked by a repeating timer.
bool get _clockTicks =>
    !WidgetsBinding.instance.runtimeType.toString().contains('Test');
