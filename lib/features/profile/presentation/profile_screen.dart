import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/admin/administrator_directory.dart';
import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/http_image.dart';
import '../../../shared/widgets/user_number_line.dart';
import '../../car_businesses/presentation/owned_businesses_section.dart';
import '../../../shared/widgets/instagram_link.dart';
import '../../account/presentation/tiktok_contact.dart';
import '../../account/presentation/whatsapp_contact.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_failure.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/domain/signup_verification.dart';
import '../../car_businesses/data/car_business_repository.dart';
import '../../car_businesses/domain/car_business.dart';
import '../../account/presentation/delete_account_dialog.dart';
import '../../auth/presentation/auth_messages.dart';
import '../../auth/presentation/phone_auth_screen.dart' show phoneAuthEnabled;
import '../../stories/data/official_story_repository.dart';
import '../../stories/presentation/official_follower_count.dart';
import 'verify_account_button.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _scroll = ScrollController();
  AuthController? _auth;
  String? _listingUser;
  Future<int?>? _listingCount;
  Future<bool?>? _role;
  String? _roleUser;
  bool? _knownAdmin;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AppScope.of(context).authController;
    if (!identical(_auth, auth)) {
      _auth?.removeListener(_onAuth);
      _auth = auth..addListener(_onAuth);
      _listingUser = null;
      _listingCount = null;
      _role = null;
      _roleUser = null;
      _syncCount();
    }
    _ensureRole();
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuth);
    _scroll.dispose();
    super.dispose();
  }

  void _onAuth() {
    if (!mounted) return;
    final phase = WidgetsBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyAuth();
      });
      return;
    }
    _applyAuth();
  }

  void _applyAuth() {
    if (!mounted) return;
    final id = _auth != null && _auth!.isSignedIn ? _auth!.account?.id : null;
    if (id != _roleUser) {
      _role = null;
      _roleUser = null;
      _knownAdmin = null;
    }
    setState(_syncCount);
  }

  void _syncCount() {
    final auth = _auth;
    final id = auth != null && auth.isSignedIn ? auth.account?.id : null;
    if (id == _listingUser) return;
    _listingUser = id;
    _listingCount = id == null ? null : _loadCount();
  }

  Future<int?> _loadCount() async {
    try {
      return await AppScope.of(context).accountRepository.countMyListings();
    } catch (_) {
      return null;
    }
  }

  void _ensureRole({bool force = false}) {
    final auth = _auth;
    final id = auth != null && auth.isSignedIn ? auth.account?.id : null;
    if (!force && _role != null && id == _roleUser) return;
    if (id != _roleUser) _knownAdmin = null;
    _roleUser = id;
    if (id == null) {
      _knownAdmin = false;
      _role = Future<bool?>.value(false);
      return;
    }
    final next = AppScope.of(context).adminRepository.adminRole();
    _role = next.then((value) {
      if (value == true || value == false) _knownAdmin = value;
      if (value == null && _knownAdmin == true) return true;
      return value;
    });
  }

  Widget _profileForRole({
    required AuthController auth,
    required bool administrator,
  }) {
    if (administrator) return const _AdminProfileNav();
    return _MemberProfile(auth: auth, listingCount: _listingCount);
  }

  Future<void> _refresh() async {
    final auth = _auth;
    if (auth == null) return;
    await auth.refreshProfile();
    if (!mounted) return;
    setState(() {
      if (auth.isSignedIn) {
        _listingCount = _loadCount();
      }
      _ensureRole(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = _auth;
    if (auth == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: AppBackButton(),
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: SafeArea(
                top: false,
                bottom: false,
                child: SingleChildScrollView(
                  controller: _scroll,
                  physics: pageRefreshPhysics,
                  padding: context.contentPadding.copyWith(
                    top: AppSpacing.md,
                    // extendBody liquid glass: keep actions above the bar.
                    bottom:
                        MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
                  ),
                  child: MaxWidthBox(
                    maxWidth: 640,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.profileTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        auth.isSignedIn
                            ? _AccountCard(auth: auth, administrator: _role)
                            : const _GuestCard(),
                        if (!auth.isSignedIn) ...[
                          const SizedBox(height: AppSpacing.md),
                          _Group(
                            children: [
                              _ProfileRow(
                                key: const Key('profile-row-recent'),
                                icon: Icons.history_rounded,
                                title: l10n.recentlyViewed,
                                onTap: () =>
                                    context.push(AppRoutes.recentlyViewed),
                              ),
                              const InstagramLink(expand: true),
                              const AlsoorWhatsAppLink(),
                              const AlsoorTikTokLink(),
                              _ProfileRow(
                                key: const Key('profile-row-preferences'),
                                icon: Icons.tune_rounded,
                                title: l10n.settingsSectionPreferences,
                                onTap: () =>
                                    context.push(AppRoutes.menuSettings),
                              ),
                            ],
                          ),
                        ] else
                          FutureBuilder<bool?>(
                            future: _role,
                            builder: (context, snapshot) {
                              final waiting =
                                  snapshot.connectionState !=
                                  ConnectionState.done;
                              final remembered =
                                  _knownAdmin == true ||
                                  AdministratorDirectory.isAdministrator(
                                    auth.account?.id ?? auth.profile?.id,
                                  );
                              if (waiting) {
                                return _profileForRole(
                                  auth: auth,
                                  administrator: remembered,
                                );
                              }
                              if (snapshot.data == null &&
                                  _knownAdmin != true) {
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    top: AppSpacing.md,
                                  ),
                                  child: TextButton(
                                    key: const Key('profile-role-retry'),
                                    onPressed: () => setState(
                                      () => _ensureRole(force: true),
                                    ),
                                    child: Text(l10n.authRetry),
                                  ),
                                );
                              }
                              return _profileForRole(
                                auth: auth,
                                administrator:
                                    snapshot.data == true ||
                                    _knownAdmin == true,
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberProfile extends StatelessWidget {
  const _MemberProfile({required this.auth, required this.listingCount});

  final AuthController auth;
  final Future<int?>? listingCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = auth.profile;
    return Column(
      children: [
        if (profile != null) ...[
          const SizedBox(height: AppSpacing.md),
          _StatsCard(profile: profile, listingCount: listingCount),
        ],
        const SizedBox(height: AppSpacing.md),
        _Group(
          children: [
            _ProfileRow(
              key: const Key('profile-row-recent'),
              icon: Icons.history_rounded,
              iconColor: const Color(0xFF5B6CFF),
              title: l10n.recentlyViewed,
              onTap: () => context.push(AppRoutes.recentlyViewed),
            ),
            const InstagramLink(expand: true),
            const AlsoorWhatsAppLink(),
            const AlsoorTikTokLink(),
            _ProfileRow(
              key: const Key('profile-row-blocked'),
              icon: Icons.person_off_rounded,
              iconColor: const Color(0xFFE53935),
              title: l10n.blockedUsers,
              onTap: () => context.push(AppRoutes.blockedUsers),
            ),
            _ProfileRow(
              key: const Key('profile-row-settings'),
              icon: Icons.manage_accounts_rounded,
              iconColor: const Color(0xFF607D8B),
              title: l10n.profileAccountSettings,
              onTap: () => context.push(AppRoutes.menuSettings),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SignOutButton(auth: auth),
        const SizedBox(height: AppSpacing.sm),
        _DeleteAccountButton(auth: auth),
      ],
    );
  }
}

class _AdminProfileNav extends StatelessWidget {
  const _AdminProfileNav();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = AppScope.of(context).authController;
    return Column(
      children: [
        _Group(
          children: [
            _ProfileRow(
              key: const Key('profile-row-settings'),
              icon: Icons.manage_accounts_rounded,
              iconColor: const Color(0xFF607D8B),
              title: l10n.profileAccountSettings,
              onTap: () => context.push(AppRoutes.menuSettings),
            ),
            _ProfileRow(
              key: const Key('profile-row-notifications'),
              icon: Icons.notifications_none_rounded,
              title: l10n.menuNotifications,
              onTap: () => context.push(AppRoutes.notifications),
            ),
            _ProfileRow(
              key: const Key('profile-row-notification-settings'),
              icon: Icons.tune_rounded,
              title: l10n.menuNotificationSettings,
              onTap: () => context.push(AppRoutes.notificationSettings),
            ),
            _ProfileRow(
              key: const Key('profile-row-admin'),
              icon: Icons.admin_panel_settings_outlined,
              title: l10n.adminDashboard,
              onTap: () => context.push(AppRoutes.admin),
            ),
            _ProfileRow(
              key: const Key('profile-row-stores'),
              icon: Icons.storefront_outlined,
              title: l10n.storeAdminTitle,
              onTap: () => context.push(AppRoutes.adminSection('stores')),
            ),
            _ProfileRow(
              key: const Key('profile-row-agencies'),
              icon: Icons.directions_car_outlined,
              title: Localizations.localeOf(context).languageCode == 'en'
                  ? 'Official Car Agencies'
                  : 'وكالات السيارات',
              onTap: () => context.push(AppRoutes.adminSection('car-businesses')),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const _Group(
          children: [
            InstagramLink(expand: true),
            AlsoorWhatsAppLink(),
            AlsoorTikTokLink(),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SignOutButton(auth: auth),
      ],
    );
  }
}

class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final palette = context.palette;
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.profileGuest, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.profileGuestSubtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('profile-create-account'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    minimumSize: const Size(0, 50),
                  ),
                  onPressed: () => context.push(AppRoutes.register),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.profileGuestCreateAccount,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: FilledButton(
                  key: const Key('profile-sign-in'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    minimumSize: const Size(0, 50),
                  ),
                  onPressed: () => context.push(AppRoutes.signIn),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.profileGuestSignIn,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shows [child] only after the server says this account is not an administrator.
class _OwnedBusinessLinks extends StatefulWidget {
  @override
  State<_OwnedBusinessLinks> createState() => _OwnedBusinessLinksState();
}

class _OwnedBusinessLinksState extends State<_OwnedBusinessLinks> {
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
        return OwnedBusinessesSection(
          businesses: snapshot.data ?? const <CarBusiness>[],
          loading: snapshot.connectionState != ConnectionState.done,
          error: snapshot.hasError,
          buttonKeyPrefix: 'profile-business',
          onOpen: (business) => context.push(
            '${AppRoutes.carBusinessManage}?id=${business.id}',
          ),
        );
      },
    );
  }
}

class _RoleGate extends StatelessWidget {
  const _RoleGate({
    required this.role,
    required this.child,
    this.profile,
    this.companyOnly = false,
  });

  final Future<bool?>? role;
  final UserProfile? profile;
  final Widget child;
  final bool companyOnly;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool?>(
      future: role,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done ||
            snapshot.data != false) {
          return const SizedBox.shrink();
        }
        if (companyOnly && profile?.accountType != 'company') {
          return const SizedBox.shrink();
        }
        return child;
      },
    );
  }
}

class _AccountCard extends StatefulWidget {
  const _AccountCard({required this.auth, required this.administrator});

  final AuthController auth;
  final Future<bool?>? administrator;

  @override
  State<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<_AccountCard> {
  var _busy = false;
  AuthFailure? _error;
  String? _license;
  var _licenseStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_licenseStarted || widget.auth.profile?.accountType != 'company') {
      return;
    }
    _licenseStarted = true;
    AppScope.of(context).verificationRepository.registeredLicenseNumber().then((
      value,
    ) {
      if (mounted && value != null && value.isNotEmpty) {
        setState(() => _license = value);
      }
    }, onError: (_, _) {});
  }

  Future<void> _resend() async {
    final email = widget.auth.account?.email;
    if (email == null || email.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.resendSignupConfirmation(email: email);
      final preferences = await SharedPreferences.getInstance();
      await SignupVerificationStore.noteResend(preferences, email);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit() async {
    final saved = await context.push<bool>(AppRoutes.editProfile);
    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.profileEditSaved)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final palette = context.palette;
    final auth = widget.auth;
    final account = auth.account;
    final profile = auth.profile;
    final name = _displayName(l10n);

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Avatar(name: name, imageUrl: profile?.avatarUrl),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            style: theme.textTheme.titleLarge,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (profile?.username != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '@${profile!.username}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                    if (profile != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      if (OfficialIdentity.isOfficialUser(profile.id))
                        const OfficialRoleLabel()
                      else if (profile.accountType == 'company')
                        Text(
                          l10n.accountCompany,
                          key: const Key('profile-account-type'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                    ],
                    if (account?.email != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        account!.email!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                    if (profile?.userNumber != null &&
                        !OfficialIdentity.isOfficialUser(profile!.id) &&
                        !AdministratorDirectory.isAdministrator(profile.id))
                      UserNumberLine(number: profile.userNumber!),
                    if (_license != null)
                      CommercialLicenseLine(number: _license!),
                  ],
                ),
              ),
            ],
          ),
          if (profile != null && profile.bio.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              profile.bio,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (profile?.isRestricted == true) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.authAccountRestrictedMessage,
              style: theme.textTheme.bodyMedium?.copyWith(color: palette.error),
            ),
          ],
          if (auth.profileMissing) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.authProfileUnavailable,
              style: theme.textTheme.bodyMedium,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: auth.refreshProfile,
                child: Text(l10n.authRetry),
              ),
            ),
          ],
          if (account?.emailConfirmed == false &&
              (account?.email?.isNotEmpty ?? false)) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _busy ? null : _resend,
                child: Text(l10n.authResendEmail),
              ),
            ),
          ],
          if (_error != null) ...[
            Text(
              l10n.authFailureMessage(_error!),
              style: theme.textTheme.bodyMedium?.copyWith(color: palette.error),
            ),
          ],
          if (phoneAuthEnabled && account != null && !account.phoneConfirmed)
            TextButton(
              onPressed: () => context.push('${AppRoutes.phoneAuth}?mode=link'),
              child: Text(Localizations.localeOf(context).languageCode == 'ar'
                  ? 'ربط رقم الهاتف'
                  : 'Link a phone number'),
            ),
          if (profile != null) ...[
            const SizedBox(height: AppSpacing.md),
            GlassProfileButton(
              buttonKey: const Key('profile-edit'),
              label: l10n.profileEdit,
              onPressed: _edit,
              icon: Icon(
                Icons.edit_outlined,
                size: GlassProfileButton.iconSize,
                color: palette.textPrimary,
              ),
            ),
            _OwnedBusinessLinks(),
            _RoleGate(
              role: widget.administrator,
              profile: profile,
              companyOnly: true,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextButton(
                      key: const Key('profile-company'),
                      onPressed: () => context.push(AppRoutes.companySetup),
                      child: Text(l10n.companySetupTitle),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _displayName(AppLocalizations l10n) {
    final profileName = widget.auth.profile?.displayName;
    if (profileName != null && profileName.isNotEmpty) return profileName;
    final metadataName = widget.auth.account?.displayName;
    if (metadataName != null && metadataName.isNotEmpty) return metadataName;
    final email = widget.auth.account?.email;
    if (email != null && email.isNotEmpty) return email;
    return l10n.profileGuest;
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.imageUrl});

  final String name;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final trimmed = name.trim();
    final initial = trimmed.isEmpty
        ? '?'
        : trimmed.characters.first.toUpperCase();
    final fallback = ColoredBox(
      color: palette.silver50,
      child: Center(
        child: Text(initial, style: Theme.of(context).textTheme.titleLarge),
      ),
    );
    final url = httpImageUrl(imageUrl);
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: palette.silver100),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? fallback
          : Image.network(
              url,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.profile, required this.listingCount});

  final UserProfile profile;
  final Future<int?>? listingCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final official = OfficialIdentity.isOfficialUser(profile.id);
    final viewerIsAdmin = AdministratorDirectory.isAdministrator(
      AppScope.of(context).authController.profile?.id,
    );
    final hideFollowers = official && !viewerIsAdmin;
    final countStyle = Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    return _SurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: IntrinsicHeight(
        child: Row(
          key: const Key('profile-stats'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Stat(
                key: const Key('profile-stat-listings'),
                label: l10n.profileMyListings,
                onTap: () => context.push(AppRoutes.myAds),
                value: FutureBuilder<int?>(
                  future: listingCount,
                  builder: (context, snapshot) {
                    final waiting =
                        snapshot.connectionState != ConnectionState.done;
                    final count = snapshot.data;
                    return Text(
                      waiting
                          ? '…'
                          : count == null
                          ? '—'
                          : '$count',
                      key: const Key('profile-listing-count'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    );
                  },
                ),
              ),
            ),
            if (!hideFollowers) ...[
              _StatDivider(),
              Expanded(
                child: _Stat(
                  key: const Key('profile-stat-followers'),
                  label: l10n.profileFollowers,
                  onTap: () => context.push(AppRoutes.follows),
                  value: official
                      ? OfficialFollowerCount(
                          subjectId: profile.id,
                          style: countStyle,
                        )
                      : Text(
                          '${profile.followerCount}',
                          key: const Key('profile-follower-count'),
                          style: countStyle,
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 1,
      child: ColoredBox(color: context.palette.hairline),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
  });

  final String label;
  final Widget value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(color: context.palette.textSecondary);
    final column = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        value,
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: labelStyle,
        ),
      ],
    );
    if (onTap == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: column,
      );
    }
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: column,
      ),
    );
  }
}

class _DeleteAccountButton extends StatelessWidget {
  const _DeleteAccountButton({required this.auth});

  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        key: const Key('menu-delete-account'),
        onPressed: () => confirmDeleteAccount(context, auth),
        icon: Icon(
          Icons.person_remove_outlined,
          size: 18,
          color: palette.error,
        ),
        label: Text(l10n.accountDelete),
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.error,
          backgroundColor: Colors.transparent,
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 14,
          ),
          side: BorderSide(color: palette.error.withValues(alpha: 0.45)),
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
        ),
      ),
    );
  }
}

class _SignOutButton extends StatefulWidget {
  const _SignOutButton({required this.auth});

  final AuthController auth;

  @override
  State<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends State<_SignOutButton> {
  var _busy = false;
  AuthFailure? _error;

  Future<void> _signOut() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.authSignOutTitle),
        content: Text(l10n.authSignOutMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.authCancel),
          ),
          FilledButton(
            key: const Key('confirm-sign-out'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.authSignOut),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.signOut();
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Column(
      children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              l10n.authFailureMessage(_error!),
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: palette.error),
            ),
          ),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const Key('sign-out-button'),
            onPressed: _busy ? null : _signOut,
            icon: Icon(Icons.logout_rounded, size: 18, color: palette.error),
            label: Text(l10n.authSignOut),
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.error,
              backgroundColor: Colors.transparent,
              minimumSize: const Size.fromHeight(48),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 14,
              ),
              side: BorderSide(color: palette.error.withValues(alpha: 0.45)),
              shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
            ),
          ),
        ),
      ],
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: padding ?? const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.silver100),
        boxShadow: AppShadows.subtle,
      ),
      child: child,
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.silver100),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var index = 0; index < children.length; index++) ...[
              children[index],
              if (index != children.length - 1)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 52),
                  child: Divider(
                    height: 1,
                    thickness: 0.5,
                    color: palette.hairline,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final Color? iconColor;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ListTile(
      visualDensity: VisualDensity.compact,
      leading: Icon(icon, size: 22, color: iconColor),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Icon(
        rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
        color: context.palette.silver300,
      ),
      onTap: onTap,
    );
  }
}
