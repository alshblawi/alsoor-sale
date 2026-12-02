import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format/english_digits.dart';
import '../../../core/format/kuwait_clock.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../add_ad/presentation/listing_map_section.dart';
import '../../add_ad/presentation/listing_messages.dart';
import '../../listings/domain/image_only_listing.dart';
import '../../listings/domain/listing_failure.dart';
import '../../listings/domain/listing_models.dart';
import '../../safety/domain/safety_models.dart';
import '../../safety/presentation/report_sheet.dart';
import '../data/listing_insights.dart';
import '../data/listing_quota.dart';
import '../application/listings_refresh.dart';
import '../domain/ad.dart';
import 'listing_price_label.dart';
import '../../account/presentation/appeal_sheet.dart';
import 'compare_screen.dart';
import 'listing_contact_section.dart';
import 'listing_media_slider.dart';
import 'listing_specs_section.dart';
import 'price_history_section.dart';
import 'similar_listings_section.dart';
import 'listing_reactions.dart';
import 'listing_share_actions.dart';
import 'widgets/ad_card.dart';

class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({super.key, required this.id});

  final String id;

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  Future<Ad?>? _future;
  String? _remembered;
  ListingsRefresh? _refresh;

  void _remember(Ad ad) {
    if (_remembered == ad.id) return;
    _remembered = ad.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppScope.of(context).viewHistory?.record(ad.id);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final refresh = AppScope.of(context).listingsRefresh;
    if (!identical(_refresh, refresh)) {
      _refresh?.removeListener(_onListings);
      _refresh = refresh..addListener(_onListings);
    }
    _future ??= _load();
  }

  @override
  void dispose() {
    _refresh?.removeListener(_onListings);
    super.dispose();
  }

  void _onListings() {
    if (!mounted) return;
    setState(() {
      _future = AppScope.of(context).adsRepository.fetchById(widget.id);
    });
  }

  Future<Ad?> _load() async {
    final repository = AppScope.of(context).adsRepository;
    final insights = repository is ListingInsights
        ? repository as ListingInsights
        : null;
    if (insights != null) {
      try {
        await insights.recordView(widget.id);
      } catch (error, stack) {
        debugPrint('Listing view was not recorded: $error\n$stack');
      }
    }
    return repository.fetchById(widget.id);
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: FutureBuilder<Ad?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Column(
              children: [
                _BackBar(),
                Expanded(
                  child: Center(child: CircularProgressIndicator.adaptive()),
                ),
              ],
            );
          }
          if (snapshot.hasError) {
            return _Status(
              icon: Icons.cloud_off_rounded,
              title: l10n.adsLoadFailedTitle,
              message: listingFailureMessage(l10n, snapshot.error),
              actionLabel: l10n.addAdRetry,
              onAction: _reload,
            );
          }
          final ad = snapshot.data;
          if (ad != null) _remember(ad);
          if (ad == null) {
            return _Status(
              icon: Icons.search_off_rounded,
              title: l10n.listingNotFoundTitle,
              message: l10n.listingNotFoundMessage,
            );
          }
          return _Detail(ad: ad, onMarkedSold: _reload);
        },
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.ad, required this.onMarkedSold});

  final Ad ad;
  final VoidCallback onMarkedSold;

  bool _owns(BuildContext context) {
    final account = AppScope.of(context).authController.account;
    return account != null && account.id == ad.ownerId;
  }

  Future<void> _openInspection(BuildContext context, String path) async {
    final uri = await AppScope.of(
      context,
    ).listingsRepository.inspectionUrl(path);
    if (!context.mounted || uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final price =
        ad.price == null &&
            adIsImageOnly(
              categorySlug: ad.category.slug,
              subcategorySlug: ad.subcategorySlug,
            )
        ? ''
        : listingPriceLabel(l10n, ad);
    final hasMedia = ad.imageUrls.isNotEmpty || ad.videoUrl != null;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverAppBar(
          pinned: true,
          automaticallyImplyLeading: false,
          leading: const AppBackButton(),
          title: Text(ad.title),
          actions: [
            if (!_owns(context))
              PopupMenuButton<String>(
                key: const Key('listing-menu'),
                tooltip: l10n.reportListing,
                icon: const Icon(Icons.more_horiz_rounded),
                onSelected: (value) {
                  if (value != 'report') return;
                  final auth = AppScope.of(context).authController;
                  if (!auth.isSignedIn) {
                    promptReportSignIn(context, listingId: ad.id);
                    return;
                  }
                  showReportSheet(
                    context,
                    kind: ReportKind.listing,
                    targetId: ad.id,
                  );
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    key: const Key('listing-report'),
                    value: 'report',
                    child: Text(l10n.reportListing),
                  ),
                ],
              ),
          ],
        ),
        SliverPadding(
          padding: context.contentPadding.copyWith(bottom: AppSpacing.xxxl),
          sliver: SliverToBoxAdapter(
            child: MaxWidthBox(
              maxWidth: 720,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!hasMedia)
                    SizedBox(
                      height: 220,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _PhotoFallback(emoji: ad.category.emoji),
                          if (ad.sold) const SoldRibbon(),
                        ],
                      ),
                    )
                  else
                    Stack(
                      children: [
                        ListingMediaSlider(
                          imageUrls: ad.imageUrls,
                          videoUrl: ad.videoUrl,
                          fallbackEmoji: ad.category.emoji,
                        ),
                        if (ad.sold) const SoldRibbon(),
                      ],
                    ),
                  if (_owns(context) && !ad.sold) ...[
                    const SizedBox(height: AppSpacing.md),
                    _MarkSoldButton(listingId: ad.id, onSold: onMarkedSold),
                  ],
                  if (_owns(context) && ad.sold) ...[
                    const SizedBox(height: AppSpacing.md),
                    _MarkAvailableButton(
                      listingId: ad.id,
                      onAvailable: onMarkedSold,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  if (ad.pinned) ...[
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _PinnedMark(),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  Text(
                    ad.title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                      color: context.palette.textPrimary,
                    ),
                  ),
                  if (price.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        price,
                        key: const Key('listing-price'),
                        maxLines: 1,
                        softWrap: false,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                          color: context.palette.textPrimary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  CompareListingButton(ad: ad),
                  if (ad.cityFor(language).isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      ad.cityFor(language),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  _ListingFacts(
                    publishedAt: ad.createdAt,
                    language: language,
                    listingNumber: ad.listingNumber,
                    viewCount: ad.viewCount,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListingReactions(
                        listingId: ad.id,
                        ownerId: ad.ownerId,
                      ),
                      const SizedBox(width: 12),
                      ListingFavoriteButton(listingId: ad.id, bookmark: true),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ListingShareActions(ad: ad),
                  if (_owns(context)) ListingAppealEntry(listingId: ad.id),
                  if (ad.applicationsClosed) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.jobApplicationsClosed,
                      key: const Key('applications-closed'),
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                  if (ad.description.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(ad.description, key: const Key('listing-description')),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  PriceHistorySection(listingId: ad.id),
                  if (ad.specs.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    ListingSpecsSection(ad: ad),
                  ],
                  if (ad.inspection != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        key: const Key('listing-inspection'),
                        onPressed: () =>
                            _openInspection(context, ad.inspection!.path),
                        icon: const Icon(Icons.description_outlined),
                        label: Text(context.l10n.vehicleOpenInspection),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  ListingContactSection(ad: ad),
                  if (ad.latitude != null && ad.longitude != null) ...[
                    const SizedBox(height: AppSpacing.xl),
                    ListingMapSection(
                      pin: ListingPin(
                        latitude: ad.latitude!,
                        longitude: ad.longitude!,
                      ),
                      interactive: false,
                    ),
                  ],
                  SimilarListingsSection(ad: ad),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PinnedMark extends StatelessWidget {
  const _PinnedMark();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.push_pin,
          key: Key('pinned-listing'),
          size: 16,
          color: pinnedListingRed,
        ),
        SizedBox(width: 4),
        Text(
          'مثبت',
          key: Key('pinned-listing-label'),
          style: TextStyle(
            color: pinnedListingRed,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
      ],
    );
  }
}

class _BackBar extends StatelessWidget implements PreferredSizeWidget {
  const _BackBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(automaticallyImplyLeading: false, leading: AppBackButton());
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: context.palette.heroGradient),
      child: Center(
        child: Text(
          emoji,
          textAlign: TextAlign.center,
          style: const TextStyle(inherit: false, fontSize: 48, height: 1),
        ),
      ),
    );
  }
}

class _MarkSoldButton extends StatefulWidget {
  const _MarkSoldButton({required this.listingId, required this.onSold});

  final String listingId;
  final VoidCallback onSold;

  @override
  State<_MarkSoldButton> createState() => _MarkSoldButtonState();
}

class _MarkSoldButtonState extends State<_MarkSoldButton> {
  var _busy = false;

  Future<void> _mark() async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = context.l10n;
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.soldConfirmTitle),
        content: Text(l10n.soldConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.browseCancel),
          ),
          FilledButton(
            key: const Key('confirm-sold'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.soldConfirmAction),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    try {
      await AppScope.of(context).listingsRepository.markSold(widget.listingId);
      if (!mounted) return;
      AppScope.of(context).listingsRefresh.changed();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.soldSuccess)));
      widget.onSold();
    } catch (error) {
      if (!mounted) return;
      final failure = ListingFailure.from(error);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.listingFailureMessage(failure))),
      );
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const Key('mark-sold'),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFC62828),
        foregroundColor: Colors.white,
      ),
      onPressed: _busy ? null : _mark,
      child: Text(_busy ? '…' : SoldRibbon.label),
    );
  }
}

class _MarkAvailableButton extends StatefulWidget {
  const _MarkAvailableButton({
    required this.listingId,
    required this.onAvailable,
  });

  final String listingId;
  final VoidCallback onAvailable;

  @override
  State<_MarkAvailableButton> createState() => _MarkAvailableButtonState();
}

class _MarkAvailableButtonState extends State<_MarkAvailableButton> {
  var _busy = false;

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await AppScope.of(
        context,
      ).listingsRepository.markAvailable(widget.listingId);
      if (!mounted) return;
      AppScope.of(context).listingsRefresh.changed();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.markAvailableSuccess)),
      );
      widget.onAvailable();
    } catch (error) {
      if (!mounted) return;
      final failure = ListingFailure.from(error);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.listingFailureMessage(failure))),
      );
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      key: const Key('mark-available'),
      onPressed: _busy ? null : _restore,
      child: Text(_busy ? '…' : context.l10n.markAvailable),
    );
  }
}

/// Title stays above this row. Date, number, and views share one line.
class _ListingFacts extends StatelessWidget {
  const _ListingFacts({
    required this.publishedAt,
    required this.language,
    required this.listingNumber,
    required this.viewCount,
  });

  final DateTime publishedAt;
  final String language;
  final int? listingNumber;
  final int? viewCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    final style = theme.textTheme.labelMedium?.copyWith(
      color: color,
      fontSize: 12,
      height: 1,
      fontWeight: FontWeight.w600,
    );
    final kuwait = kuwaitWallClock(publishedAt);
    final pieces = <Widget>[
      _piece(
        const Key('listing-published'),
        Icons.calendar_today_outlined,
        toEnglishDigits(DateFormat('d MMM y', language).format(kuwait)),
        style,
        color,
      ),
      _piece(
        const Key('listing-published-time'),
        Icons.schedule_outlined,
        kuwaitListingTime(publishedAt, arabic: language == 'ar'),
        style,
        color,
      ),
      if (listingNumber != null)
        _piece(
          const Key('listing-number'),
          Icons.tag_outlined,
          toEnglishDigits('$listingNumber'),
          style,
          color,
        ),
      if (viewCount != null)
        _piece(
          const Key('listing-views'),
          Icons.visibility_outlined,
          toEnglishDigits('$viewCount'),
          style,
          color,
        ),
    ];
    return FittedBox(
      key: const Key('listing-overview'),
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < pieces.length; index++) ...[
            if (index > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Container(
                  width: 1,
                  height: 12,
                  color: color.withValues(alpha: 0.35),
                ),
              ),
            pieces[index],
          ],
        ],
      ),
    );
  }

  Widget _piece(
    Key key,
    IconData icon,
    String text,
    TextStyle? style,
    Color color,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(text, key: key, maxLines: 1, softWrap: false, style: style),
      ],
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _BackBar(),
        Expanded(
          child: Center(
            child: EmptyState(
              icon: icon,
              title: title,
              message: message,
              actionLabel: actionLabel,
              onAction: onAction,
            ),
          ),
        ),
      ],
    );
  }
}
