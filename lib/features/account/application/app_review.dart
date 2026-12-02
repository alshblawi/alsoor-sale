import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// Compile-time override. Empty unless the build passes
/// `--dart-define=ALSOOR_APP_STORE_ID=<numeric Apple ID>`.
const compiledAppStoreId = String.fromEnvironment('ALSOOR_APP_STORE_ID');

final _appleId = RegExp(r'^[0-9]{8,12}$');

/// Accepts only a numeric Apple App Store ID. Bundle identifiers and
/// placeholders are rejected so the app never opens a broken store link.
String? validAppleAppStoreId(String? value) {
  final id = value?.trim() ?? '';
  if (!_appleId.hasMatch(id)) return null;
  return id;
}

enum AppReviewPlatform { ios, android, other }

enum AppReviewAction { requestNative, openIosStore, none }

class AppReviewChoice {
  const AppReviewChoice(this.action, [this.appStoreId]);

  final AppReviewAction action;
  final String? appStoreId;
}

/// Native review is requested only from an explicit tap, and only on the
/// platform whose official API is available. The App Store page is used when
/// that API cannot be presented and a real numeric Apple ID is configured.
AppReviewChoice chooseAppReviewAction({
  required AppReviewPlatform platform,
  required bool nativeAvailable,
  String? appStoreId,
}) {
  final id = validAppleAppStoreId(appStoreId);
  if ((platform == AppReviewPlatform.ios ||
          platform == AppReviewPlatform.android) &&
      nativeAvailable) {
    return const AppReviewChoice(AppReviewAction.requestNative);
  }
  if ((platform == AppReviewPlatform.ios ||
          platform == AppReviewPlatform.other) &&
      id != null) {
    return AppReviewChoice(AppReviewAction.openIosStore, id);
  }
  return const AppReviewChoice(AppReviewAction.none);
}

AppReviewPlatform currentAppReviewPlatform() {
  if (kIsWeb) return AppReviewPlatform.other;
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS => AppReviewPlatform.ios,
    TargetPlatform.android => AppReviewPlatform.android,
    _ => AppReviewPlatform.other,
  };
}

Uri appleReviewUri(String appStoreId) {
  final id = validAppleAppStoreId(appStoreId);
  if (id == null) {
    throw ArgumentError.value(
      appStoreId,
      'appStoreId',
      'not a numeric Apple ID',
    );
  }
  return Uri.https('apps.apple.com', '/app/id$id', {'action': 'write-review'});
}

/// A published listing wins over the compile-time value so the review page
/// can be enabled after release without shipping another build.
Future<String?> resolveAppStoreId(Future<String?> Function()? remote) async {
  if (remote != null) {
    try {
      final remoteId = validAppleAppStoreId(await remote());
      if (remoteId != null) return remoteId;
    } catch (_) {
      // The listing table may not be applied yet.
    }
  }
  return validAppleAppStoreId(compiledAppStoreId);
}

/// Reads the iOS store listing. Missing table, missing row, and network
/// failures all resolve to "no ID" rather than a guessed identifier.
Future<String?> readIosAppStoreId(SupabaseClient client) async {
  try {
    final row = await client
        .from('store_listings')
        .select('store_id')
        .eq('platform', 'ios')
        .maybeSingle();
    final value = row?['store_id'];
    return value is String ? value : null;
  } catch (_) {
    return null;
  }
}

/// Asks Apple or Google for the official in-app review dialog. Opens the
/// App Store review page only when that dialog cannot be presented and a
/// valid Apple ID is known. Never writes a rating anywhere.
Future<AppReviewChoice> requestAppReview({
  Future<String?> Function()? readStoreId,
  AppReviewPlatform? platform,
  Future<bool> Function()? isNativeAvailable,
  Future<void> Function()? requestNative,
  Future<void> Function(String appStoreId)? openStore,
}) async {
  if (kIsWeb) return const AppReviewChoice(AppReviewAction.none);
  final resolvedPlatform = platform ?? currentAppReviewPlatform();
  var native = false;
  if (resolvedPlatform == AppReviewPlatform.ios ||
      resolvedPlatform == AppReviewPlatform.android) {
    try {
      native = await (isNativeAvailable ?? InAppReview.instance.isAvailable)();
    } catch (_) {
      native = false;
    }
  }
  final choice = chooseAppReviewAction(
    platform: resolvedPlatform,
    nativeAvailable: native,
    appStoreId: await resolveAppStoreId(readStoreId),
  );
  switch (choice.action) {
    case AppReviewAction.requestNative:
      try {
        await (requestNative ?? InAppReview.instance.requestReview)();
      } catch (_) {}
    case AppReviewAction.openIosStore:
      final storeId = choice.appStoreId;
      if (storeId == null) return choice;
      try {
        if (openStore != null) {
          await openStore(storeId);
        } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
          await InAppReview.instance.openStoreListing(appStoreId: storeId);
        } else {
          await launchUrl(
            appleReviewUri(storeId),
            mode: LaunchMode.externalApplication,
          );
        }
      } catch (_) {}
    case AppReviewAction.none:
      break;
  }
  return choice;
}
