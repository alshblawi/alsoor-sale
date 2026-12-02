import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../domain/find_it_models.dart';
import 'find_it_messages.dart';
import 'find_it_widgets.dart';

class CompareOffersScreen extends StatefulWidget {
  const CompareOffersScreen({super.key, required this.requestId});

  final String requestId;

  @override
  State<CompareOffersScreen> createState() => _CompareOffersScreenState();
}

class _CompareOffersScreenState extends State<CompareOffersScreen> {
  BuyerRequest? _request;
  List<BuyerRequestOffer> _offers = const [];
  var _loading = true;
  var _busy = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = _request == null;
      _error = null;
    });
    try {
      final repository = AppScope.of(context).findItRepository;
      final results = await Future.wait([
        repository.getRequest(widget.requestId),
        repository.listOffers(widget.requestId),
      ]);
      if (!mounted) return;
      setState(() {
        _request = results[0] as BuyerRequest;
        _offers = results[1] as List<BuyerRequestOffer>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  Future<void> _accept(BuyerRequestOffer offer) async {
    if (_busy) return;
    final l10n = context.l10n;
    final confirmed = await confirmFindIt(
      context,
      title: l10n.findItAcceptTitle,
      body: offer.title,
      confirm: l10n.findItAccept,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final ok = await runFindIt(context, () async {
      await AppScope.of(context).findItRepository.acceptOffer(offer.id);
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    showFindItMessage(context, l10n.findItOfferAccepted);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FindItSignedIn(
      returnPath: AppRoutes.findItComparePath(widget.requestId),
      child: Scaffold(
        key: const Key('find-it-compare-screen'),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: const AppBackButton(),
          title: Text(l10n.findItCompareTitle),
        ),
        body: _body(context),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final error = _error;
    if (error != null && _request == null) {
      return FindItFailureView(failure: error, onRetry: _load);
    }
    if (_offers.length < 2) {
      return EmptyState(
        key: const Key('find-it-compare-empty'),
        icon: Icons.compare_arrows_rounded,
        title: context.l10n.findItCompareEmpty,
        message: context.l10n.findItOffersEmpty,
      );
    }
    final l10n = context.l10n;
    final me = AppScope.of(context).authController.account?.id;
    final restricted =
        AppScope.of(context).authController.profile?.isRestricted == true;
    final owner = me != null && me == _request?.buyerId;
    final open = _request?.isOpen == true && !restricted;
    return LayoutBuilder(
      builder: (context, constraints) {
        final sideBySide = constraints.maxWidth >= 700;
        final cards = [
          for (final offer in _offers)
            _CompareCard(
              offer: offer,
              wide: sideBySide,
              canAccept: owner && open && offer.isPending && !_busy,
              onAccept: () => _accept(offer),
            ),
        ];
        if (!sideBySide) {
          return ListView(
            padding: context.contentPadding.copyWith(
              top: AppSpacing.lg,
              bottom: AppSpacing.xxl,
            ),
            children: [
              Text(
                _request?.title ?? l10n.findItCompareTitle,
                textAlign: TextAlign.start,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              ...cards,
            ],
          );
        }
        return ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            for (final card in cards) ...[
              SizedBox(width: 300, child: card),
              const SizedBox(width: AppSpacing.md),
            ],
          ],
        );
      },
    );
  }
}

class _CompareCard extends StatelessWidget {
  const _CompareCard({
    required this.offer,
    required this.wide,
    required this.canAccept,
    required this.onAccept,
  });

  final BuyerRequestOffer offer;
  final bool wide;
  final bool canAccept;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      key: Key('find-it-compare-offer-${offer.id}'),
      elevation: 0,
      color: context.palette.surface,
      margin: EdgeInsets.only(bottom: wide ? 0 : AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.mdAll,
        side: BorderSide(color: context.palette.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              offer.title,
              textAlign: TextAlign.start,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.findItMoney(offer.priceKwd),
              key: Key('find-it-compare-price-${offer.id}'),
              textAlign: TextAlign.start,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            FindItStatusChip(
              label: l10n.findItOfferStatusLabel(offer.status),
              tone: findItOfferTone(offer.status),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              offer.sellerName ?? l10n.findItSeller,
              textAlign: TextAlign.start,
            ),
            if (offer.description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(offer.description, textAlign: TextAlign.start),
            ],
            if (offer.message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(offer.message!, textAlign: TextAlign.start),
            ],
            if (offer.images.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              FindItImageStrip(images: offer.images),
            ],
            if (canAccept) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                key: Key('find-it-compare-accept-${offer.id}'),
                onPressed: onAccept,
                child: Text(l10n.findItAccept),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
