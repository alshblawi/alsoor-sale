import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_format.dart';
import '../../account/presentation/admin_profile_phone.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/menu_page.dart';
import '../../ads/domain/relative_time.dart';
import '../data/admin_repository.dart';

/// Administrator view of the account that matches one user number.
class AdminUserDetailScreen extends StatefulWidget {
  const AdminUserDetailScreen({super.key, required this.number});

  final String number;

  @override
  State<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen> {
  static const _pageSize = 20;

  AdminUserAccount? _account;
  String? _profilePhone;
  final _listings = <AdminUserListing>[];
  int _listingTotal = 0;
  AccountFailure? _error;
  var _loading = true;
  var _loadingMore = false;
  var _denied = false;
  var _missing = false;
  var _started = false;

  AdminRepository get _admin => AppScope.of(context).adminRepository;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _denied = false;
      _missing = false;
      _profilePhone = null;
    });
    try {
      final allowed = await _admin.currentUserIsAdmin();
      if (!mounted) return;
      if (!allowed) {
        setState(() => _denied = true);
        return;
      }
      final account = await _admin.lookupUserByNumber(widget.number);
      if (!mounted) return;
      if (account == null) {
        setState(() => _missing = true);
        return;
      }
      final page = await _admin.userListings(
        userId: account.id,
        userNumber: account.userNumber,
        limit: _pageSize,
        offset: 0,
      );
      final phone = await _admin.profilePhone(account.id);
      if (!mounted) return;
      setState(() {
        _account = account;
        _profilePhone = phone;
        _listingTotal = page.total;
        _listings
          ..clear()
          ..addAll(page.listings);
      });
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _more() async {
    final account = _account;
    if (account == null || _loadingMore || _listings.length >= _listingTotal) {
      return;
    }
    setState(() => _loadingMore = true);
    try {
      final page = await _admin.userListings(
        userId: account.id,
        userNumber: account.userNumber,
        limit: _pageSize,
        offset: _listings.length,
      );
      if (!mounted) return;
      setState(() {
        _listingTotal = page.total;
        _listings.addAll(page.listings);
      });
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final account = _account;
    return MenuPage(
      title: l10n.userIdLabel,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                key: Key('admin-user-detail-loading'),
              ),
            )
          : _denied
          ? Center(child: Text(l10n.adminDenied))
          : _missing
          ? Center(child: Text(l10n.adminUserNotFound))
          : account == null
          ? _Failure(error: _error, onRetry: _load)
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              children: [
                _AccountCard(
                  account: account,
                  profilePhone: _profilePhone,
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    accountFailureMessage(l10n, _error!),
                    style: TextStyle(color: context.palette.error),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.adminListings,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_listings.isEmpty)
                  Text(l10n.adminUserListingsEmpty)
                else
                  for (final listing in _listings) ...[
                    _ListingTile(
                      listing: listing,
                      onOpen: () =>
                          context.push(AppRoutes.listingPath(listing.id)),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                if (_listings.length < _listingTotal)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _loadingMore
                        ? const Padding(
                            padding: EdgeInsets.all(AppSpacing.md),
                            child: CircularProgressIndicator(),
                          )
                        : TextButton(
                            key: const Key('admin-user-listings-more'),
                            onPressed: _more,
                            child: Text(l10n.adminLoadMore),
                          ),
                  ),
              ],
            ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.error, required this.onRetry});

  final AccountFailure? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              error == null
                  ? l10n.menuAccountUnknown
                  : accountFailureMessage(l10n, error!),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              key: const Key('admin-user-detail-retry'),
              onPressed: onRetry,
              child: Text(l10n.authRetry),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.profilePhone,
  });

  final AdminUserAccount account;
  final String? profilePhone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final theme = Theme.of(context);
    final name = account.name.isEmpty ? l10n.userIdLabel : account.name;
    final created = account.createdAt;
    return Container(
      key: Key('admin-user-account-${account.id}'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.silver100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundImage: account.avatarUrl == null
                    ? null
                    : NetworkImage(account.avatarUrl!),
                child: account.avatarUrl == null
                    ? Text(name.characters.first.toUpperCase())
                    : null,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            key: const Key('admin-user-account-name'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${l10n.userIdLabel} ${account.userNumber}',
                      key: const Key('admin-user-account-number'),
                    ),
                    AdminProfilePhoneLine(phone: profilePhone),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            account.accountType == 'company'
                ? l10n.accountCompany
                : l10n.accountIndividual,
          ),
          Text(_status(l10n, account.status)),
          if (created != null)
            Text('${l10n.adminAccountCreated} ${formatWhen(context, created)}'),
          Text('${l10n.adminListings} ${account.listingCount}'),
        ],
      ),
    );
  }

  String _status(AppLocalizations l10n, String status) {
    return switch (status) {
      'suspended' => l10n.adminStatusSuspended,
      'banned' => l10n.adminStatusBanned,
      _ => l10n.adminStatusActive,
    };
  }
}

class _ListingTile extends StatelessWidget {
  const _ListingTile({required this.listing, required this.onOpen});

  final AdminUserListing listing;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final published = listing.publishedAt;
    return Material(
      color: palette.surface,
      borderRadius: AppRadii.lgAll,
      child: InkWell(
        key: Key('admin-user-listing-${listing.id}'),
        borderRadius: AppRadii.lgAll,
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: AppRadii.lgAll,
            border: Border.all(color: palette.silver100),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: AppRadii.mdAll,
                child: listing.imageUrl == null
                    ? Container(
                        width: 64,
                        height: 64,
                        color: palette.silver100,
                        child: Icon(
                          Icons.image_outlined,
                          color: palette.textSecondary,
                        ),
                      )
                    : Image.network(
                        listing.imageUrl!,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 64,
                          height: 64,
                          color: palette.silver100,
                        ),
                      ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (listing.listingNumber != null)
                      Text(
                        listingNumberLabel(
                          listing.listingNumber!,
                          Localizations.localeOf(context).languageCode,
                        ),
                      ),
                    Text(formatKwd(context, listing.priceKwd)),
                    Text(
                      [
                        if (published != null) formatWhen(context, published),
                        listingStatusLabel(l10n, listing.status),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
