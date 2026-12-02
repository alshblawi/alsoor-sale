import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_input.dart';
import 'auth_form.dart';
import 'auth_messages.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _obscurePassword = true;
  var _obscureConfirm = true;
  var _busy = false;
  AuthFailure? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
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
      ).authController.updatePassword(password: _password.text);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  Future<void> _cancel() async {
    try {
      await AppScope.of(context).authController.signOut();
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthPage(
      title: l10n.authResetTitle,
      subtitle: l10n.authResetMessage,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthErrorText(
              message: _error == null ? null : l10n.authFailureMessage(_error!),
            ),
            AuthField(
              fieldKey: const Key('reset-password'),
              controller: _password,
              label: l10n.authPassword,
              helperText: l10n.authPasswordHelper,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              suffix: PasswordVisibilityButton(
                visible: !_obscurePassword,
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (value) {
                final issue = AuthInput.newPassword(value ?? '');
                return issue == null ? null : l10n.authInputMessage(issue);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AuthField(
              fieldKey: const Key('reset-confirm'),
              controller: _confirm,
              label: l10n.authConfirmPassword,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              onSubmitted: (_) => _submit(),
              suffix: PasswordVisibilityButton(
                visible: !_obscureConfirm,
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              validator: (value) {
                final issue = AuthInput.confirmPassword(
                  _password.text,
                  value ?? '',
                );
                return issue == null ? null : l10n.authInputMessage(issue);
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            AuthSubmitButton(
              key: const Key('reset-submit'),
              label: l10n.authUpdatePassword,
              busy: _busy,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: _busy ? null : _cancel,
              child: Text(l10n.authCancel),
            ),
          ],
        ),
      ),
    );
  }
}
