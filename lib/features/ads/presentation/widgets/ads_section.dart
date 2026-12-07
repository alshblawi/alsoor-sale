import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../routing/app_routes.dart';
import '../../../../shared/layout/active_branch.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../home/application/home_sections.dart';
import '../../application/listings_refresh.dart';
import '../../data/listing_quota.dart';
import '../../domain/ad.dart';
import '../../domain/ad_page.dart';
import '../listing_media_slider.dart';
import 'ad_card.dart';
import 'listing_grid.dart';

/// Titled horizontal carousel of ads with loading and empty states.
class AdsSection extends StatefulWidget {
  const AdsSection({
    super.key,
    required this.title,
    required this.loadPage,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
    this.underline = false,
    this.carouselKey = const Key('home-slider'),
    this.asGrid = false,
  });

  final String title;
  final Future<KeysetPage> Function(DateTime? afterAt, String? afterId) loadPage;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;

  /// Centered splash-blue rule under the heading.
  final bool underline;

  /// Horizontal list. Homepage sections swipe in the current text direction.
  final Key carouselKey;

  /// Kept for callers that still want a vertical grid. Homepage rows swipe.
  final bool asGrid;

  @override
  State<AdsSection> createState() => _AdsSectionState();
}

class _AdsSectionState extends State<AdsSection> with WidgetsBindingObserver {
  List<Ad>? _ads;
  Object? _error;
  var _loading = true;
  var _loadingMore = false;
  var _pauseMore = false;
  var _hasMore = false;
  var _emptyFollows = 0;
  DateTime? _cursorAt;
  String? _cursorId;
  var _request = 0;
  var _moreTicket = 0;
  ListingsRefresh? _refresh;
  GoRouterDelegate? _router;
  var _homeShown = false;
  var _openedOnce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _start() {
    final request = ++_request;
    _moreTicket++;
    _loadingMore = false;
    _pauseMore = false;
    _emptyFollows = 0;
    widget.loadPage(null, null).then(
      (page) {
        if (!mounted || request != _request) return;
        ListingRealtime.resume();
        _apply(page, append: false);
      },
      onError: (Object error, StackTrace _) {
        if (!mounted || request != _request) return;
        ListingRealtime.pauseIfQuota(error);
        final keep = _ads != null;
        setState(() {
          _loading = false;
          _loadingMore = false;
          if (keep) {
            // A failed reload must not replace cards already on screen.
            _pauseMore = true;
          } else {
            _ads = null;
            _error = error;
            _hasMore = false;
          }
        });
      },
    );
  }

  void _onNearEnd(bool fromUser) {
    if (fromUser) _pauseMore = false;
    if (_pauseMore || _loading || _loadingMore || !_hasMore || _error != null) {
      return;
    }
    _loadMore();
  }

  void _loadMore() {
    final afterAt = _cursorAt;
    final afterId = _cursorId;
    if (_loadingMore || !_hasMore || afterAt == null || afterId == null) {
      return;
    }
    _loadingMore = true;
    final request = _request;
    final ticket = ++_moreTicket;
    widget.loadPage(afterAt, afterId).then(
      (page) {
        if (!mounted || request != _request || ticket != _moreTicket) return;
        _apply(page, append: true);
      },
      onError: (Object _, StackTrace _) {
        if (!mounted || request != _request || ticket != _moreTicket) return;
        _loadingMore = false;
        _pauseMore = true;
      },
    );
  }

  void _apply(KeysetPage page, {required bool append}) {
    final loaded = _ads ?? const <Ad>[];
    if (!page.confirmed && page.ads.isEmpty) {
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (loaded.isNotEmpty) {
          _pauseMore = true;
        } else {
          _ads = null;
          _error = StateError('home');
          _hasMore = false;
        }
      });
      return;
    }
    final incoming = [
      for (final ad in page.ads)
        if (!ad.sold && !ad.pinned) ad,
    ];
    final visible = retainHomeAds(loaded, incoming);
    final grew = visible.length > loaded.length;
    _emptyFollows = grew ? 0 : _emptyFollows + 1;
    final sameCursor =
        append && page.cursorAt == _cursorAt && page.cursorId == _cursorId;
    final keepCursor = !append &&
        loaded.isNotEmpty &&
        (incoming.isEmpty || visible.length > incoming.length);
    setState(() {
      _ads = visible;
      if (!keepCursor) {
        _cursorAt = page.cursorAt;
        _cursorId = page.cursorId;
        _hasMore = page.hasMore && !sameCursor;
      }
      _loading = false;
      _loadingMore = false;
      _error = null;
    });
    if (_hasMore &&
        !grew &&
        _emptyFollows < 5 &&
        (visible.isEmpty || append)) {
      _loadMore();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final refresh = AppScope.of(context).listingsRefresh;
    if (!identical(_refresh, refresh)) {
      _refresh?.removeListener(_reload);
      _refresh = refresh..addListener(_reload);
    }
    final router = GoRouter.maybeOf(context)?.routerDelegate;
    if (!identical(_router, router)) {
      _router?.removeListener(_onHomeRoute);
      _router = router?..addListener(_onHomeRoute);
    }
    _onHomeRoute();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router?.removeListener(_onHomeRoute);
    _refresh?.removeListener(_reload);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _homeVisible &&
        !isListingQuotaError(_error)) {
      _reload();
    }
  }

  bool get _homeVisible {
    final branch = ActiveBranch.maybeOf(context);
    if (branch != null && branch != 0) return false;
    final path = _router?.currentConfiguration.uri.path;
    if (path == null) return true;
    return path == AppRoutes.home || path == '/';
  }

  void _onHomeRoute() {
    final visible = _homeVisible;
    final opened = visible && !_homeShown;
    _homeShown = visible;
    if (!opened) return;
    if (!_openedOnce) {
      _openedOnce = true;
      _start();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _homeShown) _reload();
    });
  }

  void _reload() {
    if (!mounted) return;
    if (_ads == null) {
      setState(() {
        _error = null;
        _loading = true;
      });
    }
    _start();
  }

  static const double _cardWidth = 200;

  double _rowHeight(BuildContext context) {
    return _cardWidth / listingCardImageAspect +
        listingCardFooterHeight(context) +
        8;
  }

  Widget _sectionBody(BuildContext context) {
    if (_error != null) {
      return _EmptyCard(
        key: const ValueKey('error'),
        icon: Icons.cloud_off_rounded,
        title: context.l10n.adsLoadFailedTitle,
        message: listingFailureMessage(context.l10n, _error),
        actionLabel: context.l10n.addAdRetry,
        onAction: _reload,
      );
    }
    final ads = _ads;
    if (_loading || ads == null) {
      return _LoadingRow(
        key: const ValueKey('loading'),
        cardWidth: _cardWidth,
        height: _rowHeight(context),
      );
    }
    if (ads.isEmpty) {
      return _EmptyCard(
        key: const ValueKey('empty'),
        icon: widget.emptyIcon,
        title: widget.emptyTitle,
        message: widget.emptyMessage,
      );
    }
    return HomeCompactCards(
      ads: ads,
      slider: !widget.asGrid,
      sliderKey: widget.carouselKey,
      gridKey: widget.carouselKey,
      fixedColumns: widget.asGrid ? 2 : null,
      onNearEnd: _onNearEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: widget.title, underline: widget.underline),
        AnimatedSwitcher(
          duration: AppDurations.medium,
          layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
          child: _sectionBody(context),
        ),
      ],
    );
  }
}

const _homeFrame = Color(0xFFE6E6E6);

/// Compact home cards. Grid shows two per row on a phone.
/// Slider uses that same card size in a horizontal row.
class HomeCompactCards extends StatelessWidget {
  const HomeCompactCards({
    super.key,
    required this.ads,
    required this.slider,
    this.gridKey = const Key('home-two-column'),
    this.sliderKey = const Key('home-slider'),
    this.fixedColumns,
    this.onNearEnd,
  });

  final List<Ad> ads;
  final bool slider;
  final Key gridKey;
  final Key sliderKey;

  /// When set, every width uses this many columns. Homepage grids use two.
  final int? fixedColumns;
  final void Function(bool fromUser)? onNearEnd;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = AppSpacing.sm;
        final columns =
            fixedColumns ??
            (constraints.maxWidth >= Breakpoints.medium ? 3 : 2);
        final frame = Theme.of(context).brightness == Brightness.dark
            ? context.palette.silver200
            : _homeFrame;
        final tileWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        var tileHeight = 0.0;
        for (final ad in ads) {
          final card = compactHomeCardHeight(context, ad, tileWidth);
          if (card > tileHeight) tileHeight = card;
        }
        if (slider) {
          return SizedBox(
            height: tileHeight,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.axis != Axis.horizontal) return false;
                final metrics = notification.metrics;
                final near =
                    metrics.maxScrollExtent <= 1 || metrics.extentAfter < 96;
                if (!near) return false;
                final fromUser =
                    notification is ScrollUpdateNotification ||
                    notification is ScrollEndNotification;
                onNearEnd?.call(fromUser);
                return false;
              },
              child: ListView.separated(
                key: sliderKey,
                primary: false,
                padding: EdgeInsets.zero,
                scrollDirection: Axis.horizontal,
                itemCount: ads.length,
                separatorBuilder: (_, _) => const SizedBox(width: spacing),
                itemBuilder: (context, index) => AdCard(
                  ad: ads[index],
                  width: tileWidth,
                  compact: true,
                  frameColor: frame,
                  onTap: () {
                    warmListingCover(context, ads[index].imageUrls);
                    context.push(AppRoutes.listingPath(ads[index].id));
                  },
                ),
              ),
            ),
          );
        }
        return _HomeGridPager(
          onNearEnd: onNearEnd,
          child: GridView.builder(
            key: gridKey,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: ads.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisExtent: tileHeight,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
            ),
            itemBuilder: (context, index) => AdCard(
              ad: ads[index],
              width: tileWidth,
              compact: true,
              frameColor: frame,
              onTap: () {
                warmListingCover(context, ads[index].imageUrls);
                context.push(AppRoutes.listingPath(ads[index].id));
              },
            ),
          ),
        );
      },
    );
  }
}

/// Asks the parent scroll view for another page when this grid nears the
/// bottom of the screen. A failed page leaves the cards already on screen.
class _HomeGridPager extends StatefulWidget {
  const _HomeGridPager({required this.onNearEnd, required this.child});

  final void Function(bool fromUser)? onNearEnd;
  final Widget child;

  @override
  State<_HomeGridPager> createState() => _HomeGridPagerState();
}

class _HomeGridPagerState extends State<_HomeGridPager> {
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position;
    if (!identical(_position, next)) {
      _position?.removeListener(_check);
      _position = next?..addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void didUpdateWidget(_HomeGridPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (!mounted || widget.onNearEnd == null) return;
    final object = context.findRenderObject();
    if (object is! RenderBox || !object.attached || !object.hasSize) return;
    final bottom = object.localToGlobal(Offset(0, object.size.height)).dy;
    final screen = MediaQuery.sizeOf(context).height;
    if (bottom <= screen + 320) widget.onNearEnd!(true);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: _homeFrame),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10001A33),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: EmptyState(
        icon: icon,
        title: title,
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
        compact: true,
      ),
    );
  }
}

class _LoadingRow extends StatelessWidget {
  const _LoadingRow({super.key, required this.cardWidth, required this.height});

  final double cardWidth;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, _) => Container(
          width: cardWidth,
          decoration: BoxDecoration(
            color: context.palette.silver50,
            borderRadius: AppRadii.lgAll,
          ),
        ),
      ),
    );
  }
}
