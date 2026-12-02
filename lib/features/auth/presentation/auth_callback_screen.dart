import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../application/auth_controller.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_links.dart';
import '../domain/auth_models.dart';
import 'auth_messages.dart';

/// Landing route for `forsale://auth/callback`.
///
/// `supabase_flutter` exchanges the code for a session. A signup
/// confirmation is signed out and sent to the success screen. Password
/// recovery is redirected by the router and is left signed in.
class AuthCallbackScreen extends StatefulWidget {
  const AuthCallbackScreen({super.key});

  @override
  State<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends State<AuthCallbackScreen> {
  var _left = false;
  AuthController? _auth;

  @override
  void dispose() {
    _auth?.removeListener(_leaveIfConfirmed);
    super.dispose();
  }

  void _leaveIfConfirmed() {
    if (_left || !mounted) return;
    final auth = AppScope.of(context).authController;
    final uri = GoRouterState.of(context).uri;
    if (auth.phase == AuthPhase.recoveringPassword) return;
    if (AuthFailure.fromCallbackUri(uri) != null || auth.lastFailure != null) {
      return;
    }
    if (!auth.isSignedIn || !AuthLinks.hasAuthPayload(uri)) return;
    if (auth.keepOtpSession) {
      _left = true;
      context.go(AppRoutes.home);
      return;
    }
    _left = true;
    auth.signOut().whenComplete(() {
      if (mounted) context.go(AppRoutes.emailVerified);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AppScope.of(context).authController;
    if (_auth != auth) {
      _auth?.removeListener(_leaveIfConfirmed);
      _auth = auth;
      auth.addListener(_leaveIfConfirmed);
    }
    _leaveIfConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final uri = GoRouterState.of(context).uri;
    final linkError = AuthFailure.fromCallbackUri(uri);
    final auth = AppScope.of(context).authController;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: AppBackButton(),
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: auth,
          builder: (context, _) {
            final failure = linkError ?? auth.lastFailure;
            if (failure != null) {
              return Center(
                child: EmptyState(
                  icon: Icons.link_off_rounded,
                  title: l10n.authCallbackFailed,
                  message: l10n.authFailureMessage(failure),
                  actionLabel: l10n.authBackToSignIn,
                  onAction: () => context.go(AppRoutes.signIn),
                ),
              );
            }
            if (!AuthLinks.hasAuthPayload(uri)) {
              return Center(
                child: EmptyState(
                  icon: Icons.mark_email_read_outlined,
                  title: l10n.authCallbackTitle,
                  message: l10n.authCallbackMissing,
                  actionLabel: l10n.backToHome,
                  onAction: () => context.go(AppRoutes.home),
                ),
              );
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator.adaptive(),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      l10n.authCallbackTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.authCallbackMessage,
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
