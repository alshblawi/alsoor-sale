import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/app_scope.dart';
import '../../ads/application/listings_refresh.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/website_chrome.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../ads/data/listing_quota.dart';
import '../../ads/data/supabase_ads_repository.dart';
import '../../ads/domain/ad.dart';
import '../../ads/domain/category_listing_order.dart';
import '../../ads/presentation/listing_media_slider.dart';
import '../../ads/presentation/widgets/ad_card.dart';
import '../../ads/presentation/widgets/listing_grid.dart';
import '../../listings/domain/catalog_fields.dart';
import '../domain/ad_category.dart';
import '../domain/ad_subcategory.dart';
import '../domain/browse_preferences.dart';
import '../domain/category_groups.dart';
import '../domain/category_hub.dart';
import 'category_quick_filters.dart';
import 'category_search_bar.dart';
import 'vehicle_quick_filters.dart';
import '../../listings/domain/vehicle_listing.dart';
import 'widgets/category_glyph.dart';

/// Lists ads for a single category.
class CategoryAdsScreen extends StatefulWidget {
  const CategoryAdsScreen({
    super.key,
    required this.slug,
    this.subcategorySlug,
    this.groupSlug,
    this.condition,
    this.origin,
    this.query = '',
  });

  final String slug;
  final String? subcategorySlug;
  final String? groupSlug;
  final String? condition;
  final String? origin;
  final String query;

  @override
  State<CategoryAdsScreen> createState() => _CategoryAdsScreenState();
}

class _CategoryAdsScreenState extends State<CategoryAdsScreen> {
  var _applyingFilters = false;
  late final AdCategory? _category = AdCategory.fromSlug(widget.slug);
  Future<List<Ad>>? _future;
  List<Ad>? _shown;
  String? _subcategorySlug;
  String? _condition;
  String? _origin;
  JobSearchCriteria _job = JobSearchCriteria.empty;
  BrowseCriteria _browse = BrowseCriteria.empty;
  String _sort = 'newest';
  late String _query = widget.query.trim();
  var _list = true;
  var _hasMore = false;
  var _loadingMore = false;
  ListingsRefresh? _refresh;

  @override
  void initState() {
    super.initState();
    _subcategorySlug = acceptedChildSlug(widget.slug, widget.subcategorySlug);
    if (carSaleCondition(_subcategorySlug) == widget.condition ||
        widget.condition == 'new' ||
        widget.condition == 'used' ||
        widget.condition == 'scrap') {
      _condition = widget.condition;
    }
    if (vehicleOriginFlagCodes.containsKey(widget.origin)) {
      _origin = widget.origin;
    }
  }

  @override
  void didUpdateWidget(CategoryAdsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug == widget.slug &&
        oldWidget.subcategorySlug == widget.subcategorySlug &&
        oldWidget.condition == widget.condition &&
        oldWidget.origin == widget.origin &&
        oldWidget.query == widget.query) {
      return;
    }
    _query = widget.query.trim();
    _subcategorySlug = acceptedChildSlug(widget.slug, widget.subcategorySlug);
    _condition = null;
    if (carSaleCondition(_subcategorySlug) == widget.condition ||
        widget.condition == 'new' ||
        widget.condition == 'used' ||
        widget.condition == 'scrap') {
      _condition = widget.condition;
    }
    _origin = vehicleOriginFlagCodes.containsKey(widget.origin)
        ? widget.origin
        : null;
    _sort = 'newest';
    _shown = null;
    _future = _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final refresh = AppScope.of(context).listingsRefresh;
    if (!identical(_refresh, refresh)) {
      _refresh?.removeListener(_reload);
      _refresh = refresh..addListener(_reload);
    }
    _future ??= _restoreAndLoad();
  }

  @override
  void dispose() {
    _refresh?.removeListener(_reload);
    super.dispose();
  }

  Future<BrowsePreferences?> _store() async {
    try {
      final account = AppScope.of(context).authController.account?.id;
      final preferences = await SharedPreferences.getInstance();
      return BrowsePreferences(preferences, account);
    } catch (error) {
      return null;
    }
  }

  Future<List<Ad>> _restoreAndLoad() async {
    final store = await _store();
    if (!mounted) return const [];
    if (store != null) {
      final slug = _subcategorySlug ?? widget.slug;
      setState(() {
        _list = store.listView;
        _browse = browseCriteriaForSlug(slug, store.filtersFor(slug));
        _job = store.jobFor(slug);
      });
    }
    return _load();
  }

  Future<void> _saveBrowse(BrowseCriteria next) async {
    final store = await _store();
    await store?.saveFilters(_subcategorySlug ?? widget.slug, next);
  }

  Future<void> _saveJob(JobSearchCriteria next) async {
    final store = await _store();
    await store?.saveJob(_subcategorySlug ?? widget.slug, next);
  }

  Future<List<Ad>> _load({Ad? after, bool fresh = false}) async {
    final category = _category;
    if (category == null) return const [];
    final repository = AppScope.of(context).adsRepository;
    if (repository is! SupabaseAdsRepository) {
      _hasMore = false;
      final ads = await repository.fetchByCategory(
        category,
        subcategorySlug: _subcategorySlug,
      );
      return _groupAds(_matchingCondition(ads));
    }
    final page = await repository.categoryPage(
      category,
      subcategorySlug: _subcategorySlug,
      condition: _condition,
      originFlag: _origin,
      after: after,
      offset: after == null ? 0 : (_shown?.length ?? 0),
      job: _job,
      browse: _browse,
      sort: _sort,
      query: _query,
      fresh: fresh || after == null,
    );
    _hasMore = page.hasMore;
    return _groupAds(_matchingCondition(page.ads));
  }

  List<Ad> _groupAds(List<Ad> ads) {
    final group = widget.groupSlug;
    if (group == null || _subcategorySlug != null) return ads;
    final allowed = {
      for (final tile in categoryGroupTiles(group) ?? const <CategoryHubTile>[])
        tile.slug,
    };
    if (allowed.isEmpty) return ads;
    return [
      for (final ad in ads)
        if (allowed.contains(ad.subcategorySlug) ||
            allowed.contains(ad.category.slug))
          ad,
    ];
  }

  Widget _sortControl(String slug) {
    final l10n = context.l10n;
    final keys = browseFilterKeys(slug);
    final cars = slug == 'vehicles-used-cars' || slug == 'vehicles-new-cars';
    final options = <(String, String)>[
      ('newest', l10n.sortNewest),
      ('oldest', l10n.sortOldest),
      ('price_asc', l10n.sortPriceLow),
      ('price_desc', l10n.sortPriceHigh),
      if (cars || keys.contains('year')) ...[
        ('year_desc', l10n.sortYear),
        ('year_asc', l10n.sortYearOldest),
      ],
      if (cars || keys.contains('mileage_km')) ...[
        ('mileage_asc', l10n.sortMileage),
        ('mileage_desc', l10n.sortMileageHigh),
      ],
    ];
    final selected = options.any((option) => option.$1 == _sort)
        ? _sort
        : 'newest';
    return DropdownButtonFormField<String>(
      key: const Key('category-sort'),
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(isDense: true, labelText: l10n.sortBy),
      items: [
        for (final option in options)
          DropdownMenuItem(value: option.$1, child: Text(option.$2)),
      ],
      onChanged: (value) {
        if (value == null || value == _sort) return;
        setState(() {
          _sort = value;
          _shown = null;
          _future = _load();
        });
      },
    );
  }

  void _commitFilters(BrowseCriteria browse, JobSearchCriteria job) {
    if (_applyingFilters) return;
    final slug = _subcategorySlug ?? widget.slug;
    final nextBrowse = browseCriteriaForSlug(slug, browse);
    if (nextBrowse.hasInvalidRange || job.hasInvalidSalary) return;
    setState(() {
      _applyingFilters = true;
      _browse = nextBrowse;
      _job = _jobs ? job : JobSearchCriteria(vacancy: slug == jobVacancySlug);
      _shown = null;
      _future = _load();
    });
    _saveBrowse(_browse);
    if (_jobs) _saveJob(_job);
    _future?.whenComplete(() {
      if (mounted) setState(() => _applyingFilters = false);
    });
  }

  bool get _jobs =>
      _subcategorySlug == jobVacancySlug || _subcategorySlug == jobSeekerSlug;

  List<Ad> _matchingCondition(List<Ad> ads) {
    final condition = _condition;
    if (condition == null) return ads;
    final feed = _subcategorySlug;
    return [
      for (final ad in ads)
        if (ad.condition == condition || ad.subcategorySlug == feed) ad,
    ];
  }

  Future<void> _loadMore(List<Ad> ads) async {
    if (_loadingMore || !_hasMore || ads.isEmpty) return;
    _loadingMore = true;
    try {
      final next = await _load(after: ads.last);
      if (!mounted) return;
      setState(() {
        _shown = [...ads, ...next];
        _future = Future.value(_shown);
      });
    } finally {
      _loadingMore = false;
    }
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final category = _category;

    if (category == null) {
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: AppBackButton(),
        ),
        body: Center(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: l10n.notFoundTitle,
            message: l10n.categoryNotFound,
            actionLabel: l10n.categoriesTitle,
            onAction: () => context.go(AppRoutes.categories),
          ),
        ),
      );
    }

    final label = _feedTitle(l10n, category);
    final filterSlug = _subcategorySlug ?? category.slug;
    final vehicleFilters = showsVehicleQuickFilters(filterSlug);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(label, textAlign: TextAlign.center),
        actions: [
          IconButton(
            key: const Key('listing-view-toggle'),
            tooltip: _list ? l10n.browseGridView : l10n.browseListView,
            onPressed: () async {
              final next = !_list;
              setState(() => _list = next);
              final store = await _store();
              await store?.setListView(next);
            },
            icon: Icon(
              _list ? Icons.grid_view_rounded : Icons.view_list_rounded,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: CategorySearchBar(
              query: _query,
              onSubmit: (text) {
                setState(() {
                  _query = text;
                  _shown = null;
                  _future = _load();
                });
              },
            ),
          ),
          if (_origin != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: Text(
                _originName(l10n),
                key: Key('active-origin-$_origin'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          if (vehicleFilters)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: VehicleQuickFilters(
                slug: filterSlug,
                value: _browse,
                onChanged: (next) => _commitFilters(next, _job),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: CategoryQuickFilters(
                slug: filterSlug,
                value: _browse,
                job: _job,
                onChanged: (next) => _commitFilters(next, _job),
                onJobChanged: (next) => _commitFilters(_browse, next),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: _sortControl(filterSlug),
          ),
          Expanded(
            child: FutureBuilder<List<Ad>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasData) _shown = snapshot.data;
                final shown = snapshot.data ?? _shown;
                if (shown == null &&
                    snapshot.connectionState != ConnectionState.done) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: _CategorySkeleton(asList: _list),
                  );
                }
                if (snapshot.hasError && shown == null) {
                  return SingleChildScrollView(
                    child: EmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: l10n.adsLoadFailedTitle,
                      message: listingFailureMessage(l10n, snapshot.error),
                      actionLabel: l10n.addAdRetry,
                      onAction: _reload,
                    ),
                  );
                }
                final ads = orderCategoryListings([...?shown], _sort);
                if (ads.isEmpty) {
                  final originFiltered = _origin != null;
                  final attributeFiltered = _browse.isActive || _job.isActive;
                  return SingleChildScrollView(
                    child: EmptyState(
                      key: originFiltered
                          ? const Key('vehicle-origin-empty')
                          : attributeFiltered
                          ? const Key('category-filter-empty')
                          : null,
                      mark: CategoryPhoto(slug: category.slug, size: 56),
                      title: originFiltered
                          ? l10n.vehicleOriginEmptyTitle
                          : attributeFiltered
                          ? l10n.browseNoMatches
                          : l10n.categoryEmptyTitle(label),
                      message: originFiltered
                          ? l10n.vehicleOriginEmptyMessage
                          : attributeFiltered
                          ? l10n.browseNoMatchesMessage
                          : l10n.categoryEmptyMessage,
                      actionLabel: attributeFiltered
                          ? l10n.browseResetFilters
                          : l10n.postAd,
                      onAction: () async {
                        if (attributeFiltered) {
                          final slug = _subcategorySlug ?? widget.slug;
                          setState(() {
                            _browse = BrowseCriteria.empty;
                            _job = JobSearchCriteria(
                              vacancy: slug == jobVacancySlug,
                            );
                            _shown = null;
                            _future = _load();
                          });
                          final store = await _store();
                          await store?.clear(slug);
                          return;
                        }
                        final signedIn = AppScope.of(
                          context,
                        ).authController.isSignedIn;
                        if (!signedIn) {
                          context.push(AppRoutes.signIn);
                          return;
                        }
                        context.go(AppRoutes.addAd);
                      },
                    ),
                  );
                }
                return NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    final metrics = notification.metrics;
                    if (metrics.maxScrollExtent <= 0) return false;
                    if (metrics.pixels > metrics.maxScrollExtent - 480) {
                      _loadMore(ads);
                    }
                    return false;
                  },
                  child: AdaptiveListingGrid(
                    key: Key(_list ? 'listing-list' : 'listing-grid'),
                    asList: _list,
                    padding:
                        (_list
                                ? _categoryListPadding(context)
                                : context.contentPadding)
                            .copyWith(
                              top: _list ? AppSpacing.xs : AppSpacing.md,
                              bottom: AppSpacing.xxxl,
                            ),
                    preservePhoneGrid: WebsiteChrome.isEnabled(context),
                    itemCount: ads.length,
                    itemBuilder: (context, index) => AdCard(
                      ad: ads[index],
                      width: double.infinity,
                      horizontal: _list,
                      onTap: () {
                        warmListingCover(context, ads[index].imageUrls);
                        context.push(AppRoutes.listingPath(ads[index].id));
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _originName(AppLocalizations l10n) => switch (_origin) {
    'us' => l10n.vehicleOriginUsa,
    'cn' => l10n.vehicleOriginChina,
    'jp' => l10n.vehicleOriginJapan,
    'de' => l10n.vehicleOriginGermany,
    'europe' => l10n.vehicleOriginEurope,
    'kr' => l10n.vehicleOriginSouthKorea,
    _ => l10n.vehicleOriginHeading,
  };

  String _feedTitle(AppLocalizations l10n, AdCategory category) {
    final language = Localizations.localeOf(context).languageCode;
    final group = widget.groupSlug;
    if (group != null && _subcategorySlug == null) {
      return categoryGroupHeading(group)?.labelFor(language) ?? group;
    }
    for (final tile in [
      ...categoryHubTiles(category),
      ...computerComponentTiles,
    ]) {
      if (tile.slug == _subcategorySlug) return tile.labelFor(language);
    }
    for (final item in AdSubcategory.values) {
      if (item.slug == _subcategorySlug && item.parent == category) {
        return item.labelFor(language);
      }
    }
    return category.label(l10n);
  }
}

EdgeInsets _categoryListPadding(BuildContext context) {
  if (!context.isCompact) return context.contentPadding;
  final safe = MediaQuery.paddingOf(context);
  return EdgeInsets.only(
    left: safe.left + AppSpacing.xs,
    right: safe.right + AppSpacing.xs,
  );
}

class _CategorySkeleton extends StatelessWidget {
  const _CategorySkeleton({required this.asList});

  final bool asList;

  @override
  Widget build(BuildContext context) {
    return AdaptiveListingGrid(
      asList: asList,
      padding: asList
          ? _categoryListPadding(context)
          : const EdgeInsets.all(AppSpacing.md),
      preservePhoneGrid: WebsiteChrome.isEnabled(context),
      itemCount: 4,
      itemBuilder: (context, index) => SizedBox(
        height: asList ? 134 : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: AppRadii.lgAll,
          ),
        ),
      ),
    );
  }
}
