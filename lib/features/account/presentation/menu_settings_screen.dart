import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../application/app_review.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/notifications/unread_scope.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/language_switcher.dart';
import '../../../shared/widgets/theme_switcher.dart';
import '../../auth/application/auth_controller.dart';
import '../../car_businesses/data/car_business_repository.dart';
import '../../car_businesses/domain/car_business.dart';
import '../../car_businesses/presentation/owned_businesses_section.dart';
import 'menu_page.dart';

DateTime? _lastAccountPush;

void _openAccount(BuildContext context, AuthController auth, String route) {
  if (!auth.isSignedIn) {
    context.push(AppRoutes.signIn);
    return;
  }
  final now = DateTime.now();
  final previous = _lastAccountPush;
  if (previous != null &&
      now.difference(previous) < const Duration(milliseconds: 600)) {
    return;
  }
  if (GoRouterState.of(context).uri.path == route) return;
  _lastAccountPush = now;
  context.push(route);
}

class _SettingsLink extends StatelessWidget {
  const _SettingsLink({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ListTile(
      visualDensity: VisualDensity.compact,
      leading: badge > 0
          ? Badge(
              label: Text(badge > 99 ? '99+' : '$badge'),
              child: Icon(icon, size: 22),
            )
          : Icon(icon, size: 22),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Icon(
        rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
        color: context.palette.silver300,
      ),
      onTap: onTap,
    );
  }
}

class MenuSettingsScreen extends StatelessWidget {
  const MenuSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final auth = AppScope.of(context).authController;
    return MenuPage(
      title: l10n.settings,
      body: ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: context.contentPadding.copyWith(
              top: AppSpacing.lg,
              bottom: AppSpacing.xxxl,
            ),
            children: [
              MaxWidthBox(
                maxWidth: 640,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (auth.isSignedIn) ...[
                      Text(
                        l10n.settingsSectionAccount,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AccountCard(
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(
                            children: [
                              _SettingsLink(
                                key: const Key('profile-row-listings'),
                                icon: Icons.campaign_outlined,
                                title: l10n.profileMyListings,
                                onTap: () => _openAccount(
                                  context,
                                  auth,
                                  AppRoutes.myAds,
                                ),
                              ),
                              _SettingsLink(
                                key: const Key('profile-row-favorites'),
                                icon: Icons.favorite_border_rounded,
                                title: l10n.favorites,
                                onTap: () => _openAccount(
                                  context,
                                  auth,
                                  AppRoutes.favorites,
                                ),
                              ),
                              _SettingsLink(
                                key: const Key('profile-row-following'),
                                icon: Icons.people_outline_rounded,
                                title: l10n.profileFollowing,
                                onTap: () => _openAccount(
                                  context,
                                  auth,
                                  AppRoutes.follows,
                                ),
                              ),
                              _SettingsLink(
                                key: const Key('profile-row-saved'),
                                icon: Icons.saved_search_rounded,
                                title: l10n.profileSavedSearches,
                                onTap: () => _openAccount(
                                  context,
                                  auth,
                                  AppRoutes.savedSearches,
                                ),
                              ),
                              _SettingsLink(
                                key: const Key('profile-row-edit'),
                                icon: Icons.edit_outlined,
                                title: l10n.profileEdit,
                                onTap: () => _openAccount(
                                  context,
                                  auth,
                                  AppRoutes.editProfile,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const _OwnedBusinessSettings(),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        l10n.settingsSectionNotifications,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AccountCard(
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(
                            children: [
                              _SettingsLink(
                                key: const Key('profile-row-notifications'),
                                icon: Icons.notifications_none_rounded,
                                title: l10n.menuNotifications,
                                badge: UnreadScope.of(context).notifications,
                                onTap: () => _openAccount(
                                  context,
                                  auth,
                                  AppRoutes.notifications,
                                ),
                              ),
                              _SettingsLink(
                                key: const Key(
                                  'profile-row-notification-settings',
                                ),
                                icon: Icons.tune_rounded,
                                title: l10n.menuNotificationSettings,
                                onTap: () => _openAccount(
                                  context,
                                  auth,
                                  AppRoutes.notificationSettings,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.settingsSectionPreferences,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AccountCard(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.translate_rounded),
                                const SizedBox(width: AppSpacing.md),
                                Text(
                                  l10n.language,
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            const LanguageSwitcher(),
                            const SizedBox(height: AppSpacing.lg),
                            Row(
                              children: [
                                const Icon(Icons.contrast_rounded),
                                const SizedBox(width: AppSpacing.md),
                                Text(
                                  l10n.appearance,
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            const ThemeSwitcher(),
                            if (!kIsWeb) ...[
                              const SizedBox(height: AppSpacing.md),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton.icon(
                                  key: const Key('rate-app'),
                                  onPressed: () {
                                    final readStoreId = AppScope.of(
                                      context,
                                    ).readAppStoreId;
                                    requestAppReview(readStoreId: readStoreId);
                                  },
                                  icon: const Icon(Icons.star_rounded),
                                  label: Text(l10n.rateApp),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const _AdminEntry(),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AdminEntry extends StatefulWidget {
  const _AdminEntry();

  @override
  State<_AdminEntry> createState() => _AdminEntryState();
}

class _AdminEntryState extends State<_AdminEntry> {
  Future<bool>? _admin;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _admin ??= AppScope.of(context).adminRepository.currentUserIsAdmin();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _admin,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        final l10n = context.l10n;
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: AccountCard(
            child: _SettingsLink(
              key: const Key('profile-row-admin'),
              icon: Icons.admin_panel_settings_outlined,
              title: l10n.adminDashboard,
              onTap: () => context.push(AppRoutes.admin),
            ),
          ),
        );
      },
    );
  }
}

class _OwnedBusinessSettings extends StatefulWidget {
  const _OwnedBusinessSettings();

  @override
  State<_OwnedBusinessSettings> createState() => _OwnedBusinessSettingsState();
}

class _OwnedBusinessSettingsState extends State<_OwnedBusinessSettings> {
  Future<List<CarBusiness>>? _load;
  StreamSubscription<void>? _updates;
  var _current = false;

  void _reload() {
    _load = AppScope.of(context).carBusinesses.owned();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    if (_load == null || (current && !_current)) {
      _reload();
    }
    _current = current;
    _updates ??= listenOwnedCarBusinesses(
      AppScope.of(context).carBusinesses,
      () {
        if (!mounted) return;
        setState(_reload);
      },
    );
  }

  @override
  void dispose() {
    _updates?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CarBusiness>>(
      future: _load,
      builder: (context, snapshot) {
        final businesses = snapshot.data ?? const <CarBusiness>[];
        final section = OwnedBusinessesSection(
          businesses: businesses,
          loading: snapshot.connectionState != ConnectionState.done,
          error: snapshot.hasError,
          buttonKeyPrefix: 'settings-business',
          onOpen: (business) => context.push(
            '${AppRoutes.carBusinessManage}?id=${business.id}',
          ),
        );
        if (snapshot.connectionState != ConnectionState.done ||
            snapshot.hasError ||
            businesses.isEmpty) {
          return section;
        }
        return AccountCard(child: section);
      },
    );
  }
}
