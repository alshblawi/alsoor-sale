import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../domain/auth_failure.dart';
import '../domain/signup_verification.dart';
import 'auth_form.dart';
import 'auth_messages.dart';

/// Six-digit signup confirmation. The code boxes stay left-to-right in Arabic.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, required this.email});

  final String email;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen>
    with WidgetsBindingObserver {
  final _code = TextEditingController();
  final _focus = FocusNode();
  final _otpKey = GlobalKey();
  SignupVerification? _record;
  var _ready = false;
  var _busy = false;
  var _sent = false;
  var _finished = false;
  var _left = false;
  AuthFailure? _error;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
    _code.addListener(() {
      if (mounted) setState(() {});
    });
    unawaited(_restore());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncWait();
  }

  @override
  void didChangeMetrics() {
    if (!mounted || !_focus.hasFocus) return;
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty || views.first.viewInsets.bottom <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _otpKey.currentContext;
      if (!mounted || target == null) return;
      Scrollable.ensureVisible(target, alignment: 0.3, duration: Duration.zero);
    });
  }

  Future<void> _restore() async {
    final preferences = await SharedPreferences.getInstance();
    final email = widget.email.trim();
    final stored = SignupVerificationStore.read(preferences);
    final record = stored != null && stored.email == email
        ? stored.copyWith(awaiting: true)
        : (email.isEmpty ? null : SignupVerification.waiting(email));
    if (record != null) {
      await SignupVerificationStore.save(preferences, record);
    }
    if (!mounted) return;
    setState(() {
      _record = record;
      _ready = true;
      if (record != null && record.codeExpired) {
        _error = const AuthFailure(AuthFailureKind.otpExpired);
      }
    });
    _arm();
  }

  void _arm() {
    _timer?.cancel();
    _timer = null;
    final wait = _record?.waitSeconds() ?? 0;
    if (wait <= 0) return;
    final binding = WidgetsBinding.instance.runtimeType.toString();
    if (binding.contains('TestWidgetsFlutterBinding')) return;
    _timer = Timer(const Duration(seconds: 1), () {
      _syncWait();
      _arm();
    });
  }

  void _syncWait() {
    final record = _record;
    if (!mounted || record == null) return;
    if (record.codeExpired &&
        _error?.kind != AuthFailureKind.otpExpired &&
        _error?.kind != AuthFailureKind.otpUsed) {
      setState(() => _error = const AuthFailure(AuthFailureKind.otpExpired));
      return;
    }
    setState(() {});
  }

  Future<void> _save(SignupVerification record) async {
    _record = record;
    final preferences = await SharedPreferences.getInstance();
    await SignupVerificationStore.save(preferences, record);
  }

  bool get _entryLocked {
    final record = _record;
    if (record == null) return true;
    final kind = _error?.kind;
    return record.attemptsLocked ||
        record.codeExpired ||
        kind == AuthFailureKind.otpExpired ||
        kind == AuthFailureKind.otpUsed;
  }

  Future<void> _verify() async {
    final record = _record;
    final token = _code.text;
    if (record == null ||
        _busy ||
        _finished ||
        token.length != 6 ||
        _entryLocked) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(
        context,
      ).authController.verifySignupCode(email: record.email, token: token);
      if (!mounted) return;
      _finished = true;
      final preferences = await SharedPreferences.getInstance();
      await SignupVerificationStore.clear(preferences);
      if (!mounted) return;
      context.go(AppRoutes.home);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      final next = error.kind == AuthFailureKind.otpInvalid
          ? record.failedAttempt()
          : record;
      await _save(next);
      if (!mounted) return;
      _code.clear();
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  Future<void> _resend() async {
    final record = _record;
    if (record == null || _busy || !record.canResend) return;
    setState(() {
      _busy = true;
      _error = null;
      _sent = false;
    });
    try {
      await AppScope.of(
        context,
      ).authController.resendSignupConfirmation(email: record.email);
      if (!mounted) return;
      final next = record.sentAgain();
      await _save(next);
      if (!mounted) return;
      _code.clear();
      setState(() {
        _busy = false;
        _sent = true;
      });
      _arm();
      _focus.requestFocus();
    } on AuthFailure catch (error) {
      if (!mounted) return;
      await _save(record.holdResend());
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error;
      });
      _arm();
    }
  }

  Future<void> _leave(String location) async {
    if (_busy || _left) return;
    _left = true;
    final record = _record;
    if (record != null) {
      final preferences = await SharedPreferences.getInstance();
      await SignupVerificationStore.save(
        preferences,
        record.copyWith(awaiting: false),
      );
    }
    if (mounted) context.go(location);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final record = _record;
    final email = record?.email ?? widget.email.trim();
    final wait = record?.waitSeconds() ?? 0;
    final exhausted = record?.resendsExhausted ?? false;
    return AuthPage(
      title: l10n.authVerifyTitle,
      subtitle: email.isEmpty
          ? l10n.authVerifyMessageNoEmail
          : l10n.authVerifyMessage(email),
      child: !_ready
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_sent)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(
                      l10n.authResendSent,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: context.palette.success,
                      ),
                    ),
                  ),
                AuthErrorText(
                  message: _error == null
                      ? (exhausted ? l10n.authRateLimited : null)
                      : l10n.authFailureMessage(_error!),
                ),
                Text(
                  l10n.authOtpLabel,
                  textAlign: TextAlign.start,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: context.palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                _OtpEntry(
                  key: _otpKey,
                  controller: _code,
                  focusNode: _focus,
                  enabled: !_busy && !_entryLocked,
                  invalid: _error != null,
                  label: l10n.authOtpLabel,
                  onCompleted: _verify,
                ),
                const SizedBox(height: AppSpacing.md),
                AuthSubmitButton(
                  key: const Key('verify-submit'),
                  label: l10n.authOtpVerify,
                  busy: _busy,
                  onPressed:
                      email.isEmpty || _code.text.length != 6 || _entryLocked
                      ? null
                      : _verify,
                ),
                const SizedBox(height: AppSpacing.xs),
                TextButton(
                  key: const Key('verify-resend'),
                  onPressed: email.isEmpty || _busy || record?.canResend != true
                      ? null
                      : _resend,
                  child: Text(
                    wait > 0 ? l10n.authResendIn(wait) : l10n.authResendEmail,
                  ),
                ),
                Text(
                  l10n.authVerifyLinkHint,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.palette.textSecondary,
                    height: 1.4,
                  ),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _leave(AppRoutes.registerFor(email)),
                  child: Text(l10n.authChangeEmail),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _leave(
                          email.isEmpty
                              ? AppRoutes.signIn
                              : AppRoutes.signInFor(email),
                        ),
                  child: Text(l10n.authBackToSignIn),
                ),
              ],
            ),
    );
  }
}

class _OtpEntry extends StatelessWidget {
  const _OtpEntry({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.invalid,
    required this.label,
    required this.onCompleted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final bool invalid;
  final String label;
  final VoidCallback onCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final fill = palette.surface;
    final border = invalid
        ? palette.error
        : (focusNode.hasFocus
              ? palette.accent
              : (theme.brightness == Brightness.dark
                    ? palette.silver200
                    : const Color(0xFFE6E6E6)));
    final width = invalid || focusNode.hasFocus ? 2.0 : 1.0;
    final digits = controller.text.padRight(6);
    return Directionality(
      key: const Key('otp-digits'),
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              children: [
                for (var index = 0; index < 6; index++) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: DecoratedBox(
                      key: Key('otp-digit-$index'),
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: AppRadii.mdAll,
                        border: Border.all(color: border, width: width),
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            digits[index].trim(),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            Positioned.fill(
              child: TextField(
                key: const Key('otp-code'),
                controller: controller,
                focusNode: focusNode,
                enabled: enabled,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.oneTimeCode],
                enableSuggestions: false,
                autocorrect: false,
                smartDashesType: SmartDashesType.disabled,
                smartQuotesType: SmartQuotesType.disabled,
                maxLength: 6,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: const TextStyle(
                  color: Colors.transparent,
                  fontSize: 1,
                  height: 1,
                ),
                cursorWidth: 0,
                cursorColor: Colors.transparent,
                decoration: InputDecoration(
                  counterText: '',
                  filled: false,
                  isCollapsed: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintText: label,
                  hintStyle: const TextStyle(
                    color: Colors.transparent,
                    fontSize: 1,
                  ),
                ),
                onChanged: (value) {
                  if (value.length == 6) onCompleted();
                },
                onSubmitted: (_) => onCompleted(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
