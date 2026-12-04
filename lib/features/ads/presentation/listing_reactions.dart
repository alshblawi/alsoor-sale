import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../account/domain/account_failure.dart';
import '../../account/domain/account_models.dart';
import '../../account/domain/received_likes.dart';

/// One permanent like per signed-in user. Counts come from Supabase.
/// A missing reaction table hides the section so listing details still open.
class ListingReactions extends StatefulWidget {
  const ListingReactions({
    super.key,
    required this.listingId,
    required this.ownerId,
  });

  final String listingId;
  final String? ownerId;

  @override
  State<ListingReactions> createState() => _ListingReactionsState();
}

class _ListingReactionsState extends State<ListingReactions> {
  Future<_ReactionLoad>? _future;
  var _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<_ReactionLoad> _load() async {
    try {
      final repository = AppScope.of(context).accountRepository;
      final summary = await repository.fetchListingReaction(widget.listingId);
      final saved =
          summary.mine == ListingReaction.up &&
          await repository.listingIsFavorite(widget.listingId);
      return _ReactionLoad(summary: summary, saved: saved);
    } catch (error) {
      if (_storageMissing(error) || _reactionsUnavailable(error)) {
        return const _ReactionLoad(unavailable: true);
      }
      return const _ReactionLoad();
    }
  }

  bool get _ownListing {
    final id = AppScope.of(context).authController.account?.id;
    final owner = widget.ownerId;
    return id != null && owner != null && id == owner;
  }

  Future<void> _like() async {
    final auth = AppScope.of(context).authController;
    if (!auth.isSignedIn) {
      context.push(AppRoutes.signIn);
      return;
    }
    if (_ownListing || _busy) return;
    final repository = AppScope.of(context).accountRepository;
    final current = _future == null ? null : await _future;
    final mine = current?.summary?.mine;
    if (!mounted ||
        _busy ||
        current?.saved == true ||
        (mine != null && mine != ListingReaction.up))
      return;
    setState(() {
      _busy = true;
    });
    try {
      final summary = mine == ListingReaction.up
          ? current!.summary!
          : await repository.setListingReaction(
              listingId: widget.listingId,
              reaction: ListingReaction.up,
            );
      if (summary.mine != ListingReaction.up) return;
      if (mine != ListingReaction.up) ReceivedLikesSignal.changed();
      if (mounted) {
        setState(() {
          _future = Future.value(_ReactionLoad(summary: summary));
        });
      }
      await repository.setFavorite(listingId: widget.listingId, saved: true);
      if (mounted) {
        setState(() {
          _future = Future.value(_ReactionLoad(summary: summary, saved: true));
        });
      }
    } on AccountFailure catch (error) {
      if (!mounted) return;
      final text = '${error.message} ${error.code}'.toLowerCase();
      final message = text.contains('cannot_react_to_own_listing')
          ? context.l10n.listingReactionOwn
          : context.l10n.listingReactionFailed;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final future = _future;
    if (future == null) return const SizedBox.shrink();
    return FutureBuilder<_ReactionLoad>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(width: 44, height: 44);
        }
        final load = snapshot.data;
        if (load == null || load.unavailable) return const SizedBox.shrink();
        if (load.summary == null) {
          return IconButton(
            onPressed: () {
              setState(() {
                _future = _load();
              });
            },
            tooltip: context.l10n.listingReactionFailed,
            icon: const Icon(Icons.refresh, size: 16),
          );
        }
        final summary = load.summary!;
        return ListingReactionBar(
          upCount: summary.upCount,
          mine: summary.mine,
          saved: load.saved,
          ownListing: _ownListing,
          busy: _busy,
          onLike: _like,
        );
      },
    );
  }
}

class _ReactionLoad {
  const _ReactionLoad({
    this.summary,
    this.unavailable = false,
    this.saved = false,
  });

  final ListingReactionSummary? summary;
  final bool unavailable;
  final bool saved;
}

bool _reactionsUnavailable(Object error) {
  return error is AccountFailure &&
      (error.kind == AccountFailureKind.notConfigured ||
          error.kind == AccountFailureKind.notAuthenticated);
}

bool _storageMissing(Object error) {
  final failure = error is AccountFailure ? error : null;
  final text = '${failure?.message} ${failure?.code} $error'.toLowerCase();
  return text.contains('reaction_up_count') ||
      text.contains('reaction_down_count') ||
      text.contains('listing_reactions') ||
      text.contains('pgrst204') ||
      text.contains('42p01') ||
      text.contains('42703');
}

class ListingReactionBar extends StatelessWidget {
  const ListingReactionBar({
    super.key,
    required this.upCount,
    required this.mine,
    required this.saved,
    required this.ownListing,
    required this.busy,
    required this.onLike,
  });

  final int upCount;
  final ListingReaction? mine;
  final bool saved;
  final bool ownListing;
  final bool busy;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    final liked = mine == ListingReaction.up;
    final color = liked
        ? AppColors.controlActive
        : Theme.of(context).colorScheme.onSurfaceVariant;
    final l10n = context.l10n;
    final button = OutlinedButton(
      key: const Key('listing-reaction-up'),
      onPressed: ownListing || busy || saved || (mine != null && !liked)
          ? null
          : onLike,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        disabledForegroundColor: color,
        backgroundColor: liked ? color.withValues(alpha: 0.12) : null,
        disabledBackgroundColor: liked ? color.withValues(alpha: 0.12) : null,
        side: BorderSide(color: liked ? color : context.palette.silver200),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: Tooltip(
        message: ownListing
            ? l10n.listingReactionOwn
            : (Localizations.localeOf(context).languageCode == 'ar'
                  ? 'إعجاب وحفظ'
                  : 'Like and save'),
        child: Icon(liked ? Icons.favorite : Icons.favorite_border, size: 16),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: '${l10n.profileLikes}: $upCount',
          excludeSemantics: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.favorite_border, size: 14),
              const SizedBox(width: 4),
              Text(
                '$upCount',
                key: const Key('listing-reaction-up-count'),
                style: const TextStyle(fontSize: 12, height: 1),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        button,
      ],
    );
  }
}
