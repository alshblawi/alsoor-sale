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
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<_ReactionLoad> _load() async {
    try {
      final summary = await AppScope.of(
        context,
      ).accountRepository.fetchListingReaction(widget.listingId);
      return _ReactionLoad(summary: summary);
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
    if (!mounted || current?.summary?.mine != null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final summary = await repository.setListingReaction(
        listingId: widget.listingId,
        reaction: ListingReaction.up,
      );
      if (!mounted) return;
      ReceivedLikesSignal.changed();
      setState(() {
        _future = Future.value(_ReactionLoad(summary: summary));
      });
    } on AccountFailure catch (error) {
      if (!mounted) return;
      final text = '${error.message} ${error.code}'.toLowerCase();
      setState(() {
        _error = text.contains('cannot_react_to_own_listing')
            ? context.l10n.listingReactionOwn
            : context.l10n.listingReactionFailed;
      });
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
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        final load = snapshot.data;
        if (load == null || load.unavailable) return const SizedBox.shrink();
        if (load.summary == null) {
          return TextButton(
            onPressed: () {
              setState(() {
                _future = _load();
              });
            },
            child: Text(context.l10n.listingReactionFailed),
          );
        }
        final summary = load.summary!;
        final own = _ownListing;
        final l10n = context.l10n;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ListingReactionBar(
              upCount: summary.upCount,
              mine: summary.mine,
              ownListing: own,
              busy: _busy,
              onLike: _like,
            ),
            if (own) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.listingReactionOwn,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.palette.error),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ReactionLoad {
  const _ReactionLoad({this.summary, this.unavailable = false});

  final ListingReactionSummary? summary;
  final bool unavailable;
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
    required this.ownListing,
    required this.busy,
    required this.onLike,
  });

  final int upCount;
  final ListingReaction? mine;
  final bool ownListing;
  final bool busy;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    final liked = mine != null;
    return _ReactionButton(
      key: const Key('listing-reaction-up'),
      emoji: '👍',
      count: upCount,
      selected: mine == ListingReaction.up,
      enabled: !ownListing && !busy && !liked,
      onPressed: onLike,
    );
  }
}

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    super.key,
    required this.emoji,
    required this.count,
    required this.selected,
    required this.enabled,
    required this.onPressed,
  });

  final String emoji;
  final int count;
  final bool selected;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? AppColors.controlActive : palette.textPrimary;
    return SizedBox(
      width: listingActionButtonSize.width,
      height: listingActionButtonSize.height,
      child: OutlinedButton(
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: selected
              ? AppColors.controlActive.withValues(alpha: 0.12)
              : Colors.transparent,
          disabledForegroundColor: color,
          side: BorderSide(
            color: selected ? AppColors.controlActive : palette.silver200,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
          padding: EdgeInsets.zero,
          minimumSize: listingActionButtonSize,
          maximumSize: listingActionButtonSize,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18, height: 1)),
            const SizedBox(width: 6),
            Text(
              '$count',
              key: Key(
                emoji == '👍'
                    ? 'listing-reaction-up-count'
                    : 'listing-reaction-down-count',
              ),
              style: const TextStyle(fontSize: 15, height: 1),
            ),
          ],
        ),
      ),
    );
  }
}
