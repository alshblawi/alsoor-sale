import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/data/supabase_ads_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('live homepage pages', () async {
    final cfg =
        jsonDecode(File('config/supabase.json').readAsStringSync())
            as Map<String, dynamic>;
    final client = SupabaseClient(
      cfg['SUPABASE_URL'] as String,
      cfg['SUPABASE_ANON_KEY'] as String,
    );
    final country = await client
        .from('countries')
        .select('id')
        .eq('code', 'KW')
        .maybeSingle();
    final repo = SupabaseAdsRepository(client);
    repo.applyCountry(country?['id'] as String?);

    Future<void> walk(String name, Set<String> roots, {bool pinned = false}) async {
      final seen = <String>{};
      DateTime? at;
      String? id;
      var pages = 0;
      var hasMore = true;
      while (hasMore && pages < 8) {
        final page = await repo.homeSectionPage(
          rootSlugs: roots,
          pinnedOnly: pinned,
          afterAt: at,
          afterId: id,
        );
        pages += 1;
        final added = page.ads.where((ad) => seen.add(ad.id)).length;
        // ignore: avoid_print
        print(
          '$name page $pages raw=${page.ads.length} added=$added '
          'hasMore=${page.hasMore} cursor=${page.cursorId?.substring(0, 8)}',
        );
        hasMore = page.hasMore && page.cursorAt != null && page.cursorId != null;
        at = page.cursorAt;
        id = page.cursorId;
        if (page.ads.isEmpty) break;
      }
      // ignore: avoid_print
      print('$name total ${seen.length}');
      expect(seen, isNotEmpty);
    }

    await walk('pinned', const {}, pinned: true);
    await walk('electronics', const {'electronics'});
    await walk('vehicles', const {'vehicles'});
    await walk('services', const {'services', 'contracting'});
  });
}
