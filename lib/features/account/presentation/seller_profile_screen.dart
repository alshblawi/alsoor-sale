import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/admin/administrator_directory.dart';
import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/http_image.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../ads/presentation/widgets/ad_card.dart';
import '../../chats/domain/chat_models.dart';
import '../../stories/data/official_story_repository.dart';
import '../../../shared/widgets/user_number_line.dart';
import '../../stories/presentation/official_follower_count.dart';
import '../domain/account_failure.dart';
import '../domain/account_models.dart';
import '../domain/received_likes.dart';
import 'account_format.dart';
import 'admin_profile_phone.dart';
import 'account_messages.dart';
import 'menu_page.dart';

/// Public profile for a person or an approved company.
class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({
    super.key,
    required this.id,
    required this.company,
  });

  final String id;
  final bool company;

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  PublicProfile? _profile;
  int? _receivedLikes;
  String? _adminPhone;
  AccountFailure? _error;
  var _loading = true;
  var _busy = false;
  var _started = false;
  StreamSubscription<void>? _live;
  late final VoidCallback _likesChanged;

  @override
  void initState() {
    super.initState();
    _likesChanged = () {
      if (mounted) _reloadLikes();
    };
    ReceivedLikesSignal.tick.addListener(_likesChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reload();
    _live = AppScope.of(context).accountRepository
        .watchPublicSeller(id: widget.id, company: widget.company)
        .listen((_) {
          if (mounted && !_busy) _reload(silent: true);
        });
  }

  @override
  void dispose() {
    ReceivedLikesSignal.tick.removeListener(_likesChanged);
    _live?.cancel();
    super.dispose();
  }

  Future<void> _reload({bool silent = false}) async {
    final account = AppScope.of(context).accountRepository;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final profile = widget.company
          ? await account.fetchCompanyProfile(widget.id)
          : await account.fetchUserProfile(widget.id);
      final phone = widget.company ? null : await _adminPhoneFor(widget.id);
      final likes = await _readLikes();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _adminPhone = phone;
        _receivedLikes = likes;
        _error = null;
        _loading = false;
      });
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = AccountFailure.from(error);
        _loading = false;
      });
    }
  }

  Future<int?> _readLikes() async {
    try {
      return await AppScope.of(context).accountRepository.receivedLikeCount(
        profileId: widget.id,
        company: widget.company,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _reloadLikes() async {
    final likes = await _readLikes();
    if (!mounted || likes == null) return;
    setState(() => _receivedLikes = likes);
  }

  Future<String?> _adminPhoneFor(String userId) async {
    try {
      final admin = AppScope.of(context).adminRepository;
      if (await admin.currentUserIsAdmin() != true) return null;
      return admin.profilePhone(userId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _follow(PublicProfile profile) async {
    final auth = AppScope.of(context).authController;
    if (!auth.isSignedIn) {
      context.push(AppRoutes.signIn);
      return;
    }
    if (_busy) return;
    final me = auth.account?.id;
    if (!profile.isCompany && me == profile.id) return;
    if (profile.isCompany && me != null && me == profile.ownerId) return;
    final nextFollowing = !profile.isFollowing;
    final nextCount = profile.followerCount + (nextFollowing ? 1 : -1);
    setState(() {
      _busy = true;
      _profile = profile.copyWith(
        isFollowing: nextFollowing,
        followerCount: nextCount < 0 ? 0 : nextCount,
      );
    });
    try {
      await AppScope.of(context).accountRepository.setFollowing(
        userId: profile.isCompany ? null : profile.id,
        companyId: profile.isCompany ? profile.id : null,
        following: nextFollowing,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _profile = profile);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.sellerFollowFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chat(PublicProfile profile) async {
    final auth = AppScope.of(context).authController;
    if (!auth.isSignedIn) {
      context.push(AppRoutes.signIn);
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final id = await AppScope.of(context).chatRepository.startDirectChat(
        userId: profile.isCompany ? null : profile.id,
        companyId: profile.isCompany ? profile.id : null,
      );
      if (!mounted) return;
      context.push(AppRoutes.conversationPath(id));
    } catch (error) {
      if (!mounted) return;
      final failure = error is ChatFailure ? error : ChatFailure('$error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failure.unavailable
                ? context.l10n.listingChatUnavailable
                : context.l10n.listingChatFailed,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = _profile;
    return MenuPage(
      title: l10n.listingSeller,
      body: _loading && profile == null
          ? const Center(child: CircularProgressIndicator())
          : profile == null
          ? EmptyState(
              icon: Icons.person_off_outlined,
              title: l10n.sellerUnavailable,
              message: accountFailureMessage(
                l10n,
                _error ?? const AccountFailure(AccountFailureKind.notFound),
              ),
              actionLabel: l10n.authRetry,
              onAction: _reload,
            )
          : _ProfileBody(
              profile: profile,
              receivedLikes: _receivedLikes,
              adminPhone: _adminPhone,
              busy: _busy,
              onFollow: () => _follow(profile),
              onChat: () => _chat(profile),
            ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({
    required this.profile,
    required this.receivedLikes,
    required this.adminPhone,
    required this.busy,
    required this.onFollow,
    required this.onChat,
  });

  final PublicProfile profile;
  final int? receivedLikes;
  final String? adminPhone;
  final bool busy;
  final VoidCallback onFollow;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final auth = AppScope.of(context).authController;
    final language = Localizations.localeOf(context).languageCode;
    final name = profile.label(language);
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final mine = auth.isSignedIn && auth.account?.id == profile.id;
        final ownCompany =
            profile.isCompany &&
            auth.isSignedIn &&
            auth.account?.id == profile.ownerId;
        final showActions = !mine && !ownCompany;
        final wide = MediaQuery.sizeOf(context).width >= Breakpoints.medium;
        final avatar = httpAvatar(profile.avatarUrl);
        return ListView(
          padding: wide
              ? context.contentPadding.copyWith(
                  top: AppSpacing.lg,
                  bottom: AppSpacing.xxxl,
                )
              : const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                CircleAvatar(
                  key: const Key('seller-avatar'),
                  radius: 40,
                  backgroundImage: avatar,
                  child: avatar == null
                      ? Icon(
                          profile.isCompany
                              ? Icons.storefront_outlined
                              : Icons.person_outline,
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          name.isEmpty ? l10n.sellerUnavailable : name,
                          key: const Key('seller-name'),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (OfficialIdentity.isOfficialUser(profile.id) ||
                OfficialIdentity.isOfficialUser(profile.ownerId)) ...[
              const OfficialRoleLabel(),
            ],
            _FollowerLine(profile: profile),
            if (receivedLikes != null) ...[
              const SizedBox(height: 2),
              Text(
                '${context.l10n.profileLikes} $receivedLikes',
                key: const Key('seller-received-likes'),
                style: theme.textTheme.titleMedium,
              ),
            ],
            if (profile.bio.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(profile.bio, style: theme.textTheme.bodyLarge),
            ],
            if (profile.isCompany &&
                (profile.licenseNumber?.isNotEmpty ?? false)) ...[
              const SizedBox(height: AppSpacing.sm),
              CommercialLicenseLine(number: profile.licenseNumber!),
            ],
            if (profile.userNumber != null &&
                !OfficialIdentity.isOfficialUser(profile.id) &&
                !OfficialIdentity.isOfficialUser(profile.ownerId) &&
                !AdministratorDirectory.isAdministrator(profile.id) &&
                !AdministratorDirectory.isAdministrator(profile.ownerId)) ...[
              const SizedBox(height: AppSpacing.sm),
              UserNumberLine(
                number: profile.userNumber!,
                lineKey: const Key('seller-user-number'),
              ),
            ],
            AdminProfilePhoneLine(phone: adminPhone),
            if (profile.isCompany) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                [
                      Localizations.localeOf(context).languageCode == 'ar'
                          ? (profile.countryNameAr ?? profile.countryName)
                          : (profile.countryName ?? profile.countryNameAr),
                      profile.phone,
                      profile.website,
                    ]
                    .whereType<String>()
                    .where((part) => part.isNotEmpty)
                    .join('\n'),
                key: const Key('company-contact'),
              ),
            ],
            if (showActions) ...[
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  FilledButton(
                    key: const Key('seller-follow'),
                    onPressed: busy ? null : onFollow,
                    child: Text(
                      profile.isFollowing
                          ? l10n.sellerUnfollow
                          : l10n.sellerFollow,
                    ),
                  ),
                  FilledButton.tonalIcon(
                    key: const Key('seller-chat'),
                    onPressed: busy ? null : onChat,
                    icon: const Icon(Icons.forum_outlined),
                    label: Text(l10n.listingChat),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            Text(l10n.sellerListings, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (profile.listings.isEmpty)
              Text(l10n.sellerListingsEmpty, style: theme.textTheme.bodyMedium)
            else
              for (final listing in profile.listings)
                ListTile(
                  key: Key('seller-listing-${listing.id}'),
                  contentPadding: EdgeInsets.zero,
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatKwd(context, listing.price),
                        style: listingCardPriceStyle(
                          theme,
                          dark: theme.brightness == Brightness.dark,
                        ),
                      ),
                      Text(listing.title, style: listingCardTitleStyle(theme)),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.listingPath(listing.id)),
                ),
          ],
        );
      },
    );
  }
}

class _FollowerLine extends StatelessWidget {
  const _FollowerLine({required this.profile});

  final PublicProfile profile;

  @override
  Widget build(BuildContext context) {
    final official =
        OfficialIdentity.isOfficialUser(profile.id) ||
        OfficialIdentity.isOfficialUser(profile.ownerId);
    final admin = AdministratorDirectory.isAdministrator(
      AppScope.of(context).authController.profile?.id,
    );
    final style = Theme.of(context).textTheme.titleMedium;
    if (official && !admin) return const SizedBox.shrink();
    if (official) {
      return Row(
        children: [
          Text(context.l10n.profileFollowers, style: style),
          const SizedBox(width: 6),
          OfficialFollowerCount(subjectId: profile.id, style: style),
        ],
      );
    }
    return Text(
      context.l10n.sellerFollowers(profile.followerCount),
      key: const Key('seller-followers'),
      style: style,
    );
  }
}
