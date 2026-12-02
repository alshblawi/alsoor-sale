import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../location/application/browse_country.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_input.dart';
import '../domain/signup_verification.dart';
import 'auth_form.dart';
import 'auth_messages.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _obscurePassword = true;
  var _obscureConfirm = true;
  var _busy = false;
  var _acceptedLegal = false;
  String? _countryId;
  AuthFailure? _error;
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  @override
  void initState() {
    super.initState();
    _email.text = widget.initialEmail;
    _termsTap = TapGestureRecognizer()
      ..onTap = () {
        if (mounted) context.push(AppRoutes.terms);
      };
    _privacyTap = TapGestureRecognizer()
      ..onTap = () {
        if (mounted) context.push(AppRoutes.privacy);
      };
  }

  var _loadedCountries = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadedCountries) return;
    _loadedCountries = true;
    _loadCountries();
  }

  Future<void> _loadCountries() async {
    try {
      final rows = await AppScope.of(
        context,
      ).listingsRepository.fetchCountries();
      if (!mounted) return;
      String? kuwaitId;
      final countries = [
        for (final country in rows)
          if (gccCountryCodes.contains(country.code.trim().toUpperCase()))
            country,
      ];
      for (final country in countries) {
        if (country.code.trim().toUpperCase() == 'KW') kuwaitId = country.id;
      }
      if (!mounted) return;
      setState(() => _countryId = kuwaitId);
    } catch (_) {
      if (!mounted) return;
      setState(() => _countryId = null);
    }
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    if (!_acceptedLegal) {
      setState(
        () => _error = const AuthFailure(AuthFailureKind.legalConsentRequired),
      );
    }
    if (!valid || !_acceptedLegal || _countryId == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = AppScope.of(context).authController;
    final languageCode = Localizations.localeOf(context).languageCode;
    try {
      final result = await auth.register(
        fullName: _name.text,
        email: _email.text,
        password: _password.text,
        languageCode: languageCode,
        acceptedLegal: _acceptedLegal,
        countryId: _countryId!,
        accountType: 'personal',
      );
      if (!mounted) return;
      final preferences = await SharedPreferences.getInstance();
      if (result.confirmationRequired) {
        await SignupVerificationStore.save(
          preferences,
          SignupVerification.issued(result.email),
        );
        if (!mounted) return;
        context.go(AppRoutes.verifyEmailFor(result.email));
        return;
      }
      await SignupVerificationStore.clear(preferences);
      if (!mounted) return;
      context.go(AppRoutes.signIn);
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
      title: l10n.authRegisterTitle,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthErrorText(
              message: _error == null ? null : l10n.authFailureMessage(_error!),
            ),
            AuthField(
              fieldKey: const Key('register-full-name'),
              controller: _name,
              label: l10n.authFullName,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.name,
              autofillHints: const [AutofillHints.name],
              validator: (value) {
                final issue = AuthInput.fullName(value ?? '');
                return issue == null ? null : l10n.authInputMessage(issue);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AuthField(
              fieldKey: const Key('register-email'),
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
              fieldKey: const Key('register-password'),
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
              fieldKey: const Key('register-confirm'),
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
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              key: const Key('register-legal-consent'),
              contentPadding: EdgeInsets.zero,
              value: _acceptedLegal,
              onChanged: _busy
                  ? null
                  : (value) => setState(() {
                      _acceptedLegal = value;
                      if (value &&
                          _error?.kind ==
                              AuthFailureKind.legalConsentRequired) {
                        _error = null;
                      }
                    }),
              title: Text.rich(
                TextSpan(
                  style: Theme.of(context).textTheme.bodyLarge,
                  children: [
                    TextSpan(text: l10n.authConsentLead),
                    TextSpan(
                      text: l10n.authTermsLink,
                      style: TextStyle(
                        color: context.palette.accent,
                        decoration: TextDecoration.underline,
                      ),
                      recognizer: _termsTap,
                    ),
                    TextSpan(text: l10n.authConsentMiddle),
                    TextSpan(
                      text: l10n.authPrivacyLink,
                      style: TextStyle(
                        color: context.palette.accent,
                        decoration: TextDecoration.underline,
                      ),
                      recognizer: _privacyTap,
                    ),
                    TextSpan(text: l10n.authConsentEnd),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthSubmitButton(
              key: const Key('register-submit'),
              label: l10n.authRegisterAction,
              busy: _busy,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => context.pushReplacement(AppRoutes.signIn),
              child: Text(l10n.authHaveAccount),
            ),
          ],
        ),
      ),
    );
  }
}
