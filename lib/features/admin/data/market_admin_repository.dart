import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/simulated_deletion.dart';

class RegistrationCounter {
  const RegistrationCounter({
    required this.baseline,
    required this.flutterVerified,
    required this.displayed,
  });

  final int baseline;
  final int flutterVerified;
  final int displayed;
}

class SimulatedCategoryCount {
  const SimulatedCategoryCount({
    required this.slug,
    required this.count,
    this.nameAr,
    this.nameEn,
    this.target = 600,
  });

  final String slug;
  final int count;
  final String? nameAr;
  final String? nameEn;
  final int target;

  String label(String languageCode) {
    if (languageCode == 'ar' && nameAr != null && nameAr!.isNotEmpty) {
      return nameAr!;
    }
    if (nameEn != null && nameEn!.isNotEmpty) return nameEn!;
    return slug;
  }
}

class SimulatedListingRow {
  const SimulatedListingRow({
    required this.id,
    required this.title,
    required this.priceKwd,
    required this.category,
    required this.index,
    required this.chatEnabled,
    required this.hasMedia,
  });

  final String id;
  final String title;
  final num? priceKwd;
  final String category;
  final int index;
  final bool chatEnabled;
  final bool hasMedia;

  SimulatedRow get selection => SimulatedRow(id: id, simulated: true);
}

class SimulatedOverview {
  const SimulatedOverview({
    required this.poolReady,
    required this.total,
    required this.categories,
  });

  final bool poolReady;
  final int total;
  final List<SimulatedCategoryCount> categories;
}

class MarketAdminFailure implements Exception {
  const MarketAdminFailure(this.code);

  final String code;
}

String marketAdminCode(Object error) {
  final text = '$error';
  const codes = [
    'contact_pool_empty',
    'contact_not_owned',
    'invalid_category',
    'not_simulated_listing',
    'invalid_selection',
    'admin_required',
    'country_required',
    'invalid_attributes',
  ];
  for (final code in codes) {
    if (text.contains(code)) return code;
  }
  if (text.contains('PGRST202') ||
      text.contains('Could not find the function')) {
    return 'migration_required';
  }
  return 'failed';
}

abstract class MarketAdminRepository {
  const MarketAdminRepository();

  Future<RegistrationCounter> registrationCounter();

  Future<SimulatedOverview> simulatedOverview();

  Future<List<SimulatedListingRow>> simulatedListings({
    String? category,
    String query = '',
  });

  Future<String> authorizeOwnContact();

  Future<({int created, int total})> generateSimulated(String category);

  Future<int> deleteSimulated(List<String> ids);

  Future<int> deleteAllSimulated({String? category});
}

class UnavailableMarketAdminRepository implements MarketAdminRepository {
  const UnavailableMarketAdminRepository();

  Future<T> _refuse<T>() async {
    throw const MarketAdminFailure('migration_required');
  }

  @override
  Future<RegistrationCounter> registrationCounter() => _refuse();

  @override
  Future<SimulatedOverview> simulatedOverview() => _refuse();

  @override
  Future<List<SimulatedListingRow>> simulatedListings({
    String? category,
    String query = '',
  }) => _refuse();

  @override
  Future<String> authorizeOwnContact() => _refuse();

  @override
  Future<({int created, int total})> generateSimulated(String category) =>
      _refuse();

  @override
  Future<int> deleteSimulated(List<String> ids) => _refuse();

  @override
  Future<int> deleteAllSimulated({String? category}) => _refuse();
}

class SupabaseMarketAdminRepository implements MarketAdminRepository {
  SupabaseMarketAdminRepository(this._client);

  final SupabaseClient _client;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on MarketAdminFailure {
      rethrow;
    } catch (error) {
      throw MarketAdminFailure(marketAdminCode(error));
    }
  }

  Map<String, dynamic> _map(dynamic raw) {
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    throw const MarketAdminFailure('failed');
  }

  @override
  Future<RegistrationCounter> registrationCounter() {
    return _guard(() async {
      final row = _map(await _client.rpc('admin_registration_counter'));
      final baseline = row['baseline'];
      final added = row['flutter_verified'];
      final displayed = row['displayed'];
      if (baseline is! num || added is! num || displayed is! num) {
        throw const MarketAdminFailure('failed');
      }
      return RegistrationCounter(
        baseline: baseline.toInt(),
        flutterVerified: added.toInt(),
        displayed: displayed.toInt(),
      );
    });
  }

  @override
  Future<SimulatedOverview> simulatedOverview() {
    return _guard(() async {
      final row = _map(await _client.rpc('admin_simulated_listing_counts'));
      final categories = <SimulatedCategoryCount>[];
      final rawCategories = row['categories'];
      if (rawCategories is List) {
        for (final item in rawCategories) {
          final category = _map(item);
          final slug = category['slug'];
          final count = category['count'];
          final target = category['target'];
          if (slug is String && count is num) {
            categories.add(
              SimulatedCategoryCount(
                slug: slug,
                count: count.toInt(),
                nameAr: category['name_ar'] is String
                    ? category['name_ar'] as String
                    : null,
                nameEn: category['name_en'] is String
                    ? category['name_en'] as String
                    : null,
                target: target is num ? target.toInt() : 600,
              ),
            );
          }
        }
      }
      final total = row['total'];
      return SimulatedOverview(
        poolReady: row['pool_ready'] == true,
        total: total is num ? total.toInt() : 0,
        categories: categories,
      );
    });
  }

  @override
  Future<List<SimulatedListingRow>> simulatedListings({
    String? category,
    String query = '',
  }) {
    return _guard(() async {
      final row = _map(
        await _client.rpc(
          'admin_simulated_listings',
          params: {
            'p_category': category,
            'p_query': query,
            'p_limit': 100,
            'p_offset': 0,
          },
        ),
      );
      final rawRows = row['rows'];
      if (rawRows is! List) return const [];
      return [for (final item in rawRows) ?_listing(item)];
    });
  }

  SimulatedListingRow? _listing(dynamic item) {
    final row = _map(item);
    final id = row['id'];
    final title = row['title'];
    final category = row['sample_category'];
    final index = row['sample_index'];
    if (id is! String || title is! String || category is! String) return null;
    if (index is! num) return null;
    final price = row['price_kwd'];
    return SimulatedListingRow(
      id: id,
      title: title,
      priceKwd: price is num ? price : null,
      category: category,
      index: index.toInt(),
      chatEnabled: row['in_app_chat'] == true,
      hasMedia: row['has_media'] == true,
    );
  }

  @override
  Future<String> authorizeOwnContact() {
    return _guard(() async {
      final phone = await _client.rpc('admin_authorize_own_contact');
      if (phone is! String || phone.isEmpty) {
        throw const MarketAdminFailure('contact_pool_empty');
      }
      return phone;
    });
  }

  @override
  Future<({int created, int total})> generateSimulated(String category) {
    return _guard(() async {
      var created = 0;
      var total = 0;
      var remaining = 600;
      for (var attempt = 0; attempt < 12 && remaining > 0; attempt++) {
        final row = _map(
          await _client.rpc(
            'admin_generate_simulated_listings',
            params: {'p_category': category},
          ),
        );
        final batch = row['created'];
        final nextTotal = row['total'];
        final nextRemaining = row['remaining'];
        if (batch is! num || nextTotal is! num || nextRemaining is! num) {
          throw const MarketAdminFailure('failed');
        }
        if (batch == 0 && nextRemaining > 0) {
          throw const MarketAdminFailure('failed');
        }
        created += batch.toInt();
        total = nextTotal.toInt();
        remaining = nextRemaining.toInt();
      }
      return (created: created, total: total);
    });
  }

  @override
  Future<int> deleteSimulated(List<String> ids) {
    return _guard(() async {
      if (ids.isEmpty || ids.length > 600) {
        throw const MarketAdminFailure('invalid_selection');
      }
      var deleted = 0;
      for (var start = 0; start < ids.length; start += 100) {
        final end = start + 100 > ids.length ? ids.length : start + 100;
        final row = _map(
          await _client.rpc(
            'admin_delete_simulated_listings',
            params: {'p_ids': ids.sublist(start, end)},
          ),
        );
        final count = row['deleted'];
        if (count is! num) throw const MarketAdminFailure('failed');
        deleted += count.toInt();
      }
      return deleted;
    });
  }

  @override
  Future<int> deleteAllSimulated({String? category}) {
    return _guard(() async {
      var deleted = 0;
      var remaining = 1;
      for (var attempt = 0; attempt < 90 && remaining > 0; attempt++) {
        final row = _map(
          await _client.rpc(
            'admin_delete_all_simulated_listings',
            params: {'p_category': category},
          ),
        );
        final batch = row['deleted'];
        final nextRemaining = row['remaining'];
        if (batch is! num || nextRemaining is! num) {
          throw const MarketAdminFailure('failed');
        }
        if (batch == 0 && nextRemaining > 0) {
          throw const MarketAdminFailure('failed');
        }
        deleted += batch.toInt();
        remaining = nextRemaining.toInt();
      }
      return deleted;
    });
  }
}
