import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/brand_wordmark.dart';

/// Colorful 3D onboarding tiles under `assets/icons/onboarding/`.
abstract final class OnboardingIcons {
  static const base = 'assets/icons/onboarding';
  static const cornerRadius = 13.0;

  static String path(String stem) => '$base/$stem.png';
}

/// First-launch introduction. Guests continue to the home screen and can
/// browse without creating an account.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final _page = PageController();
  late final AnimationController _float;
  var _index = 0;
  var _leaving = false;
  var _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
      animationBehavior: AnimationBehavior.preserve,
    );
  }

  bool get _inWidgetTest => WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final media = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final platform = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    final reduce = media || platform || _inWidgetTest;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (_reduceMotion) {
        _float.stop();
        _float.value = 0;
      } else if (!_float.isAnimating) {
        _float.repeat();
      }
    } else if (!_reduceMotion && !_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    _page.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    await AppScope.of(context).onboarding?.complete();
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  void _next() {
    _page.nextPage(duration: AppDurations.medium, curve: AppCurves.standard);
  }

  void _back() {
    _page.previousPage(
      duration: AppDurations.medium,
      curve: AppCurves.standard,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = _pages(l10n);
    final last = _index == pages.length - 1;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _leaving || _index == 0) return;
        _back();
      },
      child: Scaffold(
        key: const Key('onboarding-screen'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(onSkip: _leaving ? null : _finish),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: PageView.builder(
                    controller: _page,
                    itemCount: pages.length,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (context, index) {
                      return AnimatedBuilder(
                        animation: _page,
                        builder: (context, child) {
                          var pageOffset = 0.0;
                          if (_page.hasClients && _page.position.haveDimensions) {
                            pageOffset = (_page.page ?? _index.toDouble()) - index;
                          } else {
                            pageOffset = (_index - index).toDouble();
                          }
                          return _OnboardingPage(
                            key: ValueKey(pages[index].title),
                            page: pages[index],
                            float: _float,
                            reduceMotion: _reduceMotion,
                            pageOffset: pageOffset,
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _PageDots(index: _index, count: pages.length),
                const SizedBox(height: AppSpacing.lg),
                if (_index > 0) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _SpringTextButton(
                      key: const Key('onboarding-back'),
                      onPressed: _leaving ? null : _back,
                      child: Text(l10n.onboardingBack),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                _SpringFilledButton(
                  key: Key(last ? 'onboarding-start' : 'onboarding-next'),
                  onPressed: _leaving ? null : (last ? _finish : _next),
                  child: Text(
                    last ? l10n.onboardingStart : l10n.onboardingNext,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<_IntroPage> _pages(AppLocalizations l10n) => [
    _IntroPage(
      hero: 'browse',
      satellites: const ['car', 'home'],
      title: l10n.onboardingBrowseTitle,
      body: l10n.onboardingBrowseBody,
    ),
    _IntroPage(
      hero: 'search',
      satellites: const ['store', 'tools'],
      title: l10n.onboardingSearchTitle,
      body: l10n.onboardingSearchBody,
    ),
    _IntroPage(
      hero: 'publish',
      satellites: const ['camera', 'deal'],
      title: l10n.onboardingPublishTitle,
      body: l10n.onboardingPublishBody,
    ),
    _IntroPage(
      hero: 'chat',
      satellites: const ['phone', 'whatsapp'],
      title: l10n.onboardingContactTitle,
      body: l10n.onboardingContactBody,
    ),
  ];
}

class _IntroPage {
  const _IntroPage({
    required this.hero,
    required this.satellites,
    required this.title,
    required this.body,
  });

  final String hero;
  final List<String> satellites;
  final String title;
  final String body;
}

class _Header extends StatelessWidget {
  const _Header({required this.onSkip});

  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: _SpringTextButton(
            key: const Key('onboarding-skip'),
            onPressed: onSkip,
            child: Text(context.l10n.onboardingSkip),
          ),
        ),
        const BrandWordmark(fontSize: 20),
      ],
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    super.key,
    required this.page,
    required this.float,
    required this.reduceMotion,
    required this.pageOffset,
  });

  final _IntroPage page;
  final Animation<double> float;
  final bool reduceMotion;
  final double pageOffset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slide = reduceMotion ? 0.0 : (pageOffset * 28).clamp(-48.0, 48.0);
    final fade = reduceMotion
        ? 1.0
        : (1.0 - pageOffset.abs() * 0.55).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final short = constraints.maxHeight < 560;
        return Opacity(
          opacity: fade,
          child: Transform.translate(
            offset: Offset(slide, 0),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    RepaintBoundary(
                      child: _IntroMark(
                        page: page,
                        compact: short,
                        float: float,
                        reduceMotion: reduceMotion,
                      ),
                    ),
                    SizedBox(height: short ? AppSpacing.lg : AppSpacing.xl),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: _StaggeredCopy(
                        title: page.title,
                        body: page.body,
                        titleStyle: theme.textTheme.headlineSmall,
                        bodyStyle: theme.textTheme.bodyLarge?.copyWith(
                          color: context.palette.textSecondary,
                          height: 1.45,
                        ),
                        reduceMotion: reduceMotion,
                        pageOffset: pageOffset,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StaggeredCopy extends StatelessWidget {
  const _StaggeredCopy({
    required this.title,
    required this.body,
    required this.titleStyle,
    required this.bodyStyle,
    required this.reduceMotion,
    required this.pageOffset,
  });

  final String title;
  final String body;
  final TextStyle? titleStyle;
  final TextStyle? bodyStyle;
  final bool reduceMotion;
  final double pageOffset;

  @override
  Widget build(BuildContext context) {
    final settled = pageOffset.abs() < 0.02;
    Widget wrap({
      required int order,
      required Widget child,
    }) {
      if (reduceMotion || !settled) return child;
      final delay = Duration(milliseconds: 40 + order * 70);
      final total = delay + AppDurations.medium;
      final start = delay.inMicroseconds / total.inMicroseconds;
      return TweenAnimationBuilder<double>(
        key: ValueKey('copy-$title-$order'),
        tween: Tween(begin: 0, end: 1),
        duration: total,
        curve: Interval(start, 1, curve: AppCurves.emphasized),
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - value)),
            child: child,
          ),
        ),
        child: child,
      );
    }

    return Column(
      children: [
        wrap(
          order: 0,
          child: Text(title, textAlign: TextAlign.center, style: titleStyle),
        ),
        const SizedBox(height: AppSpacing.sm),
        wrap(
          order: 1,
          child: Text(body, textAlign: TextAlign.center, style: bodyStyle),
        ),
      ],
    );
  }
}

class _IntroMark extends StatelessWidget {
  const _IntroMark({
    required this.page,
    required this.compact,
    required this.float,
    required this.reduceMotion,
  });

  final _IntroPage page;
  final bool compact;
  final Animation<double> float;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final canvas = compact ? 176.0 : 228.0;
    final hero = compact ? 104.0 : 132.0;
    final direction = Directionality.of(context);

    return SizedBox(
      width: canvas,
      height: canvas,
      child: AnimatedBuilder(
        animation: float,
        builder: (context, _) {
          final t = reduceMotion ? 0.0 : float.value * math.pi * 2;
          final heroY = reduceMotion ? 0.0 : math.sin(t) * 6;
          final satA = reduceMotion
              ? Offset.zero
              : Offset(math.cos(t) * 3, math.sin(t + 0.8) * 5);
          final satB = reduceMotion
              ? Offset.zero
              : Offset(math.cos(t + 2.1) * 3.5, math.sin(t + 1.6) * 4.5);

          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Transform.translate(
                offset: Offset(0, heroY),
                child: _TileIcon(
                  stem: page.hero,
                  size: hero,
                  softShadow: true,
                ),
              ),
              if (page.satellites.isNotEmpty)
                Positioned.directional(
                  textDirection: direction,
                  top: compact ? 2 : 8,
                  end: compact ? 0 : 2,
                  child: Transform.translate(
                    offset: satA,
                    child: _TileIcon(
                      stem: page.satellites.first,
                      size: compact ? 48 : 56,
                    ),
                  ),
                ),
              if (page.satellites.length > 1)
                Positioned.directional(
                  textDirection: direction,
                  bottom: compact ? 6 : 12,
                  start: compact ? 0 : 2,
                  child: Transform.translate(
                    offset: satB,
                    child: _TileIcon(
                      stem: page.satellites[1],
                      size: compact ? 48 : 56,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _TileIcon extends StatelessWidget {
  const _TileIcon({
    required this.stem,
    required this.size,
    this.softShadow = false,
  });

  final String stem;
  final double size;
  final bool softShadow;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(OnboardingIcons.cornerRadius),
        boxShadow: softShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.35 : 0.12),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.28 : 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(OnboardingIcons.cornerRadius),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          OnboardingIcons.path(stem),
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) =>
              SizedBox(width: size, height: size),
        ),
      ),
    );
  }
}

/// Active page mark widens and takes the accent color.
class _PageDots extends StatelessWidget {
  const _PageDots({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var dot = 0; dot < count; dot++) ...[
          if (dot > 0) const SizedBox(width: AppSpacing.xs),
          _Dot(key: Key('onboarding-dot-$dot'), active: dot == index),
        ],
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({super.key, required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnimatedContainer(
      duration: AppDurations.medium,
      curve: AppCurves.standard,
      width: active ? 26 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: active ? palette.accent : palette.silver300,
        borderRadius: AppRadii.pillAll,
      ),
    );
  }
}

class _SpringFilledButton extends StatefulWidget {
  const _SpringFilledButton({
    super.key,
    required this.onPressed,
    required this.child,
  });

  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_SpringFilledButton> createState() => _SpringFilledButtonState();
}

class _SpringFilledButtonState extends State<_SpringFilledButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press;

  @override
  void initState() {
    super.initState();
    _press = AnimationController.unbounded(vsync: this, value: 1);
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _press.value = target;
      return;
    }
    _press.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 420, damping: 28),
        _press.value,
        target,
        0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: widget.onPressed == null
          ? null
          : (_) => _animateTo(0.96),
      onPointerUp: widget.onPressed == null ? null : (_) => _animateTo(1),
      onPointerCancel: widget.onPressed == null ? null : (_) => _animateTo(1),
      child: AnimatedBuilder(
        animation: _press,
        builder: (context, child) => Transform.scale(
          scale: _press.value,
          child: child,
        ),
        child: FilledButton(
          onPressed: widget.onPressed,
          child: widget.child,
        ),
      ),
    );
  }
}

class _SpringTextButton extends StatefulWidget {
  const _SpringTextButton({
    super.key,
    required this.onPressed,
    required this.child,
  });

  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_SpringTextButton> createState() => _SpringTextButtonState();
}

class _SpringTextButtonState extends State<_SpringTextButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press;

  @override
  void initState() {
    super.initState();
    _press = AnimationController.unbounded(vsync: this, value: 1);
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _press.value = target;
      return;
    }
    _press.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 420, damping: 28),
        _press.value,
        target,
        0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: widget.onPressed == null
          ? null
          : (_) => _animateTo(0.96),
      onPointerUp: widget.onPressed == null ? null : (_) => _animateTo(1),
      onPointerCancel: widget.onPressed == null ? null : (_) => _animateTo(1),
      child: AnimatedBuilder(
        animation: _press,
        builder: (context, child) => Transform.scale(
          scale: _press.value,
          child: child,
        ),
        child: TextButton(
          onPressed: widget.onPressed,
          child: widget.child,
        ),
      ),
    );
  }
}
