import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../routing/app_routes.dart';
import 'permission_choice.dart';

/// iOS push through the existing Firebase Messaging plugin and
/// `register_push_token`. The iOS app reads `GoogleService-Info.plist`.
/// The server key never enters this file.
class PushService {
  static const permissionDeniedKey = 'notifications.permission_denied';
  static const installationKey = 'notifications.installation_id';

  static SupabaseClient? client;
  static String? _token;
  static String? _installationId;

  /// Keeps the stored installation id when it is already valid.
  static String installationIdFrom(String? stored, String generated) {
    final existing = stored?.trim() ?? '';
    if (RegExp(r'^[A-Za-z0-9_-]{16,80}$').hasMatch(existing)) return existing;
    return generated;
  }

  static String generateInstallationId() {
    final random = Random.secure();
    return List<int>.generate(
      16,
      (_) => random.nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Application language used for push copy. Device language is the fallback.
  static String? preferredLanguage;

  /// True on iOS, where the bundled plist configures Firebase, or when the
  /// four compile-time values are present for another platform.
  static bool get configured {
    if (kIsWeb) return false;
    if (Platform.isIOS) return true;
    return _apiKey.isNotEmpty &&
        _appId.isNotEmpty &&
        _senderId.isNotEmpty &&
        _projectId.isNotEmpty;
  }

  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static void Function(String path)? onOpen;
  static VoidCallback? onForeground;
  static String? pendingPath;

  /// Completes after the notification permission decision for this launch.
  /// Country selection waits for this so the two prompts do not stack.
  /// An idle launch is a new completed future so a later wait is not stuck
  /// on the future created when the library loaded.
  static Completer<void>? _launch;

  static Future<void> get ready => _launch?.future ?? Future<void>.value();

  static Future<void> start(SupabaseClient? client) async {
    final done = Completer<void>();
    _launch = done;
    try {
      await _start(client);
    } finally {
      if (!done.isCompleted) done.complete();
      if (identical(_launch, done)) _launch = null;
    }
  }

  static Future<void> _start(SupabaseClient? client) async {
    PushService.client = client;
    if (!configured || client == null || kIsWeb) return;
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString('app.locale');
    if (stored == 'ar' || stored == 'en') preferredLanguage = stored;
    final installation = installationIdFrom(
      preferences.getString(installationKey),
      generateInstallationId(),
    );
    if (preferences.getString(installationKey) != installation) {
      await preferences.setString(installationKey, installation);
    }
    _installationId = installation;
    await _ensureFirebase();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackground);
    final messaging = FirebaseMessaging.instance;
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    final current = await messaging.getNotificationSettings();
    final step = notificationPermissionStep(current.authorizationStatus.name);
    final NotificationSettings settings;
    if (step == NotificationPermissionStep.requestSystemDialog) {
      settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } else {
      settings = current;
    }
    final decision = notificationPermissionStep(
      settings.authorizationStatus.name,
    );
    if (decision == NotificationPermissionStep.leaveDenied) {
      await preferences.setBool(permissionDeniedKey, true);
      return;
    }
    await preferences.setBool(permissionDeniedKey, false);
    client.auth.onAuthStateChange.listen((state) {
      final token = _token;
      if (token == null || state.session == null) return;
      _register(client, token);
    });
    try {
      // `onRegistered` emits a Firebase Installation ID. FCM HTTP v1 and
      // `register_push_token` still use the registration token.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null) await _register(client, token);
    } catch (_) {
      debugPrint('FCM token is not ready yet.');
    }
    // ignore: deprecated_member_use
    messaging.onTokenRefresh.listen((next) => _register(client, next));
    FirebaseMessaging.onMessage.listen((_) => onForeground?.call());
    FirebaseMessaging.onMessageOpenedApp.listen(_open);
    final initial = await messaging.getInitialMessage();
    if (initial != null) _open(initial);
  }

  /// Removes this device token while the session still exists.
  static Future<void> unregister() async {
    final current = client;
    final token = _token;
    if (current == null || token == null || current.auth.currentUser == null) {
      return;
    }
    try {
      await current.from('push_tokens').delete().eq('token', token);
    } catch (_) {
      debugPrint('FCM token removal failed.');
    }
  }

  static Future<void> _ensureFirebase() async {
    if (Firebase.apps.isNotEmpty) return;
    if (!kIsWeb && Platform.isIOS) {
      await Firebase.initializeApp();
      return;
    }
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: _apiKey,
        appId: _appId,
        messagingSenderId: _senderId,
        projectId: _projectId,
        iosBundleId: 'com.alsoor.app',
      ),
    );
  }

  static void _open(RemoteMessage message) {
    final path = AppRoutes.noticePath(
      entityType: message.data['entity_type']?.toString(),
      entityId: message.data['entity_id']?.toString(),
    );
    if (path == null) return;
    final handler = onOpen;
    if (handler == null) {
      pendingPath = path;
    } else {
      handler(path);
    }
  }

  /// Stores the in-app language and updates this device token when one exists.
  static Future<void> rememberLanguage(String languageCode) async {
    if (languageCode != 'ar' && languageCode != 'en') return;
    preferredLanguage = languageCode;
    final current = client;
    final token = _token;
    if (current == null || token == null || !configured || kIsWeb) return;
    try {
      await _register(current, token);
    } catch (error) {
      debugPrint('Push language update failed: $error');
    }
  }

  static Future<void> _register(SupabaseClient client, String token) async {
    final previous = _token;
    _token = token;
    if (client.auth.currentUser == null) return;
    final platform = Platform.isIOS ? 'ios' : 'android';
    final selected = preferredLanguage;
    final locale = selected == 'ar' || selected == 'en'
        ? selected!
        : Platform.localeName.toLowerCase().startsWith('ar')
        ? 'ar'
        : 'en';
    String? apnsToken;
    if (Platform.isIOS) {
      try {
        apnsToken = await FirebaseMessaging.instance.getAPNSToken();
      } catch (_) {
        apnsToken = null;
      }
    }
    final installation = _installationId;
    await client.rpc(
      'register_push_token',
      params: {
        'p_token': token,
        'p_platform': platform,
        'p_locale': locale,
        'p_installation_id': ?installation,
        if (apnsToken != null &&
            RegExp(r'^[A-Fa-f0-9]{16,200}$').hasMatch(apnsToken))
          'p_apns_token': apnsToken,
      },
    );
    if (previous != null && previous != token) {
      try {
        await client.from('push_tokens').delete().eq('token', previous);
      } catch (_) {
        debugPrint('Previous FCM token removal failed.');
      }
    }
    await client
        .from('notification_preferences')
        .update({'push_enabled': true})
        .eq('in_app_enabled', true)
        .eq('push_enabled', false);
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackground(RemoteMessage message) async {
  if (Firebase.apps.isNotEmpty) return;
  if (!kIsWeb && Platform.isIOS) {
    await Firebase.initializeApp();
  }
}
