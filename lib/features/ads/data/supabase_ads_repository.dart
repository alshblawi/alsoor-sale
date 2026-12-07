import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/query_cache.dart';
import '../../../core/utils/client_key.dart';
import '../../categories/domain/ad_category.dart';
import '../../categories/domain/ad_subcategory.dart';
import '../../categories/domain/category_hub.dart';
import 'category_scope.dart';
import '../../listings/domain/catalog_fields.dart';
import '../../listings/domain/vehicle_brand_origin.dart';
import '../../listings/domain/vehicle_listing.dart';
import '../../search/domain/search_filters.dart';
import '../../search/domain/smart_query.dart';
import '../domain/ad.dart';
import '../domain/ad_page.dart';
import '../domain/price_history.dart';
import '../domain/related_listings.dart';
import 'ads_repository.dart';
import 'listing_insights.dart';
import 'public_listing.dart';

/// Reads active, unexpired listings through the public grants and RLS.
///
/// Grids ask for the first photo only. Detail reads the full gallery.
/// Pages are 20 rows, ordered so the live indexes can walk them.
class SupabaseAdsRepository
    implements
        AdsRepository,
        ListingInsights,
        RecommendationPresence,
        PinnedListings,
        HomeSectionPages {
  SupabaseAdsRepository(this._client);

  final SupabaseClient _client;
  final QueryCache<AdPage> _pages = QueryCache<AdPage>();
  final QueryCache<Ad?> _details = QueryCache<Ad?>();
  final Map<String, List<String>> _familyIds = {};
  final Map<String, List<String>> _slugIds = {};
  List<CategoryNode>? _catalog;
  String? _countryId;
  var _pinLifetime = true;
  var _pricing = true;
  var _origin = true;

  String _withPins(String columns) {
    final priced = _withPricing(columns);
    if (!_pinLifetime) return priced;
    return priced.replaceFirst('id, ', 'id, pinned_at, delete_after, ');
  }

  String _withPricing(String columns) {
    if (!_pricing || columns.contains('pricing_mode')) return columns;
    return columns.replaceFirst(
      'price_kwd,',
      'price_kwd, pricing_mode, offer_kwd,',
    );
  }

  bool _missingPricing(PostgrestException error) {
    final text = '${error.code} ${error.message}'.toLowerCase();
    return text.contains('pricing_mode') || text.contains('offer_kwd');
  }

  String _withOrigin(String columns) {
    if (!_origin || columns.contains('listing_origin')) return columns;
    return columns.replaceFirst('id, ', 'id, listing_origin, in_app_chat, ');
  }

  bool _missingOrigin(PostgrestException error) {
    final text = '${error.code} ${error.message}'.toLowerCase();
    return text.contains('listing_origin') || text.contains('in_app_chat');
  }

  bool _retryWithoutMissingColumns(PostgrestException error) {
    var retry = false;
    if (_pinLifetime && _missingPin(error)) {
      _pinLifetime = false;
      retry = true;
    }
    if (_pricing && _missingPricing(error)) {
      _pricing = false;
      retry = true;
    }
    if (_origin && _missingOrigin(error)) {
      _origin = false;
      retry = true;
    }
    return retry;
  }

  bool _missingPin(PostgrestException error) {
    final text = '${error.code} ${error.message}'.toLowerCase();
    return text.contains('pinned_at') || text.contains('delete_after');
  }

  /// Limits Home, Search, Categories, and Recommendations to one country.
  void applyCountry(String? countryId) {
    final next = countryId == null || countryId.isEmpty ? null : countryId;
    if (_countryId == next) return;
    _countryId = next;
    invalidatePublicListings();
  }

  static const String _cardBase = '''
id, title, price_kwd, created_at, ranked_at, status, expires_at, sold_at, attributes,
cities(name_en, name_ar),
categories(slug),
listing_media(media_type, storage_path, position, mime_type),
profiles!listings_owner_id_fkey(is_verified),
companies(is_verified)
''';

  String get _cardColumns => _withOrigin(_withPins(_cardBase));

  static const String _detailColumns = '''
id, title, description, price_kwd, latitude, longitude, condition, created_at, ranked_at, status, expires_at, sold_at,
attributes, owner_id, company_id, contact_phone, contact_phone_published,
cities(name_en, name_ar),
categories(slug, category_attributes(key, label_en, label_ar, data_type, options, unit, sort_order, is_active)),
listing_media(media_type, storage_path, position, mime_type),
profiles!listings_owner_id_fkey(display_name, bio, avatar_path, is_verified),
companies(name_en, name_ar, is_verified)
''';

  static const String _relatedColumns = '''
id, category_id, country_id, title, price_kwd, created_at, ranked_at, status, expires_at, sold_at,
cities(name_en, name_ar),
categories(slug),
listing_media(media_type, storage_path, position, mime_type),
profiles!listings_owner_id_fkey(is_verified),
companies(is_verified)
''';

  String _detailSelect({required bool listingNumber}) {
    final number = listingNumber ? 'listing_number, ' : '';
    return _withOrigin(
      _withPins('''
id, $number title, description, price_kwd, latitude, longitude, condition, created_at, ranked_at, status, expires_at, sold_at,
attributes, owner_id, company_id, contact_phone, contact_phone_published,
cities(name_en, name_ar),
categories(slug, category_attributes(key, label_en, label_ar, data_type, options, unit, sort_order, is_active)),
listing_media(media_type, storage_path, position, mime_type),
listing_stats(view_count),
profiles!listings_owner_id_fkey(display_name, bio, avatar_path, is_verified),
companies(name_en, name_ar, is_verified)
'''),
    );
  }

  static const String _mapColumns = '''
id, title, price_kwd, latitude, longitude, created_at, ranked_at, status, expires_at, sold_at,
cities(name_en, name_ar),
categories(slug),
listing_media(media_type, storage_path, position, mime_type),
profiles!listings_owner_id_fkey(is_verified),
companies(is_verified)
''';

  /// Drops freshness so the next read hits the network. The last page stays
  /// available through [peekRecommended] until it is replaced.
  void invalidatePublicListings() {
    _pages.markStale();
    _details.markStale();
  }

  List<Ad>? peekRecommended() => _pages.peek('feed:$listingPageSize:')?.ads;

  @override
  Future<List<Ad>> fetchNewest({int limit = listingPageSize}) {
    return _feed(limit: limit, fresh: false).then((page) => page.ads);
  }

  @override
  Future<List<Ad>> fetchRecommended({int limit = listingPageSize}) {
    return _feed(
      limit: limit,
      fresh: false,
      excludePinned: true,
    ).then((page) => page.ads);
  }

  @override
  Future<List<Ad>> fetchPinned({int limit = 12}) async {
    if (!_pinLifetime) return const [];
    final size = limit.clamp(1, 20);
    try {
      await _client.rpc('expire_listing_pins');
    } catch (_) {
      // A missing expiry function must not hide pins already on screen.
    }
    try {
      return await _pinnedQuery(size);
    } on PostgrestException catch (error) {
      if (!_retryWithoutMissingColumns(error)) rethrow;
      return const [];
    }
  }

  Future<List<Ad>> _pinnedQuery(int size) async {
    var query = _client
        .from('listings')
        .select(_cardColumns)
        .or(publicListingFilter())
        .eq('status', 'active')
        .not('pinned_at', 'is', null);
    final countryId = _countryId;
    if (countryId != null) {
      query = query.or('country_id.eq.$countryId,country_id.is.null');
    }
    final rows = await query
        .order('pinned_at', ascending: false)
        .order('id', ascending: false)
        .limit(size);
    return [
      for (final ad in _ads(rows))
        if (!ad.sold && ad.pinned) ad,
    ];
  }

  /// One homepage carousel page. There is no offset cap.
  ///
  /// Pinned rows are ordered by pin time. Every other row is unpinned,
  /// active, and inside [rootSlugs] including nested categories.
  @override
  Future<KeysetPage> homeSectionPage({
    Set<String> rootSlugs = const {},
    bool pinnedOnly = false,
    DateTime? afterAt,
    String? afterId,
  }) async {
    try {
      return await _homeSectionQuery(
        rootSlugs: rootSlugs,
        pinnedOnly: pinnedOnly,
        afterAt: afterAt,
        afterId: afterId,
      );
    } on PostgrestException catch (error) {
      if (!_retryWithoutMissingColumns(error)) rethrow;
      return _homeSectionQuery(
        rootSlugs: rootSlugs,
        pinnedOnly: pinnedOnly,
        afterAt: afterAt,
        afterId: afterId,
      );
    }
  }

  Future<KeysetPage> _homeSectionQuery({
    required Set<String> rootSlugs,
    required bool pinnedOnly,
    DateTime? afterAt,
    String? afterId,
  }) async {
    if (pinnedOnly && !_pinLifetime) {
      return const KeysetPage([], hasMore: false);
    }
    final column = pinnedOnly ? 'pinned_at' : 'created_at';
    var query = _client
        .from('listings')
        .select(_cardColumns)
        .or(publicListingFilter())
        .eq('status', 'active');
    if (pinnedOnly) {
      query = query.not('pinned_at', 'is', null);
    } else {
      if (rootSlugs.isNotEmpty) {
        final ids = <String>{};
        for (final slug in rootSlugs) {
          ids.addAll(await _family(slug));
        }
        if (ids.isEmpty) {
          throw StateError('home family unresolved: ${rootSlugs.join(',')}');
        }
        query = query.inFilter('category_id', ids.toList());
      }
      if (_pinLifetime) query = query.isFilter('pinned_at', null);
    }
    final countryId = _countryId;
    if (countryId != null) {
      query = query.or('country_id.eq.$countryId,country_id.is.null');
    }
    if (_origin) query = query.neq('listing_origin', 'simulated');
    if (afterAt != null && afterId != null && afterId.isNotEmpty) {
      query = query.or(_before(afterAt, afterId, column));
    }
    final rows = await query
        .order(column, ascending: false)
        .order('id', ascending: false)
        .limit(listingPageSize);
    return _keysetPage(rows, column, pinnedOnly: pinnedOnly);
  }

  KeysetPage _keysetPage(
    List<dynamic> rows,
    String column, {
    required bool pinnedOnly,
  }) {
    DateTime? cursorAt;
    String? cursorId;
    if (rows.isNotEmpty && rows.last is Map) {
      final last = rows.last as Map;
      final rawId = last['id'];
      final rawAt = last[column];
      if (rawId is String && rawId.isNotEmpty) cursorId = rawId;
      if (rawAt is DateTime) cursorAt = rawAt.toUtc();
      if (rawAt is String) cursorAt = DateTime.tryParse(rawAt)?.toUtc();
    }
    final parsed = _ads(rows);
    final seen = <String>{};
    final ads = [
      for (final ad in parsed)
        if (!ad.sold &&
            ad.id.isNotEmpty &&
            (pinnedOnly ? ad.pinned : !ad.pinned) &&
            seen.add(ad.id))
          ad,
    ];
    final hasMore =
        rows.length >= listingPageSize && cursorAt != null && cursorId != null;
    return KeysetPage(
      ads,
      hasMore: hasMore,
      cursorAt: hasMore ? cursorAt : null,
      cursorId: hasMore ? cursorId : null,
      confirmed: rows.isEmpty || parsed.isNotEmpty,
    );
  }

  @override
  Future<Set<String>> liveRecommendationIds(Iterable<String> ids) async {
    final wanted = <String>[
      for (final id in ids)
        if (id.isNotEmpty) id,
    ];
    if (wanted.isEmpty) return {};
    try {
      return await _liveRecommendationIds(wanted);
    } on PostgrestException catch (error) {
      if (!_retryWithoutMissingColumns(error)) rethrow;
      return _liveRecommendationIds(wanted);
    }
  }

  Future<Set<String>> _liveRecommendationIds(List<String> wanted) async {
    var query = _client
        .from('listings')
        .select('id')
        .inFilter('id', wanted)
        .or(publicListingFilter())
        .neq('status', 'sold');
    if (_origin) query = query.neq('listing_origin', 'simulated');
    if (_pinLifetime) query = query.isFilter('pinned_at', null);
    final rows = await query;
    return {
      for (final row in rows)
        if (row['id'] is String) row['id'] as String,
    };
  }

  /// Next recommended page. [after] is the last ad already shown.
  Future<AdPage> recommendedPage({Ad? after, bool fresh = false}) {
    return _feed(
      limit: listingPageSize,
      after: after,
      fresh: fresh,
      excludePinned: true,
      categorySlug: AdCategory.electronics.slug,
    );
  }

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) {
    return categoryPage(
      category,
      subcategorySlug: subcategorySlug,
    ).then((page) => page.ads);
  }

  Future<AdPage> categoryPage(
    AdCategory category, {
    String? subcategorySlug,
    String? condition,
    List<String> originCodes = const [],
    String? originFlag,
    Ad? after,
    int offset = 0,
    JobSearchCriteria job = JobSearchCriteria.empty,
    BrowseCriteria browse = BrowseCriteria.empty,
    String sort = 'newest',
    String query = '',
    bool fresh = false,
  }) {
    final slug = subcategorySlug ?? category.slug;
    final flag = originFlag ?? _flagForCodes(originCodes);
    final text = query.trim();
    final key =
        'category:$slug:${condition ?? ''}:${flag ?? ''}:${job.encode()}:${browse.encode()}:$sort:$text:${after?.id ?? ''}:$offset:${_countryId ?? ''}';
    return _pages.fetch(key, () async {
      try {
        return await _categoryQuery(
          category: category,
          subcategorySlug: subcategorySlug,
          condition: condition,
          originFlag: flag,
          after: after,
          offset: offset,
          job: job,
          browse: browse,
          sort: sort,
          searchText: text,
        );
      } on PostgrestException catch (error) {
        if (!_retryWithoutMissingColumns(error)) rethrow;
        return _categoryQuery(
          category: category,
          subcategorySlug: subcategorySlug,
          condition: condition,
          originFlag: flag,
          after: after,
          offset: offset,
          job: job,
          browse: browse,
          sort: sort,
          searchText: text,
        );
      }
    }, fresh: fresh);
  }

  /// Used and new car feeds also include legacy generic-car listings whose
  /// stored condition is known. Unknown conditions stay on the generic category.
  String? _legacyCarCondition(String? slug) => switch (slug) {
    'vehicles-used-cars' => 'used',
    'vehicles-new-cars' => 'new',
    _ => null,
  };

  Future<AdPage> _categoryQuery({
    required AdCategory category,
    required String? subcategorySlug,
    required String? condition,
    required String? originFlag,
    required Ad? after,
    required int offset,
    required JobSearchCriteria job,
    required BrowseCriteria browse,
    required String sort,
    required String searchText,
  }) async {
    final flag = originFlag;
    if (browse.hasInvalidRange || job.hasInvalidSalary) {
      return const AdPage([], hasMore: false);
    }
    final legacyCondition = _legacyCarCondition(subcategorySlug);
    // Year, mileage, and job filters stay on search_listings. Price, attribute,
    // and newest feeds use every descendant id, so a listing filed under a
    // nested electronics category is not dropped.
    final advancedSort =
        sort == 'oldest' ||
        sort == 'year_asc' ||
        sort == 'year_desc' ||
        sort == 'mileage_asc' ||
        sort == 'mileage_desc';
    if (legacyCondition == null && (job.isActive || advancedSort)) {
      final categoryId = await _categoryId(subcategorySlug ?? category.slug);
      if (categoryId == null) return const AdPage([], hasMore: false);
      final attributes = {...job.containment(), ...browse.containment()};
      final ranges = {...job.ranges(), ...browse.ranges()};
      final arguments = searchListingsArguments(
        query: searchText,
        offset: offset,
        countryId: _countryId,
        categoryId: categoryId,
        minPrice: browse.minPrice,
        maxPrice: browse.maxPrice,
        condition: browse.condition ?? condition,
        attributes: attributes.isEmpty ? null : attributes,
        attributeRanges: ranges.isEmpty ? null : ranges,
        sort: sort,
      );
      try {
        final raw = await _client.rpc('search_listings', params: arguments);
        if (raw is! List || raw.isEmpty) return const AdPage([], hasMore: false);
        final ids = <String>[
          for (final item in raw)
            if (item is Map && item['id'] is String) item['id'] as String,
        ];
        if (ids.isEmpty) return const AdPage([], hasMore: false);
        final rows = await _client
            .from('listings')
            .select(_cardColumns)
            .inFilter('id', ids);
        final byId = {for (final ad in _ads(rows)) ad.id: ad};
        final ads = [
          for (final id in ids)
            if (byId[id] != null) byId[id]!,
        ];
        return AdPage(
          ads,
          hasMore: raw.length >= listingPageSize && offset < 200,
        );
      } on PostgrestException catch (error, stack) {
        // DB-level sorting is required for these options. Do not fall back to
        // PostgREST attribute text ordering (wrong for year/mileage/oldest).
        final text = '${error.code} ${error.message}'.toLowerCase();
        if (text.contains('invalid_sort') || text.contains('22023')) {
          debugPrint(
            'search_listings rejected sort=$sort; '
            'refusing PostgREST fallback.\n$error\n$stack',
          );
        }
        rethrow;
      }
    }
    if (legacyCondition != null && searchText.trim().isEmpty) {
      try {
        return await _carFeed(
          subcategorySlug: subcategorySlug!,
          legacyCondition: legacyCondition,
          browse: browse,
          sort: sort,
          offset: offset,
        );
      } on PostgrestException catch (error) {
        if (!_missingCarFeed(error)) rethrow;
        if (sort == 'mileage_asc' || sort == 'mileage_desc') rethrow;
      }
    }
    final originActive = flag != null;
    late final List<String> ids;
    if (originActive) {
      if (subcategorySlug != null && !isCarSaleSlug(subcategorySlug)) {
        return const AdPage([], hasMore: false);
      }
      final cars = await _idsForSlugs(carSaleSlugs);
      if (subcategorySlug == null) {
        ids = cars;
      } else {
        final selected = await _categoryId(subcategorySlug);
        ids = selected == null || !cars.contains(selected)
            ? const []
            : [selected];
      }
    } else if (subcategorySlug != null) {
      ids = await _expandIds(
        await _idsForSlugs(categoryScopeSlugs(subcategorySlug)),
      );
    } else {
      ids = await _family(category.slug);
    }
    if (ids.isEmpty) return const AdPage([], hasMore: false);
    var query = _client
        .from('listings')
        .select(_cardColumns)
        .or(publicListingFilter());
    if (legacyCondition == null) {
      query = query.inFilter('category_id', ids);
    } else {
      final legacy = await _categoryId('vehicles-cars');
      final primary = ids.first;
      query = query.or(
        legacy == null
            ? 'category_id.eq.$primary'
            : 'category_id.eq.$primary,and(category_id.eq.$legacy,condition.eq.$legacyCondition)',
      );
    }
    final countryId = _countryId;
    if (countryId != null) {
      query = query.or('country_id.eq.$countryId,country_id.is.null');
    }
    if (legacyCondition == null && condition != null && condition.isNotEmpty) {
      query = query.eq('condition', condition);
    }
    if (browse.condition != null && browse.condition!.isNotEmpty) {
      query = query.eq('condition', browse.condition!);
    }
    if (browse.minPrice != null) {
      query = query.gte('price_kwd', browse.minPrice!);
    }
    if (browse.maxPrice != null) {
      query = query.lte('price_kwd', browse.maxPrice!);
    }
    final attributes = browse.containment();
    if (attributes.isNotEmpty) {
      query = query.contains('attributes', attributes);
    }
    for (final entry in browse.minimums.entries) {
      query = query.filter('attributes->${entry.key}', 'gte', entry.value);
    }
    if (flag != null) {
      final filter = vehicleOriginListingFilter(flag);
      if (filter.isEmpty) return const AdPage([], hasMore: false);
      query = query.or(filter);
    }
    final words = searchText.trim().replaceAll(RegExp(r'[%_,\\"]'), '');
    if (words.isNotEmpty) {
      query = query.or('title.ilike."%$words%",description.ilike."%$words%"');
    }
    if (legacyCondition != null) {
      return _carFeedPage(query, sort: sort, offset: offset);
    }
    final cursor = after;
    final pinFirst = cursor == null && _pinLifetime;
    if (cursor != null) {
      if (_pinLifetime) query = query.isFilter('pinned_at', null);
      query = query.or(_before(cursor.createdAt, cursor.id, 'created_at'));
    }
    final ordered = pinFirst
        ? query.order('pinned_at', ascending: false, nullsFirst: false)
        : query;
    final rows = await _orderCategory(
      ordered,
      sort,
    ).order('id', ascending: false).limit(listingPageSize);
    return _page(rows);
  }

  dynamic _orderCategory(dynamic query, String sort) {
    return switch (sort) {
      'oldest' => query.order('created_at', ascending: true, nullsFirst: false),
      'price_asc' => query.order(
        'price_kwd',
        ascending: true,
        nullsFirst: false,
      ),
      'price_desc' => query.order(
        'price_kwd',
        ascending: false,
        nullsFirst: false,
      ),
      // Text JSON order is a degraded fallback until the numeric RPC migration
      // is applied. Missing values still trail via nullsFirst: false.
      'year_asc' => query.order(
        'attributes->>year',
        ascending: true,
        nullsFirst: false,
      ),
      'year_desc' => query.order(
        'attributes->>year',
        ascending: false,
        nullsFirst: false,
      ),
      'mileage_asc' => query.order(
        'attributes->>mileage_km',
        ascending: true,
        nullsFirst: false,
      ),
      'mileage_desc' => query.order(
        'attributes->>mileage_km',
        ascending: false,
        nullsFirst: false,
      ),
      _ => query.order('created_at', ascending: false, nullsFirst: false),
    };
  }

  bool _missingCarFeed(PostgrestException error) {
    final text = '${error.code} ${error.message}'.toLowerCase();
    return text.contains('search_car_feed') || text.contains('pgrst202');
  }

  Future<AdPage> _carFeed({
    required String subcategorySlug,
    required String legacyCondition,
    required BrowseCriteria browse,
    required String sort,
    required int offset,
  }) async {
    final primary = await _categoryId(subcategorySlug);
    final legacy = await _categoryId('vehicles-cars');
    if (primary == null) return const AdPage([], hasMore: false);
    final raw = await _client.rpc(
      'search_car_feed',
      params: {
        'p_category_id': primary,
        'p_legacy_category_id': legacy,
        'p_legacy_condition': legacyCondition,
        'p_country_id': _countryId,
        'p_min_price': browse.minPrice,
        'p_max_price': browse.maxPrice,
        'p_attributes': browse.containment().isEmpty
            ? null
            : browse.containment(),
        'p_attribute_ranges': browse.minimums.isEmpty ? null : browse.ranges(),
        'p_sort': sort,
        'p_offset': offset < 0 ? 0 : offset,
        'p_limit': listingPageSize,
      },
    );
    if (raw is! List || raw.isEmpty) return const AdPage([], hasMore: false);
    final ids = <String>[
      for (final item in raw)
        if (item is Map && item['id'] is String) item['id'] as String,
    ];
    if (ids.isEmpty) return const AdPage([], hasMore: false);
    final rows = await _client
        .from('listings')
        .select(_cardColumns)
        .inFilter('id', ids);
    final byId = {for (final ad in _ads(rows)) ad.id: ad};
    final ads = [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
    return AdPage(ads, hasMore: raw.length >= listingPageSize && offset < 200);
  }

  Future<AdPage> _carFeedPage(
    dynamic query, {
    required String sort,
    required int offset,
  }) async {
    var ordered = _pinLifetime
        ? query.order('pinned_at', ascending: false, nullsFirst: false)
        : query;
    ordered = switch (sort) {
      'oldest' => ordered.order(
        'created_at',
        ascending: true,
        nullsFirst: false,
      ),
      'price_asc' => ordered.order(
        'price_kwd',
        ascending: true,
        nullsFirst: false,
      ),
      'price_desc' => ordered.order(
        'price_kwd',
        ascending: false,
        nullsFirst: false,
      ),
      'year_asc' => ordered.order(
        'attributes->>year',
        ascending: true,
        nullsFirst: false,
      ),
      'year_desc' => ordered.order(
        'attributes->>year',
        ascending: false,
        nullsFirst: false,
      ),
      'mileage_asc' => ordered.order(
        'attributes->>mileage_km',
        ascending: true,
        nullsFirst: false,
      ),
      'mileage_desc' => ordered.order(
        'attributes->>mileage_km',
        ascending: false,
        nullsFirst: false,
      ),
      _ => ordered.order('created_at', ascending: false, nullsFirst: false),
    };
    final start = offset < 0 ? 0 : offset;
    final rows = await ordered
        .order('id', ascending: sort.endsWith('_asc') || sort == 'oldest')
        .range(start, start + listingPageSize - 1);
    return AdPage(
      _ads(rows),
      hasMore: rows.length >= listingPageSize && start < 200,
    );
  }

  @override
  Future<List<Ad>> search(String query) {
    return searchPage(query).then((page) => page.ads);
  }

  /// Relevance search, 20 rows at a time. The RPC caps the offset at 200.
  ///
  /// [smart] adds the existing server filters. Empty [query] still searches
  /// when a filter was recognized.
  Future<AdPage> searchPage(
    String query, {
    int offset = 0,
    bool fresh = false,
    SmartQuery? smart,
    SearchFilters filters = SearchFilters.empty,
  }) async {
    final text = query.trim();
    final parsed = smart ?? const SmartQuery();
    final start = offset < 0 ? 0 : offset;
    final minPrice = filters.minPrice ?? parsed.minPrice;
    final maxPrice = filters.maxPrice ?? parsed.maxPrice;
    if (text.isEmpty && !parsed.hasFilters && !filters.isActive) {
      return const AdPage([], hasMore: false);
    }
    final countryId = await _countryUuid(parsed.countryCode) ?? _countryId;
    final categoryId =
        filters.categoryForQuery ??
        (parsed.categorySlug == null
            ? null
            : await _categoryId(parsed.categorySlug!));
    final attributes = <String, Object>{
      if (parsed.make != null) 'make': parsed.make!,
      if (parsed.model != null) 'model': parsed.model!,
      if (parsed.brand != null) 'brand': parsed.brand!,
      ...filters.vehicle.containment(),
      ...filters.job.containment(),
    };
    final ranges = <String, Object>{
      if (parsed.year != null) 'year': {'min': parsed.year, 'max': parsed.year},
      ...filters.vehicle.ranges(),
      ...filters.job.ranges(),
    };
    final arguments = searchListingsArguments(
      query: text,
      offset: start,
      countryId: countryId,
      categoryId: categoryId,
      cityId: filters.cityId,
      districtId: filters.districtId,
      minPrice: minPrice,
      maxPrice: maxPrice,
      attributes: attributes.isEmpty ? null : attributes,
      attributeRanges: ranges.isEmpty ? null : ranges,
      condition: filters.vehicle.condition,
    );
    final key = arguments.entries
        .map((entry) => '${entry.key}:${entry.value}')
        .join('|');
    return _pages.fetch(key, () async {
      final raw = await _client.rpc('search_listings', params: arguments);
      if (raw is! List || raw.isEmpty) {
        return const AdPage([], hasMore: false);
      }
      final now = DateTime.now();
      final ids = <String>[];
      for (final item in raw) {
        if (item is! Map) continue;
        final row = item.map((key, value) => MapEntry(key.toString(), value));
        final id = row['id'];
        if (id is String && isActivePublicListing(row, now)) ids.add(id);
      }
      if (ids.isEmpty) return const AdPage([], hasMore: false);
      var rowsQuery = _client
          .from('listings')
          .select(_cardColumns)
          .inFilter('id', ids);
      if (countryId != null) {
        rowsQuery = rowsQuery.or('country_id.eq.$countryId,country_id.is.null');
      }
      final rows = await rowsQuery;
      final byId = {for (final ad in _ads(rows)) ad.id: ad};
      final ads = [
        for (final id in ids)
          if (byId[id] != null) byId[id]!,
      ];
      return AdPage(ads, hasMore: raw.length >= listingPageSize && start < 200);
    }, fresh: fresh);
  }

  @override
  Future<Ad?> fetchById(String id) {
    return _details.fetch('detail:$id', () => _loadDetail(id));
  }

  /// Counts one open of the details page. Cards never call this.
  ///
  /// The server rejects a second count for the same viewer inside 24 hours.
  /// Until that migration is applied, the existing function counts once per
  /// calendar day instead. The cache is dropped only after the call succeeds,
  /// so the following read can show the stored total.
  @override
  Future<void> recordView(String listingId) async {
    final id = listingId.trim();
    if (id.isEmpty) return;
    final session = await _viewerSession();
    await _client.rpc(
      'record_listing_view',
      params: {'p_listing_id': id, 'p_session_id': session},
    );
    _details.markStale(prefix: 'detail:$id');
  }

  /// Same leaf category, selected country, active and unexpired. At most 12.
  @override
  Future<List<Ad>> relatedListings(Ad ad) async {
    final slug = ad.subcategorySlug ?? ad.category.slug;
    final categoryId = await _categoryId(slug);
    if (categoryId == null) return const [];
    final countryId = _countryId;
    final key = 'related:${ad.id}:$categoryId:${countryId ?? ''}';
    final page = await _pages.fetch(key, () async {
      try {
        return await _relatedQuery(ad, categoryId, countryId);
      } on PostgrestException catch (error) {
        if (!_retryWithoutMissingColumns(error)) rethrow;
        return _relatedQuery(ad, categoryId, countryId);
      }
    });
    return page.ads;
  }

  Future<AdPage> _relatedQuery(
    Ad ad,
    String categoryId,
    String? countryId,
  ) async {
    final now = DateTime.now().toUtc();
    var query = _client
        .from('listings')
        .select(_relatedColumns)
        .eq('status', 'active')
        .eq('category_id', categoryId)
        .neq('id', ad.id);
    if (_origin) query = query.neq('listing_origin', 'simulated');
    if (countryId != null) {
      query = query.or('country_id.eq.$countryId,country_id.is.null');
    }
    final ordered = _pinLifetime
        ? query.order('pinned_at', ascending: false, nullsFirst: false)
        : query;
    final rows = await ordered
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .limit(12);
    final rule = RelatedListingQuery(
      listingId: ad.id,
      categoryId: categoryId,
      countryId: countryId,
      now: now,
    );
    final accepted = rule.select([
      for (final row in rows) Map<String, dynamic>.from(row),
    ]);
    return AdPage(_ads(accepted), hasMore: false);
  }

  Future<Ad?> _loadDetail(String id) async {
    try {
      return await _detail(id, listingNumber: true);
    } on PostgrestException catch (error) {
      if (_retryWithoutMissingColumns(error)) {
        return _detail(id, listingNumber: true);
      }
      if (!_missingListingNumber(error)) rethrow;
      return _detail(id, listingNumber: false);
    }
  }

  Future<Ad?> _detail(String id, {required bool listingNumber}) async {
    final row = await _client
        .from('listings')
        .select(_detailSelect(listingNumber: listingNumber))
        .eq('id', id)
        .or(publicListingFilter())
        .maybeSingle();
    if (row == null) return null;
    final ad = parsePublicListing(
      row,
      publicUrl: _publicUrl,
      now: DateTime.now(),
    );
    if (ad == null) return null;
    final inspection = await _inspectionLink(id);
    return inspection == null ? ad : ad.withInspection(inspection);
  }

  Future<ListingInspectionLink?> _inspectionLink(String id) async {
    try {
      final row = await _client
          .from('listing_inspections')
          .select('storage_path, original_name')
          .eq('listing_id', id)
          .maybeSingle();
      final path = row?['storage_path'];
      if (path is! String || path.trim().isEmpty || path.contains('..')) {
        return null;
      }
      final name = row?['original_name'];
      return ListingInspectionLink(
        path: path.trim(),
        fileName: name is String && name.trim().isNotEmpty
            ? name.trim()
            : 'inspection',
      );
    } catch (_) {
      return null;
    }
  }

  bool _missingListingNumber(PostgrestException error) {
    return '${error.code} ${error.message}'.toLowerCase().contains(
      'listing_number',
    );
  }

  Future<String> _viewerSession() async {
    final preferences = await SharedPreferences.getInstance();
    final existing = preferences.getString(_viewerSessionKey);
    if (existing != null && _viewerSessionPattern.hasMatch(existing)) {
      return existing;
    }
    final created = newClientKey();
    await preferences.setString(_viewerSessionKey, created);
    return created;
  }

  static const String _viewerSessionKey = 'listing.viewer_session';
  static final RegExp _viewerSessionPattern = RegExp(
    r'^[A-Za-z0-9_-]{16,128}$',
  );

  @override
  Future<void> startChat(String listingId) async {
    await _client.rpc(
      'start_conversation',
      params: {'p_listing_id': listingId},
    );
  }

  Future<AdPage> _feed({
    required int limit,
    Ad? after,
    bool fresh = false,
    bool excludePinned = false,
    String? categorySlug,
  }) {
    final size = limit.clamp(1, listingPageSize);
    final key =
        'feed:$size:${after?.id ?? ''}:${_countryId ?? ''}:$excludePinned:${categorySlug ?? ''}';
    return _pages.fetch(key, () async {
      try {
        return await _feedQuery(
          size: size,
          after: after,
          excludePinned: excludePinned,
          categorySlug: categorySlug,
        );
      } on PostgrestException catch (error) {
        if (!_retryWithoutMissingColumns(error)) rethrow;
        return _feedQuery(
          size: size,
          after: after,
          excludePinned: excludePinned,
          categorySlug: categorySlug,
        );
      }
    }, fresh: fresh);
  }

  Future<AdPage> _feedQuery({
    required int size,
    Ad? after,
    bool excludePinned = false,
    String? categorySlug,
  }) async {
    var query = _client
        .from('listings')
        .select(_cardColumns)
        .or(publicListingFilter())
        .neq('status', 'sold')
        .not('ranked_at', 'is', null);
    if (categorySlug != null) {
      final ids = await _family(categorySlug);
      if (ids.isEmpty) return const AdPage([], hasMore: false);
      query = query.inFilter('category_id', ids);
    }
    final countryId = _countryId;
    if (countryId != null) {
      query = query.or('country_id.eq.$countryId,country_id.is.null');
    }
    if (excludePinned && _pinLifetime) {
      query = query.isFilter('pinned_at', null);
    }
    if (_origin) query = query.neq('listing_origin', 'simulated');
    final cursor = after;
    final ranked = cursor?.rankedAt ?? cursor?.createdAt;
    final pinFirst =
        !excludePinned && (cursor == null || ranked == null) && _pinLifetime;
    if (cursor != null && ranked != null) {
      if (_pinLifetime) query = query.isFilter('pinned_at', null);
      query = query.or(_before(ranked, cursor.id, 'ranked_at'));
    }
    final ordered = pinFirst
        ? query.order('pinned_at', ascending: false, nullsFirst: false)
        : query;
    final rows = await ordered
        .order('ranked_at', ascending: false)
        .order('id', ascending: false)
        .limit(size);
    return _page(rows);
  }

  String? _flagForCodes(List<String> codes) {
    if (codes.isEmpty) return null;
    for (final entry in vehicleOriginFlagCodes.entries) {
      if (entry.value.length == codes.length &&
          entry.value.every(codes.contains)) {
        return entry.key;
      }
    }
    return null;
  }

  Future<List<String>> _idsForSlugs(Iterable<String> slugs) async {
    final key = slugs.join(',');
    final cached = _slugIds[key];
    if (cached != null) return cached;
    await _loadCatalog();
    final wanted = slugs.toSet();
    final ids = [
      for (final row in _catalog!)
        if (wanted.contains(row.slug)) row.id,
    ];
    _slugIds[key] = ids;
    return ids;
  }

  Future<List<String>> _family(String slug) async {
    final cached = _familyIds[slug];
    if (cached != null) return cached;
    await _loadCatalog();
    final roots = [
      for (final row in _catalog!)
        if (row.slug == slug) row.id,
    ];
    var ids = categoryIdsInScope(rootIds: roots, categories: _catalog!);
    if (ids.isEmpty) {
      final category = AdCategory.fromSlug(slug);
      if (category != null) {
        ids = await _idsForSlugs([
          for (final item in AdSubcategory.forParent(category)) item.slug,
        ]);
      }
    }
    _familyIds[slug] = ids;
    return ids;
  }

  Future<List<String>> _expandIds(List<String> roots) async {
    if (roots.isEmpty) return roots;
    await _loadCatalog();
    return categoryIdsInScope(rootIds: roots, categories: _catalog!);
  }

  Future<void> _loadCatalog() async {
    if (_catalog != null) return;
    final rows = await _client
        .from('categories')
        .select('id, slug, parent_id')
        .limit(2000);
    _catalog = [
      for (final row in rows)
        if (row['id'] is String && row['slug'] is String)
          CategoryNode(
            id: row['id'] as String,
            slug: row['slug'] as String,
            parentId: row['parent_id'] is String
                ? row['parent_id'] as String
                : null,
          ),
    ];
  }

  Future<List<PricePoint>> fetchPriceHistory(String listingId) async {
    final raw = await _client
        .from('listing_price_changes')
        .select('old_price_kwd, new_price_kwd, changed_at')
        .eq('listing_id', listingId)
        .order('changed_at', ascending: false)
        .limit(20);
    return [
      for (final row in raw)
        if (row['changed_at'] != null)
          PricePoint(
            oldPrice: row['old_price_kwd'] as num?,
            newPrice: row['new_price_kwd'] as num?,
            changedAt:
                DateTime.tryParse('${row['changed_at']}')?.toLocal() ??
                DateTime.fromMillisecondsSinceEpoch(0),
          ),
    ];
  }

  /// Public listing pins only. The caller's position is never written.
  Future<List<Ad>> fetchMapListings({
    String? categorySlug,
    num? minPrice,
    num? maxPrice,
  }) async {
    var query = _client
        .from('listings')
        .select(_mapColumns)
        .or(publicListingFilter())
        .not('latitude', 'is', null)
        .not('longitude', 'is', null);
    final countryId = _countryId;
    if (countryId != null) {
      query = query.or('country_id.eq.$countryId,country_id.is.null');
    }
    if (categorySlug != null) {
      final ids = await _family(categorySlug);
      if (ids.isEmpty) return const [];
      query = query.inFilter('category_id', ids);
    }
    if (minPrice != null) query = query.gte('price_kwd', minPrice);
    if (maxPrice != null) query = query.lte('price_kwd', maxPrice);
    final rows = await query.order('ranked_at', ascending: false).limit(80);
    return _ads(rows);
  }

  /// Active listings that already store a latitude and longitude.
  Future<List<Ad>> fetchNearbyListings() async {
    try {
      return await _nearby(includeOrigin: _origin);
    } on PostgrestException catch (error) {
      if (!_retryWithoutMissingColumns(error)) rethrow;
      return _nearby(includeOrigin: false);
    }
  }

  Future<List<Ad>> _nearby({required bool includeOrigin}) async {
    var query = _client
        .from('listings')
        .select('''
id, title, description, price_kwd, latitude, longitude, created_at, ranked_at, status, expires_at, sold_at,
cities(name_en, name_ar),
categories(slug),
listing_media(media_type, storage_path, position, mime_type),
profiles!listings_owner_id_fkey(is_verified),
companies(is_verified)
''')
        .eq('status', 'active')
        .not('latitude', 'is', null)
        .not('longitude', 'is', null);
    final countryId = _countryId;
    if (countryId != null) {
      query = query.or('country_id.eq.$countryId,country_id.is.null');
    }
    if (includeOrigin) query = query.neq('listing_origin', 'simulated');
    final rows = await query.order('created_at', ascending: false).limit(200);
    final ads = [
      for (final ad in _ads(rows))
        if (ad.latitude != null && ad.longitude != null && !ad.sold) ad,
    ];
    return ads;
  }

  /// One page of listing videos. Only the returned page is downloaded.
  Future<VideoPage> fetchVideoFeed({DateTime? before}) async {
    var query = _client
        .from('listing_media')
        .select('created_at, listings!inner($_detailColumns)')
        .eq('media_type', 'video')
        .or(publicListingFilter(), referencedTable: 'listings');
    final countryId = _countryId;
    if (countryId != null) query = query.eq('listings.country_id', countryId);
    if (before != null) {
      query = query.lt('created_at', before.toUtc().toIso8601String());
    }
    final rows = await query.order('created_at', ascending: false).limit(8);
    final now = DateTime.now();
    final ads = <Ad>[];
    DateTime? oldest;
    for (final row in rows) {
      final created = DateTime.tryParse('${row['created_at']}');
      if (created != null && (oldest == null || created.isBefore(oldest))) {
        oldest = created;
      }
      final listing = row['listings'];
      if (listing is! Map) continue;
      final ad = parsePublicListing(
        listing.map((key, value) => MapEntry(key.toString(), value)),
        publicUrl: _publicUrl,
        now: now,
      );
      if (ad != null && ad.videoUrl != null) ads.add(ad);
    }
    return VideoPage(ads, rows.length >= 8 ? oldest : null);
  }

  /// Filter object accepted by `saved_searches`. Year is a number so it
  /// matches the value stored on the listing.
  Future<Map<String, Object>> savedSearchFilters(SmartQuery query) async {
    final filters = <String, Object>{};
    if (query.categorySlug != null) {
      final id = await _categoryId(query.categorySlug!);
      if (id != null) filters['category_id'] = id;
    }
    final countryId = await _countryUuid(query.countryCode) ?? _countryId;
    if (countryId != null) filters['country_id'] = countryId;
    if (query.minPrice != null) filters['min_price'] = query.minPrice!;
    if (query.maxPrice != null) filters['max_price'] = query.maxPrice!;
    final attributes = <String, Object>{
      if (query.make != null) 'make': query.make!,
      if (query.model != null) 'model': query.model!,
      if (query.brand != null) 'brand': query.brand!,
      if (query.year != null) 'year': query.year!,
    };
    if (attributes.isNotEmpty) filters['attributes'] = attributes;
    return filters;
  }

  Future<String?> _countryUuid(String? code) async {
    if (code == null || code.isEmpty) return null;
    final row = await _client
        .from('countries')
        .select('id')
        .eq('code', code)
        .maybeSingle();
    final id = row?['id'];
    return id is String && id.isNotEmpty ? id : null;
  }

  Future<String?> _categoryId(String slug) async {
    final row = await _client
        .from('categories')
        .select('id')
        .eq('slug', slug)
        .maybeSingle();
    final id = row?['id'];
    return id is String && id.isNotEmpty ? id : null;
  }

  AdPage _page(List<dynamic> rows) {
    return AdPage(_ads(rows), hasMore: rows.length >= listingPageSize);
  }

  List<Ad> _ads(List<dynamic> rows) {
    final now = DateTime.now();
    return [
      for (final row in rows)
        if (row is Map)
          ?parsePublicListing(
            row.map((key, value) => MapEntry(key.toString(), value)),
            publicUrl: _publicUrl,
            now: now,
          ),
    ];
  }

  String _publicUrl(String bucket, String path) {
    return _client.storage.from(bucket).getPublicUrl(path);
  }

  /// Keyset predicate: rows strictly before [at] / [id] in descending order.
  static String _before(DateTime at, String id, String column) {
    final stamp = '"${at.toUtc().toIso8601String()}"';
    final safeId = id.replaceAll(RegExp(r'[^0-9a-fA-F-]'), '');
    return '$column.lt.$stamp,and($column.eq.$stamp,id.lt.$safeId)';
  }
}

/// A page of video listings and the cursor for the next page.
class VideoPage {
  const VideoPage(this.ads, this.nextBefore);

  final List<Ad> ads;
  final DateTime? nextBefore;
}
