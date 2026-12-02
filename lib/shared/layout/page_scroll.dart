import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// iOS bounce that still allows a pull when the list is shorter than the screen.
const pageRefreshPhysics = AlwaysScrollableScrollPhysics(
  parent: BouncingScrollPhysics(),
);

/// One light tap when a pull crosses the refresh threshold.
///
/// Reduced motion skips the tap. The scroll itself still bounces.
class RefreshCue extends StatefulWidget {
  const RefreshCue({super.key, required this.child});

  final Widget child;

  @override
  State<RefreshCue> createState() => _RefreshCueState();
}

class _RefreshCueState extends State<RefreshCue> {
  var _tripped = false;

  bool _onNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final pulled =
        notification.metrics.minScrollExtent - notification.metrics.pixels;
    if (pulled >= 72) {
      if (!_tripped && !MediaQuery.disableAnimationsOf(context)) {
        _tripped = true;
        HapticFeedback.lightImpact();
      }
    } else if (pulled < 12) {
      _tripped = false;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onNotification,
      child: widget.child,
    );
  }
}
