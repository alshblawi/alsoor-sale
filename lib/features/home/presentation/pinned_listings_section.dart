import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../shared/widgets/section_header.dart';
import '../../ads/application/listings_refresh.dart';
import '../../ads/domain/ad.dart';
import '../../ads/domain/ad_page.dart';
import '../../ads/presentation/widgets/ads_section.dart';
import '../application/home_sections.dart';

/// Administrator-pinned listings, shown above Recommended for you.
///
/// A failed read keeps cards already on screen. An empty result is shown
/// only after a successful read. Reloads use [ListingsRefresh].
class PinnedListingsSection extends StatefulWidget {
  const PinnedListingsSection({super.key});

  @override
  State<PinnedListingsSection> createState() => _PinnedListingsSectionState();
}

class _PinnedListingsSectionState extends State<PinnedListingsSection> {
  List<Ad> _ads = const [];
  var _loaded = false;
  var _loadingMore = false;
  var _pauseMore = false;
  var _hasMore = false;
  var _failed = false;
  var _emptyFollows = 0;
  DateTime? _cursorAt;
  String? _cursorId;
  var _request = 0;
  var _moreTicket = 0;
  ListingsRefresh? _refresh;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final refresh = AppScope.of(context).listingsRefresh;
    if (!identical(_refresh, refresh)) {
      _refresh?.removeListener(_reload);
      _refresh = refresh..addListener(_reload);
      _reload();
    }
  }

  @override
  void dispose() {
    _refresh?.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    final request = ++_request;
    _moreTicket++;
    _loadingMore = false;
    _pauseMore = false;
    _emptyFollows = 0;
    _read(request, append: false);
  }

  void _onNearEnd(bool fromUser) {
    if (fromUser) _pauseMore = false;
    if (_pauseMore || !_loaded || _loadingMore || !_hasMore) return;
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
    _read(request, append: true, afterAt: afterAt, afterId: afterId, ticket: ticket);
  }

  void _read(
    int request, {
    required bool append,
    DateTime? afterAt,
    String? afterId,
    int? ticket,
  }) {
    final repository = AppScope.of(context).adsRepository;
    loadHomeSection(
      repository,
      categories: const {},
      pinnedOnly: true,
      afterAt: afterAt,
      afterId: afterId,
    ).then(
      (page) {
        if (!mounted || request != _request) return;
        if (ticket != null && ticket != _moreTicket) return;
        _apply(page, append: append);
      },
      onError: (Object _, StackTrace _) {
        if (!mounted || request != _request) return;
        if (ticket != null && ticket != _moreTicket) return;
        if (append || _ads.isNotEmpty) {
          _loadingMore = false;
          _pauseMore = true;
          if (mounted) setState(() {});
          return;
        }
        setState(() {
          _loaded = true;
          _loadingMore = false;
          _failed = true;
          _hasMore = false;
        });
      },
    );
  }

  void _apply(KeysetPage page, {required bool append}) {
    if (!page.confirmed && page.ads.isEmpty) {
      if (append || _ads.isNotEmpty) {
        _loadingMore = false;
        _pauseMore = true;
        if (mounted) setState(() {});
        return;
      }
      setState(() {
        _loaded = true;
        _loadingMore = false;
        _failed = true;
        _hasMore = false;
      });
      return;
    }
    final incoming = [
      for (final ad in page.ads)
        if (!ad.sold && ad.pinned && ad.id.isNotEmpty) ad,
    ];
    final loaded = _ads;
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
      _loaded = true;
      _loadingMore = false;
      _failed = false;
    });
    if (_hasMore && !grew && _emptyFollows < 5 && (visible.isEmpty || append)) {
      _loadMore();
    }
  }

  List<Ad> _publicPins(List<Ad> ads) {
    final seen = <String>{};
    return [
      for (final ad in ads)
        if (!ad.sold && ad.pinned && ad.id.isNotEmpty && seen.add(ad.id)) ad,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ads = _publicPins(_ads);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l10n.sectionPinnedListings,
          underline: true,
        ),
          if (!_loaded)
            const SizedBox(
              height: 96,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_failed && ads.isEmpty)
            Text(
              l10n.adsLoadFailedTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else if (ads.isEmpty)
            Text(
              l10n.categoryEmptyTitle(l10n.sectionPinnedListings),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            HomeCompactCards(
              key: const Key('pinned-listings'),
              ads: ads,
              slider: true,
              sliderKey: const Key('home-carousel-pinned'),
              onNearEnd: _onNearEnd,
            ),
      ],
    );
  }
}
