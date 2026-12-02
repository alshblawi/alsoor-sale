import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_links.dart';

enum AuthFailureKind {
  notConfigured,
  invalidCredentials,
  emailNotConfirmed,
  emailAlreadyInUse,
  weakPassword,
  rateLimited,
  network,
  sessionMissing,
  samePassword,
  linkExpired,
  otpInvalid,
  otpExpired,
  otpUsed,
  sameDeviceRequired,
  signupDisabled,
  accountRestricted,
  profileUnavailable,
  legalConsentRequired,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.kind, {this.code, this.message});

  final AuthFailureKind kind;
  final String? code;
  final String? message;

  /// Maps a Supabase Auth or PostgREST error. Never reports success.
  factory AuthFailure.from(Object error) {
    if (error is AuthFailure) return error;
    if (error is AuthWeakPasswordException) {
      return AuthFailure(
        AuthFailureKind.weakPassword,
        code: error.code,
        message: error.message,
      );
    }
    if (error is AuthException) {
      return _fromAuthException(error);
    }
    if (error is PostgrestException) {
      return _fromPostgrest(error);
    }
    final text = error.toString();
    if (text.contains('SocketException') ||
        text.contains('ClientException') ||
        text.contains('Failed host lookup') ||
        text.contains('NetworkException')) {
      return AuthFailure(AuthFailureKind.network, message: text);
    }
    return AuthFailure(AuthFailureKind.unknown, message: text);
  }

  static AuthFailure? fromCallbackUri(Uri uri) {
    final params = AuthLinks.parameters(uri);
    final code = params['error_code'] ?? params['error'];
    final message = params['error_description'];
    if ((code == null || code.isEmpty) &&
        (message == null || message.isEmpty)) {
      return null;
    }
    return AuthFailure.from(
      AuthException(message ?? code ?? 'Auth callback failed', code: code),
    );
  }

  @override
  String toString() => 'AuthFailure($kind, code: $code)';
}

/// Maps a signup `verifyOTP` error. A wrong code is not treated as success.
AuthFailure signupOtpFailure(AuthException error) {
  final code = (error.code ?? '').toLowerCase();
  final message = error.message.toLowerCase();
  if (code.contains('rate') || message.contains('rate limit')) {
    return AuthFailure(
      AuthFailureKind.rateLimited,
      code: error.code,
      message: error.message,
    );
  }
  if (error is AuthRetryableFetchException ||
      message.contains('timeout') ||
      message.contains('timed out') ||
      message.contains('network') ||
      message.contains('socket') ||
      message.contains('failed host lookup') ||
      message.contains('connection')) {
    return AuthFailure(
      AuthFailureKind.network,
      code: error.code,
      message: error.message,
    );
  }
  if (message.contains('already been used') ||
      message.contains('already used') ||
      message.contains('already consumed')) {
    return AuthFailure(
      AuthFailureKind.otpUsed,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'otp_expired' ||
      code == 'flow_state_expired' ||
      message.contains('expired')) {
    return AuthFailure(
      AuthFailureKind.otpExpired,
      code: error.code,
      message: error.message,
    );
  }
  if (message.contains('invalid')) {
    return AuthFailure(
      AuthFailureKind.otpInvalid,
      code: error.code,
      message: error.message,
    );
  }
  return AuthFailure(
    AuthFailureKind.otpInvalid,
    code: error.code,
    message: error.message,
  );
}

AuthFailure _fromAuthException(AuthException error) {
  final code = error.code ?? '';
  final message = error.message.toLowerCase();

  if (code == 'email_not_confirmed' ||
      message.contains('email not confirmed')) {
    return AuthFailure(
      AuthFailureKind.emailNotConfirmed,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'invalid_credentials' ||
      message.contains('invalid login credentials')) {
    return AuthFailure(
      AuthFailureKind.invalidCredentials,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'user_already_exists' ||
      code == 'email_exists' ||
      message.contains('already registered')) {
    return AuthFailure(
      AuthFailureKind.emailAlreadyInUse,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'weak_password') {
    return AuthFailure(
      AuthFailureKind.weakPassword,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'over_request_rate_limit' ||
      code == 'over_email_send_rate_limit' ||
      code == 'over_sms_send_rate_limit') {
    return AuthFailure(
      AuthFailureKind.rateLimited,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'session_expired' ||
      code == 'session_not_found' ||
      code == 'refresh_token_not_found' ||
      error is AuthSessionMissingException) {
    return AuthFailure(
      AuthFailureKind.sessionMissing,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'same_password') {
    return AuthFailure(
      AuthFailureKind.samePassword,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'otp_expired' ||
      code == 'flow_state_expired' ||
      code == 'flow_state_not_found') {
    return AuthFailure(
      AuthFailureKind.linkExpired,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'bad_code_verifier' ||
      message.contains('code verifier could not be found')) {
    return AuthFailure(
      AuthFailureKind.sameDeviceRequired,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'signup_disabled') {
    return AuthFailure(
      AuthFailureKind.signupDisabled,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'legal_consent_required' ||
      message.contains('legal_consent_required')) {
    return AuthFailure(
      AuthFailureKind.legalConsentRequired,
      code: error.code,
      message: error.message,
    );
  }
  if (code == 'user_banned' || message.contains('account_restricted')) {
    return AuthFailure(
      AuthFailureKind.accountRestricted,
      code: error.code,
      message: error.message,
    );
  }
  if (error is AuthRetryableFetchException) {
    return AuthFailure(
      AuthFailureKind.network,
      code: error.code,
      message: error.message,
    );
  }
  return AuthFailure(
    AuthFailureKind.unknown,
    code: error.code,
    message: error.message,
  );
}

AuthFailure _fromPostgrest(PostgrestException error) {
  if (error.code == '42501' ||
      (error.message.contains('account_restricted')) ||
      error.message.contains('not_authenticated')) {
    return AuthFailure(
      AuthFailureKind.accountRestricted,
      code: error.code,
      message: error.message,
    );
  }
  return AuthFailure(
    AuthFailureKind.profileUnavailable,
    code: error.code,
    message: error.message,
  );
}
