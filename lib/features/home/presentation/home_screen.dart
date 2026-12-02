import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/brand_wordmark.dart';
import '../../../shared/widgets/fade_slide_in.dart';
import '../../../shared/widgets/section_header.dart';
import '../../ads/presentation/widgets/ads_section.dart';
import '../application/home_sections.dart';
import 'pinned_listings_section.dart';
import '../data/homepage_copy.dart';
import '../data/remote_config.dart';
import '../../ads/presentation/widgets/advertising_banner_section.dart';
import '../../categories/data/category_image_catalog.dart';
import '../../stories/data/official_story_repository.dart';
import '../../stories/presentation/official_stories_strip.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../../shared/layout/website_chrome.dart';
import '../../splash/presentation/splash_view.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _scroll = ScrollController();
  var _headlineStarted = false;
  RemoteConfigController? _remote;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AppScope.of(context).remoteConfig;
    if (!identical(_remote, next)) {
      _remote?.removeListener(_onRemote);
      _remote = next?..addListener(_onRemote);
    }
    if (_headlineStarted) return;
    _headlineStarted = true;
    _loadHeadline();
    _remote?.refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _remote?.refresh();
  }

  void _onRemote() {
    if (mounted) setState(() {});
  }

  bool get _showSlogan {
    final config = _remote?.config ?? RemoteConfig.fallback;
    return config.homeSloganVisible;
  }

  bool _show(String feature) {
    final config = _remote?.config ?? RemoteConfig.fallback;
    return config.featureEnabled(feature, Theme.of(context).platform);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _remote?.removeListener(_onRemote);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadHeadline() async {
    final repository = AppScope.of(context).homepageCopyRepository;
    if (!HomepageHeadlines.restored) {
      final preferences = await SharedPreferences.getInstance();
      await HomepageHeadlines.restore(preferences);
    }
    if (!mounted) return;
    await HomepageHeadlines.refresh(repository);
  }

  var _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final scope = AppScope.of(context);
      scope.listingsRefresh.changed();
      StoryRefresh.instance.ping();
      await Future.wait([
        HomepageHeadlines.refresh(scope.homepageCopyRepository),
        scope.remoteConfig?.refresh() ?? Future<void>.value(),
        CategoryImageCatalog.maybeOf(context)?.refresh(force: true) ??
            Future<void>.value(),
      ]);
    } finally {
      _refreshing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final padding = context.contentPadding;

    return Scaffold(
      backgroundColor: context.palette.background,
      body: RefreshIndicator(
        onRefresh: _refresh,
        edgeOffset: MediaQuery.paddingOf(context).top,
        color: theme.colorScheme.onSurface,
        backgroundColor: theme.colorScheme.surface,
        child: CustomScrollView(
          controller: _scroll,
          physics: pageRefreshPhysics,
          slivers: [
            if (!WebsiteChrome.isEnabled(context))
              SliverToBoxAdapter(
                child: _FortressHero(
                  showStories: _show('stories'),
                  showSlogan: _showSlogan,
                ),
              )
            else if (_showSlogan)
              SliverPadding(
                padding: padding.copyWith(top: AppSpacing.md),
                sliver: SliverToBoxAdapter(
                  child: FadeSlideIn(
                    child: const _HomeHeadline(),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.palette.background,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                ),
                child: Padding(
                  padding: padding.copyWith(
                    top: 8,
                    bottom: _feedBottomInset(context),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _RemoteNotice(),
                      if (_show('banners')) const AdvertisingBannerSection(),
                      // Homepage order: pinned, recommended, electronics, vehicles.
                      const PinnedListingsSection(
                        key: Key('home-pinned-section'),
                      ),
                      const Padding(
                        key: Key('home-recommended-gap'),
                        padding: EdgeInsets.only(top: homeSectionBreak),
                        child: _RecommendedSection(),
                      ),
                      const Padding(
                        key: Key('home-electronics-gap'),
                        padding: EdgeInsets.only(top: homeSectionBreak),
                        child: _ElectronicsSection(),
                      ),
                      const Padding(
                        key: Key('home-vehicles-gap'),
                        padding: EdgeInsets.only(top: homeSectionBreak),
                        child: _VehiclesSection(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: ColoredBox(color: context.palette.background),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecommendedSection extends StatelessWidget {
  const _RecommendedSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdsSection(
      key: const Key('home-recommended-section'),
      title: l10n.sectionRecommendedAds,
      underline: true,
      carouselKey: const Key('home-carousel-recommended'),
      loadPage: (afterAt, afterId) => loadHomeSection(
        AppScope.of(context).adsRepository,
        categories: const {},
        afterAt: afterAt,
        afterId: afterId,
      ),
      emptyIcon: Icons.auto_awesome_rounded,
      emptyTitle: l10n.recommendedEmptyTitle,
      emptyMessage: l10n.recommendedEmptyMessage,
    );
  }
}

class _ElectronicsSection extends StatelessWidget {
  const _ElectronicsSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdsSection(
      key: const Key('home-electronics-section'),
      title: l10n.categoryElectronics,
      underline: true,
      carouselKey: const Key('home-carousel-electronics'),
      loadPage: (afterAt, afterId) => loadHomeSection(
        AppScope.of(context).adsRepository,
        categories: homeElectronicsCategories,
        afterAt: afterAt,
        afterId: afterId,
      ),
      emptyIcon: Icons.devices_rounded,
      emptyTitle: l10n.categoryEmptyTitle(l10n.categoryElectronics),
      emptyMessage: l10n.categoryEmptyMessage,
    );
  }
}

class _VehiclesSection extends StatelessWidget {
  const _VehiclesSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdsSection(
      key: const Key('home-vehicles-section'),
      title: l10n.categoryVehicles,
      underline: true,
      carouselKey: const Key('home-carousel-vehicles'),
      loadPage: (afterAt, afterId) => loadHomeSection(
        AppScope.of(context).adsRepository,
        categories: homeVehicleCategories,
        afterAt: afterAt,
        afterId: afterId,
      ),
      emptyIcon: Icons.directions_car_outlined,
      emptyTitle: l10n.categoryEmptyTitle(l10n.categoryVehicles),
      emptyMessage: l10n.categoryEmptyMessage,
    );
  }
}

/// Splash sky, ice, and pearl sampled for the page under the fortress.
abstract final class _HomeColors {
  static const sky = SplashView.sky;
  static const ice = Color(0xFFFFFFFF);
  static const pearl = Color(0xFFFFFFFF);
  static const navy = SplashView.sloganInk;
  static const searchShadow = [
    BoxShadow(color: Color(0x14001A33), blurRadius: 18, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A000000), blurRadius: 2, offset: Offset(0, 1)),
  ];
}

class _RemoteNotice extends StatelessWidget {
  const _RemoteNotice();

  @override
  Widget build(BuildContext context) {
    final remote = AppScope.of(context).remoteConfig;
    if (remote == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: remote,
      builder: (context, _) {
        final config = remote.config;
        final language = Localizations.localeOf(context).languageCode;
        final announcement = config.announcement(language);
        final promoTitle = config.promoTitle(language);
        final promoBody = config.promoBody(language);
        final lines = <Widget>[];
        if (config.maintenance) {
          final custom = config.maintenanceText(language).trim();
          lines.add(
            Text(
              custom.isEmpty ? context.l10n.remoteMaintenance : custom,
              key: const Key('remote-maintenance'),
              textAlign: TextAlign.center,
            ),
          );
        }
        if (announcement != null) {
          lines.add(Text(announcement, key: const Key('remote-announcement')));
        }
        if (promoTitle != null || promoBody != null) {
          lines.add(
            Text(
              [promoTitle, promoBody].whereType<String>().join('\n'),
              key: const Key('remote-promo'),
              textAlign: TextAlign.center,
            ),
          );
        }
        if (lines.isEmpty) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final ink = context.palette.textPrimary;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: AppRadii.mdAll,
              border: Border.all(
                color: theme.brightness == Brightness.dark
                    ? context.palette.silver200
                    : const Color(0xFFE6E6E6),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: DefaultTextStyle.merge(
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: ink,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: lines,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HomeHeadline extends StatelessWidget {
  const _HomeHeadline();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: HomepageHeadlines.generation,
      builder: (context, _, _) {
        final arabic = Localizations.localeOf(context).languageCode == 'ar';
        final remote = arabic ? HomepageHeadlines.ar : HomepageHeadlines.en;
        final text = remote == null || remote.isEmpty
            ? l10n.homeHeadline
            : remote;
        return FittedBox(
          key: const Key('home-headline'),
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: context.palette.textPrimary,
              fontWeight: FontWeight.w700,
              height: 1.05,
              letterSpacing: arabic ? 0 : -0.4,
            ),
          ),
        );
      },
    );
  }
}

/// Space under the last home card.
///
/// The shell already ends the page above the tab bar, and the bar includes
/// the home-indicator inset. A one-line cushion here was the empty band
/// between the cards and the bar.
double _feedBottomInset(BuildContext context) => 8;

/// Fortress header. The splash plate is cropped to the sky and towers,
/// then fades into the pearl page.
class _FortressHero extends StatelessWidget {
  const _FortressHero({required this.showStories, required this.showSlogan});

  final bool showStories;
  final bool showSlogan;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(color: context.palette.background),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, top + 8, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _HomeHeader(),
              if (showStories)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: OfficialStoriesStrip(embedded: true),
                    ),
                  ),
                ),
              if (showSlogan) ...[
                const SizedBox(height: 16),
                const _HomeHeadline(),
              ],
              const SizedBox(height: 16),
              AppSearchField(
                hintText: l10n.searchHint,
                prominent: true,
                radius: BorderRadius.circular(34),
                borderColor: Theme.of(context).brightness == Brightness.dark
                    ? context.palette.silver200
                    : const Color(0xFFE6E6E6),
                shadows: _HomeColors.searchShadow,
                onTap: () => context.push(AppRoutes.search),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Menu stays on the physical right. Appearance stays on the physical left.
/// Neither control follows RTL. Language stays in Settings.
class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  static const double _size = 40;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ink = context.palette.textPrimary;
    final screen = MediaQuery.sizeOf(context).width;
    return SizedBox(
      height: 48,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final inset = (screen - constraints.maxWidth) / 2;
          final guard = inset + _size + 8;
          return OverflowBox(
            alignment: Alignment.center,
            minWidth: screen,
            maxWidth: screen,
            child: SizedBox(
              width: screen,
              height: 48,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      height: 48,
                      width: screen,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: guard),
                        child: Center(
                          child: BrandWordmark(
                            key: const Key('home-wordmark'),
                            prominent: true,
                            color: ink,
                            accent: ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: inset,
                    top: (48 - _size) / 2,
                    child: const _AppearanceToggle(),
                  ),
                  Positioned(
                    right: inset,
                    top: (48 - _size) / 2,
                    child: _FixedIconButton(
                      key: const Key('home-menu'),
                      tooltip: l10n.menuOpen,
                      icon: Icons.menu_rounded,
                      onPressed: () => context.push(AppRoutes.menu),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AppearanceToggle extends StatelessWidget {
  const _AppearanceToggle();

  @override
  Widget build(BuildContext context) {
    final theme = AppScope.of(context).themeController;
    return ListenableBuilder(
      listenable: theme,
      builder: (context, _) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return _FixedIconButton(
          key: const Key('home-theme'),
          tooltip: context.l10n.homeThemeToggle,
          icon: dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          onPressed: () {
            theme.setSetting(
              dark ? AppThemeSetting.light : AppThemeSetting.dark,
            );
          },
        );
      },
    );
  }
}

class _FixedIconButton extends StatelessWidget {
  const _FixedIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _HomeHeader._size,
      height: _HomeHeader._size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.palette.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? context.palette.silver200
                : const Color(0xFFE6E6E6),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12001A33),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: IconButton(
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          color: context.palette.textPrimary,
          constraints: const BoxConstraints.tightFor(width: 40, height: 40),
          onPressed: onPressed,
          icon: Icon(icon, size: 20),
        ),
      ),
    );
  }
}
