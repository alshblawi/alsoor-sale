import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../routing/app_routes.dart';
import '../../../../shared/layout/active_branch.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../data/banner_repository.dart';
import '../../data/public_image_store.dart';
import '../../../home/data/home_snapshot.dart';
import '../cached_public_image.dart';

/// Advertising carousel. Hidden when no banner is active.
class AdvertisingBannerSection extends StatefulWidget {
  const AdvertisingBannerSection({
    super.key,
    this.autoSlideInterval,
    this.onCategories = false,
  });

  /// When null, banners advance every 5 seconds outside widget tests.
  final Duration? autoSlideInterval;
  final bool onCategories;

  static const slideEvery = Duration(seconds: 5);
  static const maxSlides = 10;

  /// Standard / high-res banner frame: 1200×400 and 2400×800 (exactly 3:1).
  static const aspectRatio = 3.0;

  /// PageView fraction when multiple banners are active.
  ///
  /// Derivation for ~25% neighbor peeks when stationary:
  /// let W = viewport width, f = viewportFraction, slide width w = f·W.
  /// Peek each side = ((1 − f) / 2)·W. Require peek = 0.25·w:
  /// ((1 − f) / 2)·W = 0.25·f·W ⇒ 1 − f = 0.5·f ⇒ f = 2/3.
  /// Gap [bannerGap] is applied as horizontal padding inside each page slot.
  /// Banner content width b = w − gap; height = b / [aspectRatio].
  static const multiViewportFraction = 2 / 3;

  /// Logical pixels between adjacent banner cards (10–12 range).
  static const bannerGap = 11.0;

  /// Widget tests replace the device browser. Production leaves this null.
  static Future<bool> Function(Uri uri)? debugLaunch;

  @override
  State<AdvertisingBannerSection> createState() =>
      _AdvertisingBannerSectionState();
}

class _AdvertisingBannerSectionState extends State<AdvertisingBannerSection>
    with WidgetsBindingObserver {
  static bool debugAutoSlide = true;

  PageController? _page;
  Timer? _timer;
  StreamSubscription<void>? _updates;
  GoRouterDelegate? _router;
  Listenable? _refresh;
  late List<HomeBanner>? _banners =
      widget.onCategories || HomeSnapshot.banners.isEmpty
      ? null
      : List<HomeBanner>.of(HomeSnapshot.banners);
  Object? _error;
  late var _loading = widget.onCategories || HomeSnapshot.banners.isEmpty;
  var _visible = false;
  var _request = 0;
  var _hold = false;
  var _index = 0;
  var _resumed = true;
  var _inView = true;
  var _many = false;
  var _watching = false;
  var _slideCount = 0;
  ScrollPosition? _scroll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncViewport();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final refresh = AppScope.of(context).listingsRefresh;
    if (!identical(_refresh, refresh)) {
      _refresh?.removeListener(_onRefresh);
      _refresh = refresh..addListener(_onRefresh);
    }
    final router = GoRouter.maybeOf(context)?.routerDelegate;
    if (!identical(_router, router)) {
      _router?.removeListener(_onLocation);
      _router = router?..addListener(_onLocation);
    }
    _bindScroll();
    _syncVisibility();
    _watch();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router?.removeListener(_onLocation);
    _refresh?.removeListener(_onRefresh);
    _scroll?.removeListener(_onScroll);
    _updates?.cancel();
    _timer?.cancel();
    _page?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed == _resumed) return;
    _resumed = resumed;
    _syncVisibility();
  }

  void _bindScroll() {
    final position = Scrollable.maybeOf(context)?.position;
    if (identical(_scroll, position)) return;
    _scroll?.removeListener(_onScroll);
    _scroll = position?..addListener(_onScroll);
  }

  void _onScroll() => _syncViewport();

  void _syncViewport() {
    if (!mounted) return;
    final object = context.findRenderObject();
    if (object is! RenderBox || !object.attached || !object.hasSize) return;
    final top = object.localToGlobal(Offset.zero).dy;
    final height = MediaQuery.sizeOf(context).height;
    final inView = top < height && top + object.size.height > 0;
    if (inView == _inView) return;
    _inView = inView;
    if (inView) {
      _restart();
    } else {
      _stop();
    }
  }

  void _onLocation() => _syncVisibility();

  void _onRefresh() {
    if (_visible) unawaited(reload());
  }

  void _watch() {
    if (_watching) return;
    _watching = true;
    _updates = AppScope.of(context).bannerRepository.watchHome().listen((_) {
      if (mounted) unawaited(reload());
    });
  }

  void _syncVisibility() {
    final visible = _pageVisible;
    if (visible == _visible) return;
    _visible = visible;
    if (!visible) {
      _stop();
      return;
    }
    unawaited(reload());
  }

  /// Loads the public banners again. A newer request replaces an older one.
  Future<void> reload() async {
    final request = ++_request;
    try {
      final banners = await _load();
      if (!mounted || request != _request) return;
      _dropCachedImages(banners);
      if (!widget.onCategories)
        unawaited(HomeSnapshot.rememberBanners(banners));
      setState(() {
        _banners = banners;
        _error = null;
        _loading = false;
        _fitPage(banners.length);
      });
    } catch (error, stack) {
      debugPrint('Home banners could not be loaded: $error\n$stack');
      if (!mounted || request != _request) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  bool get _pageVisible {
    if (!_resumed || !_inView) return false;
    final path = _router?.currentConfiguration.uri.path;
    if (widget.onCategories && path == '/overlay${AppRoutes.categories}') {
      return true;
    }
    final branch = ActiveBranch.maybeOf(context);
    if (branch != null && branch != (widget.onCategories ? 1 : 0)) return false;
    if (path == null) return true;
    if (widget.onCategories) return path == AppRoutes.categories;
    return path == AppRoutes.home || path == '/';
  }

  void _fitPage(int count) {
    final many = count >= 2;
    if (count == 0 || (_page != null && many != _many)) {
      _page?.dispose();
      _page = null;
      _index = 0;
    }
    _many = many;
  }

  void _dropCachedImages(List<HomeBanner> next) {
    final nextUrls = {for (final banner in next) banner.imageUrl};
    for (final previous in _banners ?? const <HomeBanner>[]) {
      if (nextUrls.contains(previous.imageUrl)) continue;
      NetworkImage(previous.imageUrl).evict();
      unawaited(PublicImageStore.forget(previous.imageUrl));
    }
  }

  Future<List<HomeBanner>> _load() {
    final scope = AppScope.of(context);
    return scope.bannerRepository.fetchHome(
      languageCode: Localizations.localeOf(context).languageCode,
      countryId: scope.browseCountry?.countryId,
      onCategories: widget.onCategories,
    );
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _arm(List<HomeBanner> banners) {
    _slideCount = banners.length;
    if (_hold || banners.length < 2 || !_pageVisible) {
      if (!_hold) _stop();
      return;
    }
    if (_timer != null) return;
    _schedule();
  }

  /// Starts a fresh 5-second wait after a swipe or when the slider returns.
  void _restart() {
    _stop();
    if (_hold || _slideCount < 2 || !_pageVisible) return;
    _schedule();
  }

  void _schedule() {
    if (!debugAutoSlide || _timer != null) return;
    final binding = WidgetsBinding.instance.runtimeType.toString();
    if (widget.autoSlideInterval == null &&
        binding.contains('TestWidgetsFlutterBinding')) {
      return;
    }
    final interval =
        widget.autoSlideInterval ?? AdvertisingBannerSection.slideEvery;
    _timer = Timer.periodic(interval, (_) {
      if (_hold ||
          !_pageVisible ||
          !mounted ||
          _page == null ||
          !_page!.hasClients) {
        return;
      }
      final current = _page!.page?.round() ?? _index;
      _page!.animateToPage(
        current + 1,
        duration: AppDurations.medium,
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _open(HomeBanner banner) async {
    if (!bannerAcceptsTap(banner)) return;
    unawaited(AppScope.of(context).bannerRepository.recordClick(banner.id));
    final value = banner.linkValue!.trim();
    if (banner.linkType == 'listing') {
      if (!mounted) return;
      context.push(AppRoutes.listingPath(value));
      return;
    }
    final uri = bannerWebsiteUri(value);
    if (uri == null) {
      _showLinkError();
      return;
    }
    try {
      final launch = AdvertisingBannerSection.debugLaunch;
      final opened = launch == null
          ? await launchUrl(uri, mode: LaunchMode.externalApplication)
          : await launch(uri);
      if (!opened) _showLinkError();
    } catch (error, stack) {
      debugPrint('Banner link could not be opened: $error\n$stack');
      _showLinkError();
    }
  }

  void _showLinkError() {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.bannerLinkFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final banners = (_banners ?? const <HomeBanner>[])
        .where((banner) => banner.imageUrl.isNotEmpty)
        .take(AdvertisingBannerSection.maxSlides)
        .toList();
    if (_loading && _banners == null) {
      return const _BannerFrame(child: _BannerSurface());
    }
    if (_error != null && banners.isEmpty) {
      final l10n = context.l10n;
      return _BannerFrame(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l10n.menuCouldNotLoad, textAlign: TextAlign.center),
            TextButton(
              key: const Key('advertising-retry'),
              onPressed: reload,
              child: Text(l10n.authRetry),
            ),
          ],
        ),
      );
    }
    if (banners.isEmpty) return const SizedBox.shrink();
    return _carousel(banners);
  }

  Widget _carousel(List<HomeBanner> banners) {
    _arm(banners);
    final many = banners.length >= 2;
    final fraction = many
        ? AdvertisingBannerSection.multiViewportFraction
        : 1.0;
    final gap = many ? AdvertisingBannerSection.bannerGap : 0.0;
    if (_page == null || _page!.viewportFraction != fraction) {
      final previous = _page;
      final initial = many ? banners.length * 500 : 0;
      _page = PageController(initialPage: initial, viewportFraction: fraction);
      _index = many ? initial % banners.length : 0;
      // Dispose after the new controller is assigned so builders never see null.
      WidgetsBinding.instance.addPostFrameCallback((_) => previous?.dispose());
    }
    final logical = _index % banners.length;
    return Padding(
      padding: EdgeInsets.only(
        bottom: widget.onCategories ? 0 : homeSectionBreak,
      ),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : MediaQuery.sizeOf(context).width;
              // Full-bleed viewport so 25% peeks are not clipped by a narrower box.
              final viewport = maxWidth;
              final slot = viewport * fraction;
              final contentWidth = (slot - gap).clamp(1.0, slot);
              final height =
                  contentWidth / AdvertisingBannerSection.aspectRatio;
              // Extra vertical room so soft shadows are not clipped.
              const shadowPad = 12.0;
              final slider = Listener(
                onPointerDown: (_) {
                  _hold = true;
                  _stop();
                },
                onPointerUp: (_) {
                  _hold = false;
                  _restart();
                },
                onPointerCancel: (_) {
                  _hold = false;
                  _restart();
                },
                child: SizedBox(
                  width: viewport,
                  height: height + shadowPad * 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: shadowPad),
                    child: PageView.builder(
                      key: const Key('advertising-slider'),
                      controller: _page,
                      clipBehavior: Clip.none,
                      padEnds: true,
                      allowImplicitScrolling: true,
                      itemCount: many ? 1000000 : banners.length,
                      onPageChanged: (index) {
                        final next = index % banners.length;
                        if (next == _index % banners.length) return;
                        setState(() => _index = index);
                      },
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: EdgeInsets.symmetric(horizontal: gap / 2),
                          child: _CoverSlide(
                            page: _page!,
                            index: index,
                            child: _BannerSlide(
                              key: index % banners.length == logical
                                  ? const Key('advertising-frame')
                                  : null,
                              banner: banners[index % banners.length],
                              onTap: bannerAcceptsTap(
                                    banners[index % banners.length],
                                  )
                                  ? () => _open(
                                      banners[index % banners.length],
                                    )
                                  : null,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
              return Align(alignment: Alignment.center, child: slider);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < banners.length; i++)
                Container(
                  key: Key('advertising-dot-$i'),
                  width: i == logical ? 16 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i == logical
                        ? context.palette.textPrimary
                        : context.palette.silver400,
                    borderRadius: AppRadii.pillAll,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BannerFrame extends StatelessWidget {
  const _BannerFrame({required this.child});

  final Widget child;

  static const double tabletMaxWidth = 540;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final framed = AspectRatio(
          aspectRatio: AdvertisingBannerSection.aspectRatio,
          child: child,
        );
        // Original peaking carousel: soft shadow only — no border plate or gap.
        final plate = DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: AppRadii.lgAll,
            boxShadow: [
              BoxShadow(
                color: Color(0x12001A33),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(borderRadius: AppRadii.lgAll, child: framed),
        );
        if (!maxWidth.isFinite || maxWidth < Breakpoints.medium) {
          return KeyedSubtree(
            key: const Key('advertising-frame'),
            child: plate,
          );
        }
        final width = maxWidth.clamp(0, tabletMaxWidth);
        return Align(
          alignment: Alignment.center,
          child: SizedBox(
            key: const Key('advertising-frame'),
            width: width.toDouble(),
            child: plate,
          ),
        );
      },
    );
  }
}

class _CoverSlide extends StatelessWidget {
  const _CoverSlide({
    required this.page,
    required this.index,
    required this.child,
  });

  final PageController page;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: page,
      builder: (context, child) {
        var delta = 0.0;
        if (page.hasClients && page.position.haveDimensions) {
          delta = (page.page ?? page.initialPage.toDouble()) - index;
        }
        final distance = delta.abs().clamp(0.0, 1.0);
        // Keep neighbors nearly full size when stationary so ~25% peeks stay
        // visible in light and dark. Heavy scale/rotate previously hid peeks
        // against the light page background while dark mode still showed them.
        final scale = 1 - distance * 0.04;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0008)
            ..scaleByDouble(scale, scale, 1, 1),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  // Theme-independent shadow so light mode does not wash peeks out.
                  color: const Color(0x29000000),
                  blurRadius: 14,
                  offset: Offset(0, 6 + distance * 2),
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _BannerSlide extends StatelessWidget {
  const _BannerSlide({super.key, required this.banner, required this.onTap});

  final HomeBanner banner;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Letterbox uses the theme media tone so contain never flashes a white gap.
    return Material(
      color: context.palette.silver50,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.expand(
          child: ColoredBox(
            color: context.palette.silver50,
            child: CachedPublicImage(
              key: ValueKey(banner.imageUrl),
              url: banner.imageUrl,
              fit: BoxFit.contain,
              fallback: const _BannerSurface(),
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerSurface extends StatelessWidget {
  const _BannerSurface();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(color: context.palette.silver50);
  }
}
