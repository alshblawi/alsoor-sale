import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/di/app_scope.dart';
import 'core/notifications/push_service.dart';
import 'core/notifications/unread_counts.dart';
import 'core/notifications/unread_scope.dart';
import 'core/localization/l10n.dart';
import 'core/localization/locale_controller.dart';
import 'core/theme/app_backdrop.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_controller.dart';
import 'features/auth/application/auth_deep_links.dart';
import 'features/chats/application/chat_inbox.dart';
import 'features/chats/data/chat_repository.dart';
import 'shared/layout/page_scroll.dart';
import 'shared/layout/web_site_frame.dart';
import 'shared/layout/website_chrome.dart';
import 'routing/app_router.dart';
import 'routing/app_routes.dart';

class FourSaleApp extends StatefulWidget {
  const FourSaleApp({
    super.key,
    required this.dependencies,
    this.router,
    this.initialLocation,
    this.website,
  });

  final AppDependencies dependencies;

  /// Optional router override, mainly for tests.
  final GoRouter? router;

  /// Used when [router] is null. Defaults to home.
  final String? initialLocation;

  /// Website frame. Defaults to the real web platform.
  final bool? website;

  @override
  State<FourSaleApp> createState() => _FourSaleAppState();
}

class _FourSaleAppState extends State<FourSaleApp> with WidgetsBindingObserver {
  late final GoRouter _router =
      widget.router ??
      createAppRouter(
        authController: widget.dependencies.authController,
        initialLocation: _initialLocation(),
      );
  late final AuthDeepLinks _authLinks = AuthDeepLinks(
    auth: widget.dependencies.authController,
    go: (location) {
      if (mounted) _router.go(location);
    },
  );

  /// A first launch opens the introduction. A named route, including one
  /// opened from a notification, stays on that route.
  String _initialLocation() {
    final requested = widget.initialLocation;
    final showIntro = widget.dependencies.onboarding?.shouldShow ?? false;
    if (showIntro && (requested == null || requested == AppRoutes.home)) {
      return AppRoutes.onboarding;
    }
    return requested ?? AppRoutes.home;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_authLinks.start());
    PushService.onOpen = (path) {
      if (mounted) _router.push(path);
    };
    PushService.onForeground = () => _unread.refresh();
    final pending = PushService.pendingPath;
    if (pending != null) {
      PushService.pendingPath = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _router.push(pending);
      });
    }
  }

  late final UnreadCounts _unread = UnreadCounts(
    widget.dependencies.accountRepository,
    widget.dependencies.authController,
  );
  late final ChatInbox _inbox = ChatInbox(
    widget.dependencies.chatRepository,
    widget.dependencies.authController,
  );

  @override
  void didChangePlatformBrightness() {
    widget.dependencies.themeController.didChangePlatformBrightness();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authLinks.dispose();
    PushService.onOpen = null;
    PushService.onForeground = null;
    _inbox.dispose();
    _unread.dispose();
    if (widget.router == null) _router.dispose();
    widget.dependencies.viewHistory?.dispose();
    widget.dependencies.authController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localeController = widget.dependencies.localeController;
    final themeController = widget.dependencies.themeController;

    return AppScope(
      dependencies: widget.dependencies,
      child: UnreadScope(
        counts: _unread,
        child: ChatInboxScope(
          inbox: _inbox,
          child: ListenableBuilder(
            listenable: Listenable.merge([localeController, themeController]),
            builder: (context, _) => MaterialApp.router(
              debugShowCheckedModeBanner: false,
              onGenerateTitle: (context) =>
                  kIsWeb ? 'ALSOOR SALE' : context.l10n.appTitle,
              theme: AppTheme.light(
                localeController.locale ?? const Locale('ar'),
              ),
              darkTheme: AppTheme.dark(
                localeController.locale ?? const Locale('ar'),
              ),
              themeMode: themeController.themeMode,
              themeAnimationDuration: Duration.zero,
              builder: (context, child) {
                final page = child ?? const SizedBox.shrink();
                final website = widget.website ?? kIsWeb;
                final framed = website
                    ? WebSiteFrame(router: _router, child: page)
                    : page;
                return RefreshCue(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const AppBackdrop(),
                      WebsiteChrome(
                        enabled: website,
                        child: AnnotatedRegion<SystemUiOverlayStyle>(
                          value: AppTheme.overlay(Theme.of(context).brightness),
                          child: DefaultTextStyle.merge(
                            textAlign: TextAlign.center,
                            child: _ChatActivity(child: framed),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
              routerConfig: _router,
              locale:
                  localeController.locale ?? LocaleController.defaultLocale,
              supportedLocales: LocaleController.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              // Honor the saved/controller locale. Fresh installs resolve to
              // Arabic via LocaleController (never the device language).
              localeListResolutionCallback: (deviceLocales, supported) =>
                  localeController.locale ?? LocaleController.defaultLocale,
              localeResolutionCallback: (locale, supported) =>
                  localeController.locale ?? LocaleController.defaultLocale,
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps presence tied to the app lifecycle. Delivery and unread counts
/// follow the single inbox subscription.
class _ChatActivity extends StatefulWidget {
  const _ChatActivity({required this.child});

  final Widget child;

  @override
  State<_ChatActivity> createState() => _ChatActivityState();
}

class _ChatActivityState extends State<_ChatActivity>
    with WidgetsBindingObserver {
  AuthController? _auth;
  ChatRepository? _chat;
  ChatInbox? _inbox;
  var _resumed = true;
  bool? _active;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    if (_auth != scope.authController) {
      _auth?.removeListener(_sync);
      _auth = scope.authController;
      _auth!.addListener(_sync);
    }
    _chat = scope.chatRepository;
    _inbox = ChatInboxScope.of(context);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _resumed = true;
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _resumed = false;
    }
    _inbox?.setForeground(_resumed);
    _sync();
  }

  void _sync() {
    final active = _resumed && (_auth?.isSignedIn ?? false);
    if (_active == active) return;
    _active = active;
    _inbox?.setForeground(_resumed);
    _chat?.setAppActive(active);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _auth?.removeListener(_sync);
    _chat?.setAppActive(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
