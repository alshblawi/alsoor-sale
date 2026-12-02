import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../domain/auth_models.dart';
import '../domain/signup_verification.dart';

/// Shown after a confirmation link opened while signed out.
class EmailVerifiedScreen extends StatefulWidget {
  const EmailVerifiedScreen({super.key});

  @override
  State<EmailVerifiedScreen> createState() => _EmailVerifiedScreenState();
}

class _EmailVerifiedScreenState extends State<EmailVerifiedScreen> {
  var _cleared = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cleared) return;
    _cleared = true;
    final auth = AppScope.of(context).authController;
    if (auth.phase == AuthPhase.recoveringPassword) return;
    SharedPreferences.getInstance().then((preferences) {
      if (SignupVerificationStore.hasOtpSession(preferences) &&
          auth.isSignedIn) {
        if (mounted) context.go(AppRoutes.home);
        return;
      }
      if (auth.isSignedIn) auth.signOut();
      SignupVerificationStore.clear(preferences);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  Icon(
                    Icons.mark_email_read_outlined,
                    size: 56,
                    color: context.palette.success,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'تم تأكيد بريدك',
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'حسابك جاهز. سجّل الدخول للمتابعة.',
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Your email is confirmed',
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Your account is ready. Sign in to continue.',
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('email-verified-sign-in'),
                      onPressed: () => context.go(AppRoutes.signIn),
                      child: const Text('تسجيل الدخول  ·  Sign in'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
