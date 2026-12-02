import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_input.dart';
import 'auth_form.dart';
import 'auth_messages.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  var _busy = false;
  var _sent = false;
  AuthFailure? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(
        context,
      ).authController.sendPasswordReset(email: _email.text);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _sent = true;
      });
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthPage(
      title: l10n.authForgotTitle,
      subtitle: l10n.authForgotMessage,
      child: _sent
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.authResetEmailSent,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(height: 1.4),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: () => context.go(AppRoutes.signIn),
                  child: Text(l10n.authBackToSignIn),
                ),
              ],
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthErrorText(
                    message: _error == null
                        ? null
                        : l10n.authFailureMessage(_error!),
                  ),
                  AuthField(
                    fieldKey: const Key('forgot-email'),
                    controller: _email,
                    label: l10n.authEmail,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    onSubmitted: (_) => _submit(),
                    validator: (value) {
                      final issue = AuthInput.email(value ?? '');
                      return issue == null
                          ? null
                          : l10n.authInputMessage(issue);
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AuthSubmitButton(
                    key: const Key('forgot-submit'),
                    label: l10n.authSendResetLink,
                    busy: _busy,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
    );
  }
}
