import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/http_image.dart';
import '../../auth/presentation/auth_required_view.dart';
import '../domain/find_it_models.dart';
import 'find_it_messages.dart';

class FindItSignedIn extends StatelessWidget {
  const FindItSignedIn({
    super.key,
    required this.returnPath,
    required this.child,
  });

  final String returnPath;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).authController;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        if (auth.isSignedIn) return child;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: const AppBackButton(),
            title: Text(context.l10n.findItTitle),
          ),
          body: AuthRequiredView(
            icon: Icons.travel_explore_rounded,
            title: context.l10n.authRequiredTitle,
            message: context.l10n.findItAuthMessage,
            returnPath: returnPath,
          ),
        );
      },
    );
  }
}

class FindItRestricted extends StatelessWidget {
  const FindItRestricted({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(l10n.findItTitle),
      ),
      body: AuthRequiredView(
        icon: Icons.lock_outline_rounded,
        title: l10n.authAccountRestricted,
        message: l10n.findItRestricted,
        actionLabel: l10n.navProfile,
        onAction: () => context.go(AppRoutes.profile),
      ),
    );
  }
}

void showFindItMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmFindIt(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      final l10n = context.l10n;
      return AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.findItCancel),
          ),
          FilledButton(
            key: const Key('find-it-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      );
    },
  );
  return result == true;
}

Future<bool> runFindIt(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } on FindItFailure catch (error) {
    if (context.mounted) {
      showFindItMessage(context, context.l10n.findItFailureMessage(error));
    }
    return false;
  } catch (_) {
    if (context.mounted) {
      showFindItMessage(context, context.l10n.findItUnknown);
    }
    return false;
  }
}

String findItWhen(BuildContext context, DateTime value) {
  final local = value.toLocal();
  final material = MaterialLocalizations.of(context);
  final date = material.formatMediumDate(local);
  final time = material.formatTimeOfDay(TimeOfDay.fromDateTime(local));
  return '$date $time';
}

class FindItStatusChip extends StatelessWidget {
  const FindItStatusChip({super.key, required this.label, required this.tone});

  final String label;
  final FindItTone tone;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      FindItTone.open => context.palette.success,
      FindItTone.pending => context.palette.accent,
      FindItTone.closed => context.palette.textSecondary,
      FindItTone.negative => context.palette.error,
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadii.pillAll,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
      ),
    );
  }
}

enum FindItTone { open, pending, closed, negative }

FindItTone findItRequestTone(BuyerRequestStatus status) {
  return switch (status) {
    BuyerRequestStatus.open => FindItTone.open,
    BuyerRequestStatus.closed => FindItTone.closed,
    BuyerRequestStatus.expired => FindItTone.negative,
  };
}

FindItTone findItOfferTone(BuyerRequestOfferStatus status) {
  return switch (status) {
    BuyerRequestOfferStatus.pending => FindItTone.pending,
    BuyerRequestOfferStatus.accepted => FindItTone.open,
    BuyerRequestOfferStatus.rejected => FindItTone.negative,
    BuyerRequestOfferStatus.withdrawn => FindItTone.closed,
  };
}

class FindItRequestTile extends StatelessWidget {
  const FindItRequestTile({
    super.key,
    required this.request,
    required this.onTap,
  });

  final BuyerRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final category = request.categoryLabel(language);
    final budget = request.maxBudgetKwd == null
        ? l10n.findItNoBudget
        : l10n.findItMoney(request.maxBudgetKwd!);
    return Card(
      elevation: 0,
      color: context.palette.surface,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.mdAll,
        side: BorderSide(color: context.palette.hairline),
      ),
      child: InkWell(
        key: Key('find-it-request-${request.id}'),
        borderRadius: AppRadii.mdAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      request.title,
                      textAlign: TextAlign.start,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FindItStatusChip(
                    label: l10n.findItRequestStatusLabel(request.status),
                    tone: findItRequestTone(request.status),
                  ),
                ],
              ),
              if (category.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(category, textAlign: TextAlign.start),
              ],
              const SizedBox(height: AppSpacing.xs),
              Text(budget, textAlign: TextAlign.start),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                l10n.findItExpiresOn(findItWhen(context, request.expiresAt)),
                textAlign: TextAlign.start,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FindItImageStrip extends StatelessWidget {
  const FindItImageStrip({super.key, required this.images});

  final List<FindItImage> images;

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, index) {
          final image = images[index];
          final url = httpImageUrl(image.url);
          return ClipRRect(
            borderRadius: AppRadii.smAll,
            child: SizedBox(
              width: 96,
              height: 96,
              child: url == null
                  ? ColoredBox(
                      color: context.palette.surfaceMuted,
                      child: const Icon(Icons.image_outlined),
                    )
                  : Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: context.palette.surfaceMuted,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}

class FindItFailureView extends StatelessWidget {
  const FindItFailureView({
    super.key,
    required this.failure,
    required this.onRetry,
  });

  final Object failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = failure is FindItFailure
        ? l10n.findItFailureMessage(failure as FindItFailure)
        : l10n.findItUnknown;
    return Center(
      child: EmptyState(
        icon: Icons.cloud_off_rounded,
        title: l10n.findItLoadFailed,
        message: message,
        actionLabel: l10n.findItRetry,
        onAction: onRetry,
      ),
    );
  }
}

InputDecoration findItFieldDecoration(BuildContext context) {
  return InputDecoration(
    filled: true,
    fillColor: context.palette.surfaceMuted,
    border: OutlineInputBorder(
      borderRadius: AppRadii.mdAll,
      borderSide: BorderSide(color: context.palette.silver200),
    ),
  );
}
