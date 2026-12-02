import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../account/domain/account_failure.dart';

/// The selling and buying headline on the home screen, in both languages.
class HomepageCopy {
  const HomepageCopy({required this.headlineEn, required this.headlineAr});

  final String headlineEn;
  final String headlineAr;
}

/// Reads the headline for every visitor and saves it for an administrator.
abstract interface class HomepageCopyRepository {
  Future<HomepageCopy?> fetch();

  Future<void> save({required String headlineEn, required String headlineAr});
}

class UnavailableHomepageCopyRepository implements HomepageCopyRepository {
  const UnavailableHomepageCopyRepository();

  @override
  Future<HomepageCopy?> fetch() async => null;

  @override
  Future<void> save({
    required String headlineEn,
    required String headlineAr,
  }) async {
    throw const AccountFailure(AccountFailureKind.notConfigured);
  }
}

/// Last headline that reached this device, so the home line is never blank.
class HomepageHeadlines {
  HomepageHeadlines._();

  static const fallbackEn = 'With ALSOOR, Your Ad Is Easier!';
  static const fallbackAr = 'مع السور، إعلانك أسهل';
  static const enKey = 'home.headline.en';
  static const arKey = 'home.headline.ar';

  static String? en;
  static String? ar;
  static var restored = false;
  static final generation = ValueNotifier<int>(0);

  static Future<void> restore(SharedPreferences preferences) async {
    en = _clean(preferences.getString(enKey));
    ar = _clean(preferences.getString(arKey));
    restored = true;
    generation.value++;
  }

  static Future<void> refresh(HomepageCopyRepository repository) async {
    try {
      final copy = await repository.fetch();
      if (copy == null) return;
      final nextEn = _clean(copy.headlineEn);
      final nextAr = _clean(copy.headlineAr);
      if (nextEn == null || nextAr == null) return;
      en = nextEn;
      ar = nextAr;
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(enKey, nextEn);
      await preferences.setString(arKey, nextAr);
      restored = true;
      generation.value++;
    } catch (_) {}
  }

  @visibleForTesting
  static void debugReset() {
    en = null;
    ar = null;
    restored = false;
    generation.value = 0;
  }

  static String? _clean(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    return text;
  }
}
