import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../routing/app_routes.dart';
import '../../ads/application/listings_refresh.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/layout/website_chrome.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../account/data/supabase_account_repository.dart';
import '../../account/domain/account_failure.dart';
import '../../ads/data/listing_quota.dart';
import '../../ads/data/supabase_ads_repository.dart';
import '../../ads/domain/ad.dart';
import '../../ads/presentation/widgets/ad_card.dart';
import '../../ads/presentation/widgets/listing_grid.dart';
import '../../categories/domain/ad_category.dart';
import '../../listings/domain/listing_models.dart';
import '../domain/search_filters.dart';
import '../domain/smart_query.dart';
import 'search_filter_sheet.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialQuery, this.openFilters = false});

  final String? initialQuery;

  /// Opens the real filter sheet once. Used by the website header.
  final bool openFilters;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _submittedQuery = '';
  SmartQuery _smart = const SmartQuery();
  SearchFilters _filters = SearchFilters.empty;
  String? _parsedFrom;
  Future<List<Ad>>? _results;
  List<Ad>? _shown;
  var _offset = 0;
  var _hasMore = false;
  var _loadingMore = false;
  ListingsRefresh? _refresh;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialQuery?.trim() ?? '';
    if (initial.isNotEmpty) _controller.text = initial;
    if (initial.isEmpty && !widget.openFilters) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (initial.isNotEmpty) _submit(initial);
      if (widget.openFilters) _openFilters();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final refresh = AppScope.of(context).listingsRefresh;
    if (!identical(_refresh, refresh)) {
      _refresh?.removeListener(_onListingsChanged);
      _refresh = refresh..addListener(_onListingsChanged);
    }
  }

  @override
  void dispose() {
    _refresh?.removeListener(_onListingsChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onListingsChanged() {
    if (!mounted || (_smart.isEmpty && !_filters.isActive)) return;
    _loadFirst();
  }

  bool get _searching => !_smart.isEmpty || _filters.isActive;

  Future<List<Ad>> _fetch(int offset) async {
    final repository = AppScope.of(context).adsRepository;
    if (repository is! SupabaseAdsRepository) {
      _hasMore = false;
      if (_filters.isActive && _smart.keywords.isEmpty) return const [];
      return repository.search(_smart.keywords);
    }
    final page = await repository.searchPage(
      _smart.keywords,
      offset: offset,
      fresh: offset == 0,
      smart: _smart,
      filters: _filters,
    );
    _hasMore = page.hasMore;
    return page.ads;
  }

  void _loadFirst() {
    setState(() {
      _submittedQuery = _controller.text.trim();
      _offset = 0;
      _hasMore = false;
      _shown = null;
      _results = _searching ? _fetch(0) : null;
    });
  }

  void _submit(String value) {
    final raw = value.trim();
    if (raw != _parsedFrom) {
      _smart = SmartQuery.parse(raw);
      _parsedFrom = raw;
    }
    _loadFirst();
  }

  void _removeChip(String kind) {
    setState(() => _smart = _smart.without(kind));
    _loadFirst();
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || !_searching) return;
    _loadingMore = true;
    final offset = _offset + 20;
    try {
      final next = await _fetch(offset);
      if (!mounted) return;
      setState(() {
        _offset = offset;
        _shown = [...?_shown, ...next];
        _results = Future.value(_shown);
      });
    } finally {
      _loadingMore = false;
    }
  }

  void _clear() {
    _controller.clear();
    _parsedFrom = null;
    _smart = const SmartQuery();
    _loadFirst();
  }

  Future<void> _openFilters() async {
    final catalog = await _catalog();
    if (!mounted) return;
    final next = await showModalBottomSheet<SearchFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SearchFilterSheet(
        initial: _filters,
        categories: catalog.categories,
        cities: catalog.cities,
        loadDistricts: catalog.districts,
      ),
    );
    if (!mounted || next == null) return;
    setState(() => _filters = next);
    _loadFirst();
  }

  Future<_SearchCatalog> _catalog() async {
    final listings = AppScope.of(context).listingsRepository;
    final countryId = AppScope.of(context).browseCountry?.countryId;
    try {
      final categories = await listings.fetchSearchCategories();
      final cities = countryId == null || countryId.isEmpty
          ? const <ListingCity>[]
          : await listings.fetchCities(countryId);
      return _SearchCatalog(categories, cities, listings.fetchDistricts);
    } catch (_) {
      return _SearchCatalog(const [], const [], (_) async => const []);
    }
  }

  Future<void> _save() async {
    final repository = AppScope.of(context).adsRepository;
    final account = AppScope.of(context).accountRepository;
    final auth = AppScope.of(context).authController;
    if (!auth.isSignedIn) {
      context.push(AppRoutes.signIn);
      return;
    }
    if (repository is! SupabaseAdsRepository ||
        account is! SupabaseAccountRepository ||
        !_searching) {
      return;
    }
    try {
      final filters = await repository.savedSearchFilters(_smart);
      final categoryId = _filters.categoryForQuery;
      if (categoryId != null) filters['category_id'] = categoryId;
      final cityId = _filters.cityId;
      if (cityId != null) filters['city_id'] = cityId;
      final districtId = _filters.districtId;
      if (districtId != null) filters['district_id'] = districtId;
      if (_filters.minPrice != null) filters['min_price'] = _filters.minPrice!;
      if (_filters.maxPrice != null) filters['max_price'] = _filters.maxPrice!;
      final name = _smart.keywords.isEmpty
          ? (_smart.categorySlug ?? 'Search')
          : _smart.keywords;
      await account.createSavedSearch(
        name: name,
        query: _smart.keywords,
        filters: filters,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.searchSaved)));
    } on AccountFailure {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.adsLoadFailedMessage)),
      );
    }
  }

  String _chipLabel(AppLocalizations l10n, SmartChip chip) {
    return switch (chip.kind) {
      'category' => AdCategory.fromSlug(chip.label)?.label(l10n) ?? chip.label,
      'year' => '${l10n.smartYear} ${chip.label}',
      'minPrice' => '${l10n.smartMin} ${chip.label}',
      'maxPrice' => '${l10n.smartMax} ${chip.label}',
      _ => chip.label,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final padding = context.contentPadding;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(l10n.searchTitle, textAlign: TextAlign.center),
      ),
      body: Column(
        children: [
          Padding(
            padding: padding.copyWith(top: AppSpacing.xs),
            child: Row(
              children: [
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: _controller,
                    builder: (context, value, _) => AppSearchField(
                      hintText: l10n.searchHint,
                      controller: _controller,
                      onSubmitted: _submit,
                      trailing: value.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l10n.clearSearch,
                              icon: const Icon(Icons.close_rounded),
                              onPressed: _clear,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _FilterButton(
                  active: _filters.isActive,
                  tooltip: l10n.filterSearch,
                  onPressed: _openFilters,
                ),
              ],
            ),
          ),
          if (_searching ||
              _smart.chips.isNotEmpty ||
              _filters.isActive)
            Padding(
            padding: padding.copyWith(top: AppSpacing.xs, bottom: 0),
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              alignment: WrapAlignment.center,
              children: [
                if (_searching)
                  TextButton(onPressed: _save, child: Text(l10n.saveSearch)),
                for (final chip in _smart.chips)
                  InputChip(
                    label: Text(_chipLabel(l10n, chip)),
                    onDeleted: () => _removeChip(chip.kind),
                  ),
                for (final chip in _filterChips())
                  InputChip(
                    label: Text(chip.$1),
                    onDeleted: () {
                      setState(() => _filters = chip.$2);
                      _loadFirst();
                    },
                  ),
                if (_filters.isActive || _smart.chips.isNotEmpty)
                  TextButton(
                    key: const Key('search-reset-filters'),
                    onPressed: _resetFilters,
                    child: Text(l10n.filterReset),
                  ),
              ],
            ),
          ),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = context.l10n;
    final results = _results;

    if (results == null) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.manage_search_rounded,
            title: l10n.searchEmptyTitle,
            message: l10n.searchEmptyMessage,
          ),
        ),
      );
    }

    return FutureBuilder<List<Ad>>(
      future: results,
      builder: (context, snapshot) {
        if (snapshot.hasData && _offset == 0) _shown = snapshot.data;
        final shown = snapshot.data ?? _shown;
        if (shown == null && snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }
        if (snapshot.hasError && shown == null) {
          return Center(
            child: EmptyState(
              icon: Icons.cloud_off_rounded,
              title: l10n.adsLoadFailedTitle,
              message: listingFailureMessage(l10n, snapshot.error),
              actionLabel: l10n.addAdRetry,
              onAction: () => _submit(_submittedQuery),
            ),
          );
        }
        final ads = shown ?? const <Ad>[];
        final complete =
            snapshot.connectionState == ConnectionState.done && !_hasMore;
        if (ads.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: l10n.searchNoResultsTitle,
                message: _submittedQuery.isEmpty && _filters.isActive
                    ? l10n.filterNoResults
                    : l10n.searchNoResultsMessage(_submittedQuery),
              ),
            ),
          );
        }
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            final metrics = notification.metrics;
            if (metrics.maxScrollExtent <= 0) return false;
            if (metrics.pixels > metrics.maxScrollExtent - 480) {
              _loadMore();
            }
            return false;
          },
          child: Column(
            children: [
              if (complete)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    l10n.searchMatchCount(ads.length),
                    key: const Key('search-match-count'),
                  ),
                ),
              Expanded(
                child: _SearchListingGrid(
                  padding: context.contentPadding.copyWith(
                    top: AppSpacing.md,
                    bottom: AppSpacing.xxxl,
                  ),
                  itemCount: ads.length,
                  itemBuilder: (context, index) {
                    return AdCard(
                      ad: ads[index],
                      width: double.infinity,
                      onTap: () =>
                          context.push(AppRoutes.listingPath(ads[index].id)),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _resetFilters() {
    setState(() {
      _filters = SearchFilters.empty;
      _smart = const SmartQuery();
    });
    _loadFirst();
  }

  List<(String, SearchFilters)> _filterChips() {
    final filters = _filters;
    return [
      if (filters.minPrice != null || filters.maxPrice != null)
        (
          '${filters.minPrice ?? '…'} – ${filters.maxPrice ?? '…'}',
          filters.copyWith(clearPrice: true),
        ),
      if (filters.subcategoryLabel != null)
        (filters.subcategoryLabel!, filters.copyWith(clearSubcategory: true)),
      if (filters.categoryLabel != null)
        (filters.categoryLabel!, filters.copyWith(clearCategory: true)),
      if (filters.cityLabel != null)
        (filters.cityLabel!, filters.copyWith(clearCity: true)),
      if (filters.districtLabel != null)
        (filters.districtLabel!, filters.copyWith(clearDistrict: true)),
    ];
  }
}

class _SearchListingGrid extends StatelessWidget {
  const _SearchListingGrid({
    required this.padding,
    required this.itemCount,
    required this.itemBuilder,
  });

  final EdgeInsetsGeometry padding;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    final websiteWide =
        WebsiteChrome.isEnabled(context) &&
        context.screenWidth >= Breakpoints.expanded;
    if (websiteWide) {
      return GridView.builder(
        padding: padding,
        itemCount: itemCount,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 300,
          mainAxisExtent: 300,
          crossAxisSpacing: AppSpacing.sm,
          mainAxisSpacing: AppSpacing.sm,
        ),
        itemBuilder: itemBuilder,
      );
    }
    return AdaptiveListingGrid(
      padding: padding,
      preservePhoneGrid: WebsiteChrome.isEnabled(context),
      itemCount: itemCount,
      itemBuilder: itemBuilder,
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.active,
    required this.tooltip,
    required this.onPressed,
  });

  final bool active;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final icon = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    return Badge(
      isLabelVisible: active,
      smallSize: 8,
      backgroundColor: AppColors.controlActive,
      child: IconButton(
        key: const Key('search-filter-button'),
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: dark ? palette.silver100 : palette.surface,
          foregroundColor: icon,
          side: BorderSide(
            color: active
                ? AppColors.controlActive
                : (dark ? palette.silver300 : const Color(0xFFE6E6E6)),
          ),
          fixedSize: const Size(44, 44),
          shape: const CircleBorder(),
        ),
        icon: Icon(Icons.tune_rounded, color: icon, size: 22),
      ),
    );
  }
}

class _SearchCatalog {
  const _SearchCatalog(this.categories, this.cities, this.districts);

  final List<ListingCategoryChoice> categories;
  final List<ListingCity> cities;
  final Future<List<ListingDistrict>> Function(String cityId) districts;
}
