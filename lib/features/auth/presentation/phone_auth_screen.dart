import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/di/app_scope.dart';
import '../../../core/format/english_digits.dart';
import '../../../routing/app_routes.dart';
import '../../account/domain/legal_documents.dart';
import '../domain/kuwait_phone.dart';
import 'auth_form.dart';

const phoneAuthEnabled = bool.fromEnvironment('KUWAIT_PHONE_AUTH');

enum _Step {
  signIn,
  register,
  recover,
  verifyRegistration,
  verifyRecovery,
  newPassword,
  linkPhone,
  verifyLink,
}

class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key, this.returnPath, this.mode});

  final String? returnPath;
  final String? mode;

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  late var _step = switch (widget.mode) {
    'register' => _Step.register,
    'recover' => _Step.recover,
    'link' => _Step.linkPhone,
    _ => _Step.signIn,
  };
  var _busy = false;
  var _consent = false;
  String? _error;
  String? _notice;
  DateTime? _lastSend;
  String? _destination;
  GoTrueClient? _recovery;

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _copy(String ar, String en) => _ar ? ar : en;

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    _password.dispose();
    _code.dispose();
    _recovery?.dispose();
    super.dispose();
  }

  void _go(_Step step) {
    setState(() {
      _error = null;
      _notice = null;
      _code.clear();
      _password.clear();
      _step = step;
    });
  }

  void _codeSent(String phone, _Step step) {
    _destination = phone;
    _lastSend = DateTime.now();
    _go(step);
  }

  Future<void> _resendCode() async {
    final phone = _destination;
    if (_busy || phone == null) return;
    final lastSend = _lastSend;
    if (lastSend != null &&
        DateTime.now().difference(lastSend) < const Duration(minutes: 1)) {
      setState(
        () => _error = _copy(
          'انتظر دقيقة قبل إعادة إرسال الرمز.',
          'Wait a minute before requesting another code.',
        ),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final auth = Supabase.instance.client.auth;
      if (_step == _Step.verifyRecovery) {
        await _recovery!.signInWithOtp(phone: phone, shouldCreateUser: false);
      } else {
        final type = _step == _Step.verifyLink
            ? OtpType.phoneChange
            : OtpType.sms;
        await auth.resend(type: type, phone: phone);
      }
      _lastSend = DateTime.now();
      if (mounted) {
        setState(
          () => _notice = _copy('تم إرسال رمز جديد.', 'A new code was sent.'),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _copy(
            'تعذّر إرسال رمز جديد. حاول مرة ثانية.',
            'Could not send a new code. Try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  GoTrueClient _isolatedAuth() {
    final config = SupabaseConfig.fromEnvironment();
    return GoTrueClient(
      url: '${config.url}/auth/v1',
      headers: {
        'apikey': config.publishableKey,
        'Authorization': 'Bearer ${config.publishableKey}',
      },
      autoRefreshToken: false,
    );
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_step == _Step.register && !_consent) {
      setState(
        () => _error = _copy(
          'وافق على الشروط وسياسة الخصوصية.',
          'Accept the terms and privacy policy.',
        ),
      );
      return;
    }
    final phone = _destination ?? kuwaitMobile(_phone.text)!;
    final scope = AppScope.of(context);
    final auth = Supabase.instance.client.auth;
    final password = _password.text;
    final token = toEnglishDigits(_code.text.trim());
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      switch (_step) {
        case _Step.signIn:
          await auth.signInWithPassword(phone: phone, password: password);
        case _Step.register:
          final countries = await scope.listingsRepository.fetchCountries();
          final kuwait = countries.singleWhere(
            (country) => country.code.toUpperCase() == 'KW',
          );
          if (!mounted) return;
          final registration = _isolatedAuth();
          try {
            final response = await registration.signUp(
              phone: phone,
              password: password,
              data: {
                'display_name': _name.text.trim(),
                'full_name': _name.text.trim(),
                'preferred_language': _ar ? 'ar' : 'en',
                'account_type': 'personal',
                'country_id': kuwait.id,
                'registration_source': 'alsoor_app',
                'legal_consent': true,
                'legal_terms_version': LegalDocuments.termsVersion,
                'legal_privacy_version': LegalDocuments.privacyVersion,
              },
            );
            if (response.session != null || response.user == null) {
              throw StateError('SMS confirmation must be enabled');
            }
          } finally {
            registration.dispose();
          }
          if (!mounted) return;
          _codeSent(phone, _Step.verifyRegistration);
          return;
        case _Step.recover:
          final recovery = _recovery ??= _isolatedAuth();
          try {
            await recovery.signInWithOtp(phone: phone, shouldCreateUser: false);
          } on AuthException catch (error) {
            if (!const {
              'user_not_found',
              'signup_disabled',
              'otp_disabled',
            }.contains(error.code)) {
              rethrow;
            }
          }
          if (!mounted) return;
          _codeSent(phone, _Step.verifyRecovery);
          return;
        case _Step.verifyRegistration:
          final verified = await auth.verifyOTP(
            phone: phone,
            token: token,
            type: OtpType.sms,
          );
          if (verified.session == null) throw StateError('No session');
        case _Step.verifyRecovery:
          final verified = await _recovery!.verifyOTP(
            phone: phone,
            token: token,
            type: OtpType.sms,
          );
          if (verified.session == null) throw StateError('No recovery session');
          if (!mounted) return;
          _go(_Step.newPassword);
          return;
        case _Step.newPassword:
          await _recovery!.updateUser(UserAttributes(password: password));
          await auth.signInWithPassword(phone: phone, password: password);
        case _Step.linkPhone:
          final user = auth.currentUser;
          if (user == null || user.phoneConfirmedAt != null) {
            throw StateError(
              'A signed-in account without a verified phone is required',
            );
          }
          await auth.updateUser(UserAttributes(phone: phone));
          if (!mounted) return;
          _codeSent(phone, _Step.verifyLink);
          return;
        case _Step.verifyLink:
          final userId = auth.currentUser?.id;
          if (userId == null) throw StateError('No signed-in account');
          final verified = await auth.verifyOTP(
            phone: phone,
            token: token,
            type: OtpType.phoneChange,
          );
          if (verified.user?.id != userId) throw StateError('Account changed');
          if (mounted) context.go(AppRoutes.profile);
          return;
      }
      if (mounted) context.go(widget.returnPath ?? AppRoutes.home);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = switch (_step) {
            _Step.signIn => _copy(
              'تأكد من رقم الهاتف وكلمة المرور.',
              'Check your phone and password.',
            ),
            _Step.verifyRegistration ||
            _Step.verifyRecovery ||
            _Step.verifyLink => _copy(
              'تعذّر التحقق من الرمز. تأكد منه وحاول مرة ثانية.',
              'Could not verify the code. Check it and try again.',
            ),
            _ => _copy(
              'تعذّر إكمال الطلب. حاول مرة ثانية.',
              'Could not complete the request. Try again.',
            ),
          };
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _restart(_Step step) {
    _destination = null;
    _recovery?.dispose();
    _recovery = null;
    _go(step);
  }

  @override
  Widget build(BuildContext context) {
    final needsPhone =
        _step == _Step.signIn ||
        _step == _Step.register ||
        _step == _Step.recover ||
        _step == _Step.linkPhone;
    final needsCode =
        _step == _Step.verifyRegistration ||
        _step == _Step.verifyRecovery ||
        _step == _Step.verifyLink;
    final needsPassword =
        _step == _Step.signIn ||
        _step == _Step.register ||
        _step == _Step.newPassword;
    final title = switch (_step) {
      _Step.signIn => _copy('الدخول برقم الهاتف', 'Sign in with phone'),
      _Step.register => _copy('إنشاء حساب', 'Create an account'),
      _Step.recover => _copy('استرجاع كلمة المرور', 'Reset password'),
      _Step.linkPhone => _copy(
        'ربط رقم الهاتف بحسابك',
        'Link your phone number',
      ),
      _Step.newPassword => _copy(
        'تعيين كلمة مرور جديدة',
        'Choose a new password',
      ),
      _ => _copy('أدخل رمز التحقق', 'Enter verification code'),
    };
    return AuthPage(
      title: title,
      subtitle: needsCode ? _destination : null,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (_error != null) AuthErrorText(message: _error),
            if (_notice != null) Text(_notice!),
            if (_step == _Step.register)
              AuthField(
                fieldKey: const Key('phone-name'),
                controller: _name,
                label: _copy('الاسم', 'Name'),
                validator: (value) => value!.trim().isEmpty
                    ? _copy('أدخل اسمك', 'Enter your name')
                    : null,
              ),
            if (needsPhone)
              AuthField(
                fieldKey: const Key('phone-number'),
                controller: _phone,
                label: _copy(
                  'رقم الهاتف الكويتي (+965)',
                  'Kuwait mobile number (+965)',
                ),
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                validator: (value) => kuwaitMobile(value ?? '') == null
                    ? _copy(
                        'أدخل رقمًا كويتيًا صحيحًا',
                        'Enter a valid Kuwait mobile number',
                      )
                    : null,
              ),
            if (needsPassword)
              AuthField(
                fieldKey: const Key('phone-password'),
                controller: _password,
                label: _copy('كلمة المرور', 'Password'),
                obscureText: true,
                keyboardType: _step == _Step.signIn
                    ? TextInputType.text
                    : TextInputType.number,
                validator: (value) {
                  final password = value ?? '';
                  if (_step == _Step.signIn) {
                    return password.isEmpty
                        ? _copy('أدخل كلمة المرور', 'Enter your password')
                        : null;
                  }
                  return password.length == 8 &&
                          RegExp(r'^[0-9]{8}$').hasMatch(password)
                      ? null
                      : _copy(
                          'أدخل ٨ أرقام فقط (0–9)',
                          'Enter exactly 8 digits (0–9)',
                        );
                },
              ),
            if (needsCode)
              AuthField(
                fieldKey: const Key('phone-code'),
                controller: _code,
                label: _copy('الرمز المكوّن من ٦ أرقام', 'Six-digit code'),
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                validator: (value) =>
                    !RegExp(
                      r'^\d{6}$',
                    ).hasMatch(toEnglishDigits(value?.trim() ?? ''))
                    ? _copy('أدخل ستة أرقام', 'Enter six digits')
                    : null,
              ),
            if (_step == _Step.register) ...[
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => context.push(AppRoutes.terms),
                    child: Text(_copy('الشروط', 'Terms')),
                  ),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.privacy),
                    child: Text(_copy('الخصوصية', 'Privacy')),
                  ),
                ],
              ),
              CheckboxListTile(
                value: _consent,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _consent = value ?? false),
                title: Text(
                  _copy(
                    'أوافق على الشروط وسياسة الخصوصية',
                    'I accept the terms and privacy policy',
                  ),
                ),
              ),
            ],
            AuthSubmitButton(
              label: switch (_step) {
                _Step.signIn => _copy('دخول', 'Sign in'),
                _Step.newPassword => _copy('حفظ ودخول', 'Save and sign in'),
                _Step.verifyRegistration ||
                _Step.verifyRecovery ||
                _Step.verifyLink => _copy('تحقق', 'Verify'),
                _ => _copy('إرسال الرمز', 'Send code'),
              },
              busy: _busy,
              onPressed: _submit,
            ),
            if (needsCode)
              TextButton(
                onPressed: _busy ? null : _resendCode,
                child: Text(_copy('إعادة إرسال الرمز', 'Resend code')),
              ),
            if (_step == _Step.signIn) ...[
              TextButton(
                onPressed: _busy
                    ? null
                    : () => context.push(
                        Uri(
                          path: AppRoutes.signIn,
                          queryParameters: {
                            'method': 'email',
                            if (widget.returnPath != null)
                              'next': widget.returnPath!,
                          },
                        ).toString(),
                      ),
                child: Text(_copy('الدخول بالإيميل', 'Sign in with email')),
              ),
              TextButton(
                onPressed: _busy ? null : () => _restart(_Step.register),
                child: Text(_copy('إنشاء حساب', 'Create an account')),
              ),
              TextButton(
                onPressed: _busy ? null : () => _restart(_Step.recover),
                child: Text(_copy('نسيت كلمة المرور', 'Forgot password')),
              ),
            ] else if (widget.mode != 'link')
              TextButton(
                onPressed: _busy ? null : () => _restart(_Step.signIn),
                child: Text(_copy('الرجوع للدخول', 'Back to sign in')),
              ),
          ],
        ),
      ),
    );
  }
}
