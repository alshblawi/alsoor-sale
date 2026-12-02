import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/brand_wordmark.dart';
import '../../../shared/widgets/fade_slide_in.dart';

/// First-launch introduction. Guests continue to the home screen and can
/// browse without creating an account.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  var _index = 0;
  var _leaving = false;

  @override
  void dispose() {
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
                  child: PageView(
                    controller: _page,
                    onPageChanged: (index) => setState(() => _index = index),
                    children: [
                      for (final page in pages)
                        _OnboardingPage(key: ValueKey(page.title), page: page),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _PageDots(index: _index, count: pages.length),
                const SizedBox(height: AppSpacing.lg),
                if (_index > 0) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const Key('onboarding-back'),
                      onPressed: _leaving ? null : _back,
                      child: Text(l10n.onboardingBack),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                FilledButton(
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
      icon: Icons.grid_view_rounded,
      satellites: const [Icons.directions_car_rounded, Icons.apartment_rounded],
      title: l10n.onboardingBrowseTitle,
      body: l10n.onboardingBrowseBody,
    ),
    _IntroPage(
      icon: Icons.search_rounded,
      satellites: const [Icons.storefront_rounded, Icons.handyman_rounded],
      title: l10n.onboardingSearchTitle,
      body: l10n.onboardingSearchBody,
    ),
    _IntroPage(
      icon: Icons.post_add_rounded,
      satellites: const [Icons.photo_camera_rounded, Icons.sell_rounded],
      title: l10n.onboardingPublishTitle,
      body: l10n.onboardingPublishBody,
    ),
    _IntroPage(
      icon: Icons.forum_rounded,
      satellites: const [Icons.call_rounded, Icons.chat_rounded],
      title: l10n.onboardingContactTitle,
      body: l10n.onboardingContactBody,
    ),
  ];
}

class _IntroPage {
  const _IntroPage({
    required this.icon,
    required this.satellites,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final List<IconData> satellites;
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
          child: TextButton(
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
  const _OnboardingPage({super.key, required this.page});

  final _IntroPage page;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final short = constraints.maxHeight < 560;
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FadeSlideIn(
                  duration: AppDurations.medium,
                  child: _IntroMark(page: page, compact: short),
                ),
                SizedBox(height: short ? AppSpacing.lg : AppSpacing.xl),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 70),
                  duration: AppDurations.medium,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Column(
                      children: [
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          page.body,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: context.palette.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _IntroMark extends StatelessWidget {
  const _IntroMark({required this.page, required this.compact});

  final _IntroPage page;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final canvas = compact ? 168.0 : 220.0;
    final disc = compact ? 112.0 : 148.0;
    final direction = Directionality.of(context);
    return SizedBox(
      width: canvas,
      height: canvas,
      child: Stack(
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: palette.heroGradient,
              border: Border.all(color: palette.silver100),
              boxShadow: AppShadows.soft,
            ),
            child: SizedBox(
              width: disc,
              height: disc,
              child: Icon(
                page.icon,
                size: compact ? 48 : 64,
                color: palette.accent,
              ),
            ),
          ),
          if (page.satellites.isNotEmpty)
            Positioned.directional(
              textDirection: direction,
              top: compact ? 6 : 12,
              end: compact ? 4 : 8,
              child: _MiniIcon(icon: page.satellites.first, compact: compact),
            ),
          if (page.satellites.length > 1)
            Positioned.directional(
              textDirection: direction,
              bottom: compact ? 10 : 16,
              start: compact ? 0 : 4,
              child: _MiniIcon(icon: page.satellites[1], compact: compact),
            ),
        ],
      ),
    );
  }
}

class _MiniIcon extends StatelessWidget {
  const _MiniIcon({required this.icon, required this.compact});

  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final size = compact ? 40.0 : 48.0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        shape: BoxShape.circle,
        border: Border.all(color: palette.silver100),
        boxShadow: AppShadows.subtle,
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, size: compact ? 18 : 22, color: palette.textPrimary),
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
