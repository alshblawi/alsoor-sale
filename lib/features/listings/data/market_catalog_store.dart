import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/market_catalog.dart';

/// Loads catalog rows added after this app version shipped.
///
/// Failure is ignored. Filters keep using the bundled catalog.
class MarketCatalogStore {
  static Future<void> refresh(SupabaseClient client) async {
    try {
      final rows = await client
          .from('market_catalog')
          .select(
            'family, attribute_key, parent_value, value, label_en, label_ar, sort_order, is_active',
          )
          .eq('is_active', true)
          .limit(8000)
          .timeout(const Duration(seconds: 4));
      MarketCatalog.replaceRemote([
        for (final row in rows)
          MarketCatalogRow.fromJson(Map<String, dynamic>.from(row)),
      ]);
    } catch (_) {
      debugPrint('Market catalog refresh skipped.');
    }
  }
}
