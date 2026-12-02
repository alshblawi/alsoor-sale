import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../add_ad/presentation/listing_messages.dart';
import '../../ads/data/public_listing.dart';
import '../../ads/domain/ad.dart';
import '../../ads/presentation/widgets/ad_card.dart';
import '../../categories/domain/ad_category.dart';
import '../../home/application/recommended_rotation.dart';
import '../../listings/data/pin_purchase.dart';
import '../../listings/domain/listing_failure.dart';
import '../../listings/domain/pin_offer.dart';
import '../../listings/presentation/pin_offer_screen.dart';
import '../domain/account_models.dart';
import 'account_format.dart';
import 'account_messages.dart';
import 'account_query.dart';
import 'menu_page.dart';

/// Asks before an advertisement is deleted. Returns true only on confirm.
Future<bool> confirmDeleteAdvertisement(BuildContext context) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const Key('delete-advertisement-dialog'),
      title: Text(l10n.myAdsDeleteTitle),
      content: Text(l10n.myAdsDeleteBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.myAdsCancel),
        ),
        FilledButton(
          key: const Key('delete-advertisement-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.myAdsDeleteConfirm),
        ),
      ],
    ),
  );
  return confirmed == true;
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final refresh = AppScope.of(context).listingsRefresh;
    return SignedInGate(
      title: l10n.favorites,
      message: l10n.menuAuthFavorites,
      icon: Icons.favorite_border_rounded,
      child: ListenableBuilder(
        listenable: refresh,
        builder: (context, _) {
          return AccountQuery<List<FavoriteItem>>(
            reloadToken: refresh.generation,
            load: () => AppScope.of(context).accountRepository.fetchFavorites(),
            builder: (context, items, reload) {
              return _RefreshList(
                onRefresh: reload,
                empty: items.isEmpty,
                emptyIcon: Icons.favorite_border_rounded,
                emptyTitle: l10n.menuFavoritesEmptyTitle,
                emptyMessage: l10n.menuFavoritesEmptyMessage,
                children: [for (final item in items) _FavoriteCard(item: item)],
              );
            },
          );
        },
      ),
    );
  }
}

class MyAdsScreen extends StatefulWidget {
  const MyAdsScreen({super.key});

  @override
  State<MyAdsScreen> createState() => _MyAdsScreenState();
}

class _MyAdsScreenState extends State<MyAdsScreen> {
  var _announced = false;
  String? _busyId;
  var _confirmingSold = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_announced) return;
    final refresh = AppScope.of(context).listingsRefresh;
    if (!refresh.takeAnnouncement()) return;
    _announced = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.addAdPublished)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final refresh = AppScope.of(context).listingsRefresh;
    return SignedInGate(
      title: l10n.myAds,
      message: l10n.menuAuthMyAds,
      icon: Icons.campaign_outlined,
      child: ListenableBuilder(
        listenable: refresh,
        builder: (context, _) {
          return AccountQuery<List<OwnedListing>>(
            reloadToken: refresh.generation,
            load: () =>
                AppScope.of(context).accountRepository.fetchMyListings(),
            builder: (context, items, reload) {
              final now = DateTime.now();
              final active = [
                for (final item in items)
                  if ((item.status == 'active' || item.status == 'reserved') &&
                      !item.expiredAt(now))
                    item,
              ];
              final expired = [
                for (final item in items)
                  if (item.expiredAt(now)) item,
              ];
              final drafts = [
                for (final item in items)
                  if (item.isDraft) item,
              ];
              final other = [
                for (final item in items)
                  if (!item.isDraft &&
                      !item.expiredAt(now) &&
                      item.status != 'active' &&
                      item.status != 'reserved')
                    item,
              ];
              return _RefreshList(
                onRefresh: reload,
                empty: items.isEmpty,
                emptyIcon: Icons.campaign_outlined,
                emptyTitle: l10n.menuMyAdsEmptyTitle,
                emptyMessage: l10n.menuMyAdsEmptyMessage,
                children: [
                  for (final section in [
                    (l10n.myAdsSectionActive, active),
                    (l10n.myAdsSectionExpired, expired),
                    (l10n.myAdsSectionDrafts, drafts),
                    (l10n.myAdsSectionOther, other),
                  ])
                    if (section.$2.isNotEmpty) ...[
                      _SectionTitle(section.$1),
                      for (final item in section.$2)
                        _ManagedAd(
                          item: item,
                          language: language,
                          busy: _busyId == item.id,
                          onOpen: item.canOpenAt(now)
                              ? () =>
                                    context.push(AppRoutes.listingPath(item.id))
                              : null,
                          onEdit: item.canEdit
                              ? () async {
                                  await context.push(
                                    AppRoutes.editAdPath(item.id),
                                  );
                                  await reload();
                                }
                              : null,
                          onDelete: () => _delete(item, reload),
                          onRepublish: item.canRepublishAt(now)
                              ? () => _renew(item, reload)
                              : null,
                          onPublish: item.canPublishDraft
                              ? () => _publish(item, reload)
                              : null,
                          onPin:
                              (item.status == 'active' ||
                                      item.status == 'reserved') &&
                                  !item.expiredAt(now)
                              ? () => _pinExisting(item, reload)
                              : null,
                          onMarkSold: item.canMarkSoldAt(now)
                              ? () => _markSold(item, reload)
                              : null,
                        ),
                    ],
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _run(
    OwnedListing item,
    Future<void> Function() reload,
    Future<void> Function() action,
    String message,
  ) async {
    if (_busyId != null) return;
    setState(() => _busyId = item.id);
    try {
      await action();
      if (!mounted) return;
      AppScope.of(context).listingsRefresh.changed();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      await reload();
    } on PinPurchaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pinPurchaseMessage(context.l10n, error.outcome)),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final failure = ListingFailure.from(error);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.listingFailureMessage(failure))),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(
    OwnedListing item,
    Future<void> Function() reload,
  ) async {
    final l10n = context.l10n;
    if (!await confirmDeleteAdvertisement(context) || !mounted) return;
    final repository = AppScope.of(context).listingsRepository;
    await _run(item, reload, () async {
      if (item.isDraft) {
        await repository.deleteDraft(item.id);
      } else {
        await repository.remove(item.id);
      }
      RecommendedRotation.forget(item.id);
      if (!mounted) return;
      AppScope.of(context).accountRepository.invalidateFavorites();
    }, l10n.myAdsDeleted);
  }

  Future<void> _renew(OwnedListing item, Future<void> Function() reload) {
    return _run(
      item,
      reload,
      () => AppScope.of(context).listingsRepository.renew(item.id),
      context.l10n.myAdsRepublished,
    );
  }

  Future<void> _markSold(
    OwnedListing item,
    Future<void> Function() reload,
  ) async {
    if (_busyId != null || _confirmingSold) return;
    _confirmingSold = true;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.soldConfirmTitle),
        content: Text(l10n.soldConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.browseCancel),
          ),
          FilledButton(
            key: const Key('confirm-sold'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.soldConfirmAction),
          ),
        ],
      ),
    );
    _confirmingSold = false;
    if (confirmed != true || !mounted) return;
    await _run(
      item,
      reload,
      () => AppScope.of(context).listingsRepository.markSold(item.id),
      context.l10n.soldSuccess,
    );
  }

  Future<void> _publish(
    OwnedListing item,
    Future<void> Function() reload,
  ) async {
    final offer = await showListingPinOffer(context);
    if (!mounted || offer == null) return;
    if (offer is ListingPinSelected) {
      await _pinListing(item, reload, offer.plan);
      return;
    }
    return _run(
      item,
      reload,
      () => AppScope.of(context).listingsRepository.publishExisting(item.id),
      context.l10n.addAdPublished,
    );
  }

  Future<void> _pinExisting(
    OwnedListing item,
    Future<void> Function() reload,
  ) async {
    final offer = await showListingPinOffer(context);
    if (!mounted || offer is! ListingPinSelected) return;
    await _pinListing(item, reload, offer.plan);
  }

  Future<void> _pinListing(
    OwnedListing item,
    Future<void> Function() reload,
    PinPlan plan,
  ) {
    if (!pinPurchasesOnThisDevice) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.pinOfferIos)));
      return Future<void>.value();
    }
    return _run(item, reload, () async {
      final outcome = await const PinPurchaseClient().buy(
        listingId: item.id,
        plan: plan,
      );
      if (outcome != PinPurchaseOutcome.verified) {
        throw PinPurchaseException(outcome);
      }
    }, context.l10n.pinOfferPinned);
  }
}

class FollowsScreen extends StatefulWidget {
  const FollowsScreen({super.key});

  @override
  State<FollowsScreen> createState() => _FollowsScreenState();
}

class _FollowsScreenState extends State<FollowsScreen> {
  var _reloadToken = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SignedInGate(
      title: l10n.menuFollows,
      message: l10n.menuAuthFollows,
      icon: Icons.people_outline_rounded,
      child: _FollowGraph(
        reloadToken: _reloadToken,
        onChanged: () => setState(() => _reloadToken += 1),
      ),
    );
  }
}

class _FollowGraph extends StatefulWidget {
  const _FollowGraph({required this.reloadToken, required this.onChanged});

  final int reloadToken;
  final VoidCallback onChanged;

  @override
  State<_FollowGraph> createState() => _FollowGraphState();
}

class _FollowGraphState extends State<_FollowGraph> {
  StreamSubscription<void>? _changes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _changes ??= AppScope.of(context).accountRepository
        .watchFollowGraph()
        .listen((_) {
          if (mounted) widget.onChanged();
        });
  }

  @override
  void dispose() {
    _changes?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AccountQuery<_FollowLists>(
      reloadToken: widget.reloadToken,
      load: () async {
        final repository = AppScope.of(context).accountRepository;
        final results = await Future.wait([
          repository.fetchFollowers(),
          repository.fetchFollowing(),
        ]);
        return _FollowLists(followers: results[0], following: results[1]);
      },
      builder: (context, lists, reload) {
        final language = Localizations.localeOf(context).languageCode;
        final followed = {
          for (final entry in lists.following)
            if (entry.subjectId != null) entry.subjectId,
        };
        return _RefreshList(
          onRefresh: reload,
          empty: false,
          emptyIcon: Icons.people_outline_rounded,
          emptyTitle: '',
          emptyMessage: '',
          children: [
            _SectionTitle('${l10n.menuFollowers} (${lists.followers.length})'),
            if (lists.followers.isEmpty)
              _Note(l10n.menuFollowersEmpty)
            else
              for (final person in lists.followers)
                _FollowTile(
                  entry: person.copyWith(
                    isFollowing:
                        person.isFollowing ||
                        followed.contains(person.subjectId),
                  ),
                  language: language,
                  onChanged: reload,
                ),
            _SectionTitle('${l10n.menuFollowing} (${lists.following.length})'),
            if (lists.following.isEmpty)
              _Note(l10n.menuFollowingEmpty)
            else
              for (final entry in lists.following)
                _FollowTile(
                  entry: entry.copyWith(isFollowing: true),
                  language: language,
                  onChanged: reload,
                ),
          ],
        );
      },
    );
  }
}

class _FollowLists {
  const _FollowLists({required this.followers, required this.following});

  final List<FollowEntry> followers;
  final List<FollowEntry> following;
}

class _RefreshList extends StatelessWidget {
  const _RefreshList({
    required this.onRefresh,
    required this.empty,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.children,
  });

  final Future<void> Function() onRefresh;
  final bool empty;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: pageRefreshPhysics,
        padding: context.contentPadding.copyWith(
          top: AppSpacing.md,
          bottom: AppSpacing.xxxl,
        ),
        children: [
          MaxWidthBox(
            maxWidth: 720,
            child: empty
                ? EmptyState(
                    icon: emptyIcon,
                    title: emptyTitle,
                    message: emptyMessage,
                  )
                : AccountCard(child: Column(children: _divided(children))),
          ),
        ],
      ),
    );
  }

  List<Widget> _divided(List<Widget> items) {
    final divided = <Widget>[];
    for (var index = 0; index < items.length; index++) {
      if (index > 0) divided.add(const Divider(height: 1));
      divided.add(items[index]);
    }
    return divided;
  }
}

class _ManagedAd extends StatelessWidget {
  const _ManagedAd({
    required this.item,
    required this.language,
    required this.busy,
    this.onOpen,
    this.onEdit,
    this.onDelete,
    this.onRepublish,
    this.onPublish,
    this.onPin,
    this.onMarkSold,
  });

  final OwnedListing item;
  final String language;
  final bool busy;
  final VoidCallback? onOpen;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onRepublish;
  final VoidCallback? onPublish;
  final VoidCallback? onPin;
  final VoidCallback? onMarkSold;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final price = formatKwd(context, item.priceKwd);
    final subtitle = [
      listingStatusLabel(l10n, item.status),
      item.cityFor(language),
    ].where((part) => part.isNotEmpty).join(' · ');
    return ListTile(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.status == 'sold')
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.xxs),
              child: _SoldLabel(),
            ),
          if (price.isNotEmpty)
            Text(
              price,
              style: listingCardPriceStyle(
                theme,
                dark: theme.brightness == Brightness.dark,
              ),
            ),
          Text(item.title, style: listingCardTitleStyle(theme)),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(subtitle),
          if (item.reactionUpCount != null && item.reactionDownCount != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Text(
                '👍 ${item.reactionUpCount}    👎 ${item.reactionDownCount}',
                key: Key('listing-reactions-${item.id}'),
              ),
            ),
          if (item.viewCount != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Text(
                '${l10n.analyticsViews} ${item.viewCount}'
                ' · ${l10n.analyticsContacts} ${item.contactCount ?? 0}'
                ' · ${l10n.analyticsFavorites} ${item.favoriteCount ?? 0}'
                ' · ${l10n.analyticsShares} ${item.shareCount ?? 0}'
                '${item.views7 == null ? '' : ' · ${l10n.analyticsWeek} ${item.views7}'}'
                '${item.views30 == null ? '' : ' · ${l10n.analyticsMonth} ${item.views30}'}',
                key: Key('listing-analytics-${item.id}'),
              ),
            ),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              if (onEdit != null)
                TextButton(
                  onPressed: busy ? null : onEdit,
                  child: Text(l10n.myAdsEdit),
                ),
              if (onPublish != null)
                TextButton(
                  onPressed: busy ? null : onPublish,
                  child: Text(l10n.myAdsPublish),
                ),
              if (onPin != null)
                TextButton(
                  key: Key('pin-listing-${item.id}'),
                  onPressed: busy ? null : onPin,
                  child: Text(l10n.pinOfferLater),
                ),
              if (onMarkSold != null)
                TextButton(
                  key: Key('mark-sold-${item.id}'),
                  onPressed: busy ? null : onMarkSold,
                  child: const Text(
                    SoldRibbon.label,
                    style: TextStyle(color: Color(0xFFC62828)),
                  ),
                ),
              if (onRepublish != null)
                TextButton(
                  onPressed: busy ? null : onRepublish,
                  child: Text(l10n.myAdsRepublish),
                ),
              if (onDelete != null)
                TextButton(
                  key: Key('delete-advertisement-${item.id}'),
                  onPressed: busy ? null : onDelete,
                  child: Text(l10n.myAdsDelete),
                ),
            ],
          ),
        ],
      ),
      isThreeLine: true,
      trailing: onOpen == null ? null : const Icon(Icons.chevron_right_rounded),
      onTap: busy ? null : onOpen,
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({required this.item});

  final FavoriteItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final title = item.unavailable || item.title.isEmpty
        ? l10n.menuFavoriteUnavailable
        : item.title;
    final expired = item.status == 'expired';
    final sold = item.status == 'sold';
    final closed = item.unavailable || sold || expired || !item.canOpenAt(now);
    final status = item.unavailable
        ? l10n.menuFavoriteUnavailable
        : listingStatusLabel(l10n, item.status);
    if (item.unavailable || item.listingId == null) {
      return ListTile(
        key: Key('favorite-${item.id}'),
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: listingCardTitleStyle(theme)),
        subtitle: Text(
          status,
          key: const Key('favorite-status'),
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.error,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    final category =
        categoryForStoredSlug(item.categorySlug) ?? AdCategory.miscellaneous;
    final ad = Ad(
      id: item.listingId!,
      title: title,
      price: item.priceKwd,
      currency: 'KWD',
      cityEn: item.cityEn,
      cityAr: item.cityAr,
      category: category,
      subcategorySlug: item.categorySlug == category.slug
          ? null
          : item.categorySlug,
      createdAt: item.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
      imageUrls: item.imageUrl == null ? const [] : [item.imageUrl!],
      pinned: item.pinned,
      sellerVerified: item.sellerVerified,
      companyVerified: item.companyVerified,
      companyId: item.companyVerified ? 'company' : null,
      sold: sold,
      modelYear: item.modelYear,
      mileageText: item.mileageText,
      onBid: item.onBid,
      currentOffer: item.currentOffer,
    );
    return Opacity(
      opacity: closed && !sold ? 0.62 : 1,
      child: AdCard(
        key: Key('favorite-${item.id}'),
        ad: ad,
        width: double.infinity,
        caption: closed && !sold ? status : null,
        onTap: item.canOpenAt(now)
            ? () => context.push(AppRoutes.listingPath(item.listingId!))
            : null,
      ),
    );
  }
}

class _SoldLabel extends StatelessWidget {
  const _SoldLabel();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('sold-ribbon'),
      decoration: BoxDecoration(
        color: const Color(0xFFC62828),
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          SoldRibbon.label,
          style: TextStyle(
            inherit: false,
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: context.palette.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
      ),
    );
  }
}

class _FollowTile extends StatefulWidget {
  const _FollowTile({
    required this.entry,
    required this.language,
    required this.onChanged,
  });

  final FollowEntry entry;
  final String language;
  final Future<void> Function() onChanged;

  @override
  State<_FollowTile> createState() => _FollowTileState();
}

class _FollowTileState extends State<_FollowTile> {
  var _busy = false;

  Future<void> _toggle() async {
    final subject = widget.entry.subjectId;
    final me = AppScope.of(context).authController.account?.id;
    if (subject == null || subject == me || _busy) return;
    setState(() => _busy = true);
    try {
      await AppScope.of(context).accountRepository.setFollowing(
        userId: widget.entry.isCompany ? null : subject,
        companyId: widget.entry.isCompany ? subject : null,
        following: !widget.entry.isFollowing,
      );
      await widget.onChanged();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.sellerFollowFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final entry = widget.entry;
    final label = entry.label(widget.language);
    final missing = entry.unavailable || label.isEmpty;
    final subject = entry.subjectId;
    final me = AppScope.of(context).authController.account?.id;
    final mine = subject != null && subject == me;
    return ListTile(
      onTap: subject == null
          ? null
          : () => context.push(
              entry.isCompany
                  ? AppRoutes.companyPath(subject)
                  : AppRoutes.sellerPath(subject),
            ),
      leading: CircleAvatar(
        backgroundImage: entry.avatarUrl == null
            ? null
            : NetworkImage(entry.avatarUrl!),
        child: entry.avatarUrl == null
            ? Icon(
                entry.isCompany
                    ? Icons.storefront_outlined
                    : Icons.person_outline,
              )
            : null,
      ),
      title: Text(
        missing
            ? (entry.isCompany
                  ? l10n.menuCompanyUnavailable
                  : l10n.menuProfileUnavailable)
            : label,
      ),
      subtitle: Text(l10n.sellerFollowers(entry.followerCount)),
      trailing: mine
          ? null
          : TextButton(
              key: Key('follow-${entry.subjectId ?? entry.id}'),
              onPressed: _busy || subject == null ? null : _toggle,
              child: Text(
                entry.isFollowing ? l10n.sellerUnfollow : l10n.sellerFollow,
              ),
            ),
    );
  }
}
