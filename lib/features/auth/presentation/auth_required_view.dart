import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/empty_state.dart';

/// Shown in place of a private screen until the visitor is signed in.
class AuthRequiredView extends StatelessWidget {
  const AuthRequiredView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.returnPath,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? returnPath;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prompted = actionLabel == null && onAction == null;
    return Center(
      child: SingleChildScrollView(
        child: EmptyState(
          icon: icon,
          title: title,
          message: message,
          actionLabel: actionLabel ?? l10n.signIn,
          onAction:
              onAction ??
              () => context.push(
                returnPath == null
                    ? AppRoutes.signIn
                    : AppRoutes.signInReturn(returnPath!),
              ),
          secondaryActionLabel: prompted ? l10n.authCreateAccount : null,
          secondaryOnAction: prompted
              ? () => context.push(AppRoutes.register)
              : null,
        ),
      ),
    );
  }
}
