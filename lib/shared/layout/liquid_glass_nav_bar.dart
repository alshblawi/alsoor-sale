import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Floating Instagram-style liquid-glass tab bar with a spring-driven
/// selection capsule. A single [BackdropFilter] stays behind the destinations
/// so tab animation does not rebuild page content.
class LiquidGlassNavBar extends StatefulWidget {
  const LiquidGlassNavBar({
    super.key,
    required this.selectedIndex,
    required this.destinationCount,
    required this.child,
  });

  final int selectedIndex;
  final int destinationCount;
  final Widget child;

  static const Key barKey = Key('liquid-glass-nav');
  static const Key capsuleKey = Key('liquid-glass-nav-capsule');

  @override
  State<LiquidGlassNavBar> createState() => _LiquidGlassNavBarState();
}

class _LiquidGlassNavBarState extends State<LiquidGlassNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _capsule;
  double _from = 0;
  double _to = 0;

  static final SpringDescription _spring = SpringDescription(
    mass: 1,
    stiffness: 220,
    damping: 22,
  );

  @override
  void initState() {
    super.initState();
    _to = widget.selectedIndex.toDouble();
    _from = _to;
    _capsule = AnimationController.unbounded(vsync: this)..value = _to;
  }

  @override
  void didUpdateWidget(covariant LiquidGlassNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex == widget.selectedIndex) return;
    _from = _capsule.value;
    _to = widget.selectedIndex.toDouble();
    final velocity = _capsule.isAnimating
        ? (_capsule.value - _from) * 8
        : 0.0;
    _capsule.animateWith(
      SpringSimulation(_spring, _from, _to, velocity),
    );
  }

  @override
  void dispose() {
    _capsule.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Padding(
      key: LiquidGlassNavBar.barKey,
      padding: EdgeInsets.fromLTRB(
        12 + safe.left,
        0,
        12 + safe.right,
        8 + safe.bottom,
      ),
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? const [
                          Color(0x992A2A2E),
                          Color(0x851C1C1F),
                        ]
                      : const [
                          Color(0xB8FFFFFF),
                          Color(0x99F4F4F6),
                        ],
                ),
                border: Border.all(
                  width: 1,
                  color: dark
                      ? const Color(0x55FFFFFF)
                      : const Color(0x99FFFFFF),
                ),
                boxShadow: [
                  BoxShadow(
                    color: dark
                        ? const Color(0x66000000)
                        : const Color(0x1A000000),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                  BoxShadow(
                    color: dark
                        ? const Color(0x22FFFFFF)
                        : const Color(0x66FFFFFF),
                    blurRadius: 0.5,
                    offset: const Offset(0, -0.5),
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          border: Border(
                            top: BorderSide(
                              color: dark
                                  ? const Color(0x33FFFFFF)
                                  : const Color(0xCCFFFFFF),
                              width: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final count = math.max(1, widget.destinationCount);
                        final slot = constraints.maxWidth / count;
                        final rtl =
                            Directionality.of(context) == TextDirection.rtl;
                        final capsuleWidth = slot - 10;
                        final capsuleHeight = constraints.maxHeight - 10;

                        Widget capsuleFor(double animatedIndex) {
                          final visual = rtl
                              ? (count - 1) - animatedIndex
                              : animatedIndex;
                          final left = visual * slot + 5;
                          return Positioned(
                            key: LiquidGlassNavBar.capsuleKey,
                            left: left,
                            top: 5,
                            width: capsuleWidth,
                            height: capsuleHeight,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: dark
                                      ? const [
                                          Color(0x55FFFFFF),
                                          Color(0x22FFFFFF),
                                        ]
                                      : const [
                                          Color(0xE6FFFFFF),
                                          Color(0xB3F0F0F2),
                                        ],
                                ),
                                border: Border.all(
                                  color: dark
                                      ? const Color(0x40FFFFFF)
                                      : const Color(0x80FFFFFF),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: dark
                                        ? const Color(0x33000000)
                                        : const Color(0x14000000),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        if (reduceMotion) {
                          return Stack(
                            children: [
                              capsuleFor(widget.selectedIndex.toDouble()),
                            ],
                          );
                        }

                        return AnimatedBuilder(
                          animation: _capsule,
                          builder: (context, _) {
                            return Stack(
                              children: [capsuleFor(_capsule.value)],
                            );
                          },
                        );
                      },
                    ),
                  ),
                  MediaQuery.removePadding(
                    context: context,
                    removeLeft: true,
                    removeRight: true,
                    removeBottom: true,
                    child: widget.child,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Subtle scale transition for a selected nav glyph without shifting layout.
class LiquidGlassNavIcon extends StatelessWidget {
  const LiquidGlassNavIcon({
    super.key,
    required this.selected,
    required this.child,
  });

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: selected ? 1.12 : 1.0),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: child,
    );
  }
}
