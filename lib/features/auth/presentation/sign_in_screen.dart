import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_input.dart';
import '../domain/signup_verification.dart';
import 'auth_form.dart';
import 'auth_messages.dart';
import 'phone_auth_screen.dart' show phoneAuthEnabled;

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, this.initialEmail = '', this.returnPath});

  final String initialEmail;
  final String? returnPath;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email = TextEditingController(
    text: widget.initialEmail,
  );
  final _password = TextEditingController();
  var _obscure = true;
  var _busy = false;
  var _unconfirmed = false;
  var _resent = false;
  AuthFailure? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _unconfirmed = false;
      _resent = false;
    });
    final auth = AppScope.of(context).authController;
    try {
      await auth.signIn(email: _email.text, password: _password.text);
      if (!mounted) return;
      await auth.refreshProfile();
      if (!mounted) return;
      context.go(widget.returnPath ?? AppRoutes.home);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error;
        _unconfirmed = error.kind == AuthFailureKind.emailNotConfirmed;
      });
    }
  }

  Future<void> _resend() async {
    final email = _email.text.trim();
    if (email.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
      _resent = false;
    });
    try {
      await AppScope.of(
        context,
      ).authController.resendSignupConfirmation(email: email);
      final preferences = await SharedPreferences.getInstance();
      await SignupVerificationStore.noteResend(preferences, email);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _resent = true;
        _unconfirmed = true;
      });
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error;
        _unconfirmed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthPage(
      title: l10n.authSignInTitle,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthErrorText(
              message: _error == null ? null : l10n.authFailureMessage(_error!),
            ),
            if (_resent)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(l10n.authResendSent),
              ),
            if (_unconfirmed) ...[
              AuthSubmitButton(
                key: const Key('sign-in-resend'),
                label: l10n.authResendEmail,
                busy: _busy,
                onPressed: _resend,
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => context.go(AppRoutes.verifyEmailFor(_email.text.trim())),
                child: Text(l10n.authOtpVerify),
              ),
              const SizedBox(height: 12),
            ],
            AuthField(
              fieldKey: const Key('sign-in-email'),
              controller: _email,
              label: l10n.authEmail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: (value) {
                final issue = AuthInput.email(value ?? '');
                return issue == null ? null : l10n.authInputMessage(issue);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AuthField(
              fieldKey: const Key('sign-in-password'),
              controller: _password,
              label: l10n.authPassword,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _submit(),
              suffix: PasswordVisibilityButton(
                visible: !_obscure,
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
              validator: (value) {
                final issue = AuthInput.signInPassword(value ?? '');
                return issue == null ? null : l10n.authInputMessage(issue);
              },
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _busy
                    ? null
                    : () => context.push('${AppRoutes.forgotPassword}?method=email'),
                child: Text(l10n.authForgotPassword),
              ),
            ),
            AuthSubmitButton(
              key: const Key('sign-in-submit'),
              label: l10n.signIn,
              busy: _busy,
              onPressed: _submit,
            ),
            if (phoneAuthEnabled)
              TextButton(
                onPressed: _busy ? null : () => context.push(
                  Uri(path: AppRoutes.phoneAuth, queryParameters: {
                    if (widget.returnPath != null) 'next': widget.returnPath!,
                  }).toString(),
                ),
                child: Text(Localizations.localeOf(context).languageCode == 'ar'
                    ? 'الدخول برقم الهاتف'
                    : 'Sign in with phone'),
              ),
          ],
        ),
      ),
    );
  }
}
