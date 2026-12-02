import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../auth/presentation/auth_required_view.dart';

class MenuPage extends StatelessWidget {
  const MenuPage({
    super.key,
    required this.title,
    required this.body,
    this.actions,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: actions,
      ),
      body: body,
    );
  }
}

/// Replaces [child] with a sign-in prompt until the visitor has a session.
class SignedInGate extends StatelessWidget {
  const SignedInGate({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    required this.child,
    this.returnPath,
  });

  final String title;
  final String message;
  final IconData icon;
  final Widget child;
  final String? returnPath;

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).authController;
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        return MenuPage(
          title: title,
          body: auth.isSignedIn
              ? child
              : AuthRequiredView(
                  icon: icon,
                  title: l10n.authRequiredTitle,
                  message: message,
                  returnPath: returnPath,
                ),
        );
      },
    );
  }
}

class AccountCard extends StatelessWidget {
  const AccountCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: context.palette.silver100),
      ),
      child: child,
    );
  }
}
