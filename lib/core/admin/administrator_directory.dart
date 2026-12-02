import 'package:supabase_flutter/supabase_flutter.dart';

/// User ids of verified administrators, loaded from `administrator_ids`.
///
/// The function reads `private.admin_users` on the server. A missing function
/// leaves the set empty, so verified people keep the blue badge. The set is
/// loaded once per launch rather than once per listing or message.
class AdministratorDirectory {
  static Set<String> _ids = {};

  static bool isAdministrator(String? id) {
    if (id == null || id.isEmpty) return false;
    return _ids.contains(id);
  }

  static void replace(Set<String> ids) {
    _ids = Set<String>.unmodifiable(ids);
  }

  static Future<void> refresh(SupabaseClient client) async {
    try {
      final raw = await client.rpc('administrator_ids');
      final ids = <String>{};
      if (raw is List) {
        for (final item in raw) {
          final id = item?.toString() ?? '';
          if (id.isNotEmpty) ids.add(id);
        }
      }
      replace(ids);
    } catch (_) {
      replace({});
    }
  }
}
