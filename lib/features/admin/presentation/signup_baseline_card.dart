import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../data/market_admin_repository.dart';

/// Saved administrative baseline plus Flutter verifications.
///
/// The figures come from `admin_registration_counter`. The card does not
/// substitute a local baseline when that read fails.
class SignupBaselineCard extends StatefulWidget {
  const SignupBaselineCard({super.key, this.reloadToken = 0});

  /// Changing this starts another read and keeps the last shown total.
  final int reloadToken;

  @override
  State<SignupBaselineCard> createState() => _SignupBaselineCardState();
}

class _SignupBaselineCardState extends State<SignupBaselineCard> {
  RegistrationCounter? _shown;
  Future<RegistrationCounter>? _future;
  var _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _fetch();
  }

  @override
  void didUpdateWidget(SignupBaselineCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadToken != oldWidget.reloadToken) {
      _future = _fetch();
    }
  }

  Future<RegistrationCounter> _fetch() {
    final future = AppScope.of(context).marketAdmin.registrationCounter();
    future.then(
      (value) {
        if (!mounted) return;
        setState(() {
          _shown = value;
          _failed = false;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _failed = true);
      },
    );
    return future;
  }

  void _retry() {
    setState(() {
      _failed = false;
      _future = _fetch();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final counter = _shown;
    final loading = _future != null && counter == null && !_failed;
    return Container(
      key: const Key('signup-baseline-card'),
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: palette.silver100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.signupBaselineTitle,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: AppSpacing.xxs),
          if (counter != null) ...[
            Text(
              NumberFormat('#,##0', 'en').format(counter.displayed),
              key: const Key('signup-baseline-total'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(
              l10n.signupBaselineAdded(counter.flutterVerified),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ] else if (loading)
            const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Text(
              l10n.signupBaselineUnavailable,
              key: const Key('signup-baseline-unavailable'),
            ),
          if (_failed) ...[
            const SizedBox(height: AppSpacing.xxs),
            TextButton(
              key: const Key('signup-baseline-retry'),
              onPressed: _retry,
              child: Text(l10n.storeRetry),
            ),
          ],
          const SizedBox(height: AppSpacing.xxs),
          Text(
            l10n.signupBaselineCaption,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}
