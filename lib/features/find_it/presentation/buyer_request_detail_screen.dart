import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../chats/domain/chat_models.dart';
import '../domain/find_it_models.dart';
import 'find_it_messages.dart';
import 'find_it_widgets.dart';

class BuyerRequestDetailScreen extends StatefulWidget {
  const BuyerRequestDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  State<BuyerRequestDetailScreen> createState() =>
      _BuyerRequestDetailScreenState();
}

class _BuyerRequestDetailScreenState extends State<BuyerRequestDetailScreen> {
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

  Future<void> _edit() async {
    final saved = await context.push<bool>(
      AppRoutes.findItEditPath(widget.requestId),
    );
    if (!mounted) return;
    if (saved == true) {
      showFindItMessage(context, context.l10n.findItUpdated);
      await _load();
    }
  }

  Future<void> _close() async {
    final l10n = context.l10n;
    final confirmed = await confirmFindIt(
      context,
      title: l10n.findItCloseTitle,
      body: l10n.findItCloseBody,
      confirm: l10n.findItCloseConfirm,
    );
    if (!confirmed || !mounted) return;
    await _mutate(() async {
      await AppScope.of(
        context,
      ).findItRepository.closeRequest(widget.requestId);
    }, l10n.findItClosedDone);
  }

  Future<void> _accept(BuyerRequestOffer offer) async {
    final l10n = context.l10n;
    final confirmed = await confirmFindIt(
      context,
      title: l10n.findItAcceptTitle,
      body: offer.title,
      confirm: l10n.findItAccept,
    );
    if (!confirmed || !mounted) return;
    await _mutate(() async {
      await AppScope.of(context).findItRepository.acceptOffer(offer.id);
    }, l10n.findItOfferAccepted);
  }

  Future<void> _reject(BuyerRequestOffer offer) async {
    final l10n = context.l10n;
    final confirmed = await confirmFindIt(
      context,
      title: l10n.findItRejectTitle,
      body: offer.title,
      confirm: l10n.findItReject,
    );
    if (!confirmed || !mounted) return;
    await _mutate(() async {
      await AppScope.of(context).findItRepository.rejectOffer(offer.id);
    }, l10n.findItOfferRejected);
  }

  Future<void> _withdraw(BuyerRequestOffer offer) async {
    final l10n = context.l10n;
    final confirmed = await confirmFindIt(
      context,
      title: l10n.findItWithdrawTitle,
      body: offer.title,
      confirm: l10n.findItWithdraw,
    );
    if (!confirmed || !mounted) return;
    await _mutate(() async {
      await AppScope.of(context).findItRepository.withdrawOffer(offer.id);
    }, l10n.findItOfferWithdrawn);
  }

  Future<void> _mutate(Future<void> Function() action, String success) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await runFindIt(context, action);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    showFindItMessage(context, success);
    await _load();
  }

  Future<void> _contactSeller(BuyerRequestOffer offer) async {
    await _openChat(() async {
      final chat = AppScope.of(context).chatRepository;
      final listingId = offer.listingId;
      if (listingId != null && listingId.isNotEmpty) {
        return chat.startListingChat(listingId);
      }
      return chat.startDirectChat(userId: offer.sellerId);
    });
  }

  Future<void> _contactBuyer(BuyerRequest request) async {
    await _openChat(
      () => AppScope.of(
        context,
      ).chatRepository.startDirectChat(userId: request.buyerId),
    );
  }

  Future<void> _openChat(Future<String> Function() start) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final id = await start();
      if (!mounted) return;
      context.push(AppRoutes.conversationPath(id));
    } catch (error) {
      if (!mounted) return;
      final failure = error is ChatFailure ? error : ChatFailure('$error');
      showFindItMessage(
        context,
        failure.unavailable
            ? context.l10n.listingChatUnavailable
            : context.l10n.listingChatFailed,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FindItSignedIn(
      returnPath: AppRoutes.findItRequestPath(widget.requestId),
      child: Scaffold(
        key: const Key('find-it-detail'),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: const AppBackButton(),
          title: Text(_request?.title ?? context.l10n.findItTitle),
        ),
        body: _body(context),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = _error;
    final request = _request;
    if (error != null || request == null) {
      return FindItFailureView(
        failure: error ?? const FindItFailure(FindItFailureKind.notFound),
        onRetry: _load,
      );
    }
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final me = AppScope.of(context).authController.account?.id;
    final restricted =
        AppScope.of(context).authController.profile?.isRestricted == true;
    final owner = me != null && me == request.buyerId;
    final category = request.categoryLabel(language);
    final pendingOwn = _offers.any(
      (offer) => offer.sellerId == me && offer.isPending,
    );
    return ListView(
      padding: context.contentPadding.copyWith(
        top: AppSpacing.lg,
        bottom: AppSpacing.xxl,
      ),
      children: [
        Row(
          children: [
            FindItStatusChip(
              label: l10n.findItRequestStatusLabel(request.status),
              tone: findItRequestTone(request.status),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                l10n.findItRequestNumber('${request.requestNumber}'),
                textAlign: TextAlign.start,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (category.isNotEmpty) Text(category, textAlign: TextAlign.start),
        const SizedBox(height: AppSpacing.xs),
        Text(
          request.maxBudgetKwd == null
              ? l10n.findItNoBudget
              : l10n.findItMoney(request.maxBudgetKwd!),
          textAlign: TextAlign.start,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.findItConditionLabel(request.condition),
          textAlign: TextAlign.start,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          request.closedAt == null
              ? l10n.findItExpiresOn(findItWhen(context, request.expiresAt))
              : l10n.findItClosedOn(findItWhen(context, request.closedAt!)),
          textAlign: TextAlign.start,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(request.description, textAlign: TextAlign.start),
        if (request.images.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          FindItImageStrip(images: request.images),
        ],
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            if (owner && request.isOpen && !restricted)
              OutlinedButton(
                key: const Key('find-it-edit'),
                onPressed: _busy ? null : _edit,
                child: Text(l10n.findItEdit),
              ),
            if (owner && request.isOpen && !restricted)
              OutlinedButton(
                key: const Key('find-it-close'),
                onPressed: _busy ? null : _close,
                child: Text(l10n.findItClose),
              ),
            if (owner && _offers.length >= 2)
              OutlinedButton(
                key: const Key('find-it-compare'),
                onPressed: () =>
                    context.push(AppRoutes.findItComparePath(request.id)),
                child: Text(l10n.findItCompare),
              ),
            if (!owner && request.isOpen && !pendingOwn && !restricted)
              FilledButton(
                key: const Key('find-it-make-offer'),
                onPressed: _busy
                    ? null
                    : () async {
                        final sent = await context.push<bool>(
                          AppRoutes.findItOfferPath(request.id),
                        );
                        if (sent == true && context.mounted) {
                          showFindItMessage(context, l10n.findItOfferSent);
                          await _load();
                        }
                      },
                child: Text(l10n.findItMakeOffer),
              ),
            if (!owner)
              OutlinedButton(
                key: const Key('find-it-contact-buyer'),
                onPressed: _busy ? null : () => _contactBuyer(request),
                child: Text(l10n.findItContactBuyer),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(l10n.findItOffers, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        if (_offers.isEmpty)
          EmptyState(
            key: const Key('find-it-offers-empty'),
            icon: Icons.local_offer_outlined,
            title: l10n.findItOffersEmpty,
            message: l10n.findItSubtitle,
            compact: true,
          )
        else
          for (final offer in _offers)
            _OfferCard(
              offer: offer,
              owner: owner,
              mine: offer.sellerId == me,
              requestOpen: request.isOpen && !restricted,
              busy: _busy,
              onAccept: () => _accept(offer),
              onReject: () => _reject(offer),
              onWithdraw: () => _withdraw(offer),
              onContact: () => _contactSeller(offer),
            ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.owner,
    required this.mine,
    required this.requestOpen,
    required this.busy,
    required this.onAccept,
    required this.onReject,
    required this.onWithdraw,
    required this.onContact,
  });

  final BuyerRequestOffer offer;
  final bool owner;
  final bool mine;
  final bool requestOpen;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onWithdraw;
  final VoidCallback onContact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      key: Key('find-it-offer-${offer.id}'),
      elevation: 0,
      color: context.palette.surface,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.mdAll,
        side: BorderSide(color: context.palette.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    offer.title,
                    textAlign: TextAlign.start,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                FindItStatusChip(
                  label: l10n.findItOfferStatusLabel(offer.status),
                  tone: findItOfferTone(offer.status),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.findItMoney(offer.priceKwd),
              textAlign: TextAlign.start,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              offer.sellerName ?? l10n.findItSeller,
              textAlign: TextAlign.start,
            ),
            if (offer.description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(offer.description, textAlign: TextAlign.start),
            ],
            if (offer.message != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(offer.message!, textAlign: TextAlign.start),
            ],
            if (offer.images.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              FindItImageStrip(images: offer.images),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                if (owner && requestOpen && offer.isPending)
                  FilledButton(
                    key: Key('find-it-accept-${offer.id}'),
                    onPressed: busy ? null : onAccept,
                    child: Text(l10n.findItAccept),
                  ),
                if (owner && requestOpen && offer.isPending)
                  OutlinedButton(
                    key: Key('find-it-reject-${offer.id}'),
                    onPressed: busy ? null : onReject,
                    child: Text(l10n.findItReject),
                  ),
                if (mine && requestOpen && offer.isPending)
                  OutlinedButton(
                    key: Key('find-it-withdraw-${offer.id}'),
                    onPressed: busy ? null : onWithdraw,
                    child: Text(l10n.findItWithdraw),
                  ),
                if (owner && !mine)
                  TextButton(
                    key: Key('find-it-contact-${offer.id}'),
                    onPressed: busy ? null : onContact,
                    child: Text(l10n.findItContactSeller),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
