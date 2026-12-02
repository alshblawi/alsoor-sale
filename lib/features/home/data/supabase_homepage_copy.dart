import 'package:supabase_flutter/supabase_flutter.dart';

import '../../account/domain/account_failure.dart';
import 'homepage_copy.dart';

class SupabaseHomepageCopyRepository implements HomepageCopyRepository {
  SupabaseHomepageCopyRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<HomepageCopy?> fetch() async {
    final raw = await _client
        .from('homepage_copy')
        .select('headline_en, headline_ar')
        .limit(1);
    if (raw.isEmpty) return null;
    final row = raw.first;
    final en = row['headline_en'];
    final ar = row['headline_ar'];
    if (en is! String || ar is! String) return null;
    return HomepageCopy(headlineEn: en, headlineAr: ar);
  }

  @override
  Future<void> save({
    required String headlineEn,
    required String headlineAr,
  }) async {
    try {
      await _client.rpc(
        'admin_set_homepage_copy',
        params: {'p_headline_en': headlineEn, 'p_headline_ar': headlineAr},
      );
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }
}
