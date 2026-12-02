import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Clock for the signup code window. Tests replace [now].
class SignupVerificationClock {
  static DateTime Function() now = DateTime.now;
}

/// One unfinished email-code registration on this device.
///
/// The signup email itself is not a resend. Five further sends are allowed.
/// A wrong code can be tried five times. Both limits survive a restart.
class SignupVerification {
  const SignupVerification({
    required this.email,
    required this.sentAt,
    required this.resendAt,
    this.resends = 0,
    this.attempts = 0,
    this.awaiting = true,
  });

  static const storageKey = 'auth.signup_verification';
  static const otpSessionKey = 'auth.signup_otp_session';
  static const cooldown = Duration(seconds: 60);
  static const lifetime = Duration(hours: 1);
  static const maxAttempts = 5;
  static const maxResends = 5;

  final String email;
  final DateTime sentAt;
  final DateTime resendAt;
  final int resends;
  final int attempts;
  final bool awaiting;

  bool get shouldResume => awaiting && email.trim().isNotEmpty;

  bool get codeExpired =>
      !SignupVerificationClock.now().isBefore(sentAt.add(lifetime));

  bool get attemptsLocked => attempts >= maxAttempts;

  bool get resendsExhausted => resends >= maxResends && !codeExpired;

  int waitSeconds([DateTime? now]) {
    final clock = now ?? SignupVerificationClock.now();
    final left = resendAt.difference(clock).inSeconds;
    return left > 0 ? left : 0;
  }

  bool get canResend => waitSeconds() == 0 && !resendsExhausted;

  /// A code was just issued by registration.
  factory SignupVerification.issued(String email) {
    final now = SignupVerificationClock.now();
    return SignupVerification(
      email: email.trim(),
      sentAt: now,
      resendAt: now.add(cooldown),
    );
  }

  /// The sign-in screen opened verification without issuing a new code.
  factory SignupVerification.waiting(String email) {
    final now = SignupVerificationClock.now();
    return SignupVerification(email: email.trim(), sentAt: now, resendAt: now);
  }

  SignupVerification copyWith({
    DateTime? sentAt,
    DateTime? resendAt,
    int? resends,
    int? attempts,
    bool? awaiting,
  }) {
    return SignupVerification(
      email: email,
      sentAt: sentAt ?? this.sentAt,
      resendAt: resendAt ?? this.resendAt,
      resends: resends ?? this.resends,
      attempts: attempts ?? this.attempts,
      awaiting: awaiting ?? this.awaiting,
    );
  }

  SignupVerification sentAgain() {
    final now = SignupVerificationClock.now();
    final freshSeries = resends >= maxResends && codeExpired;
    return copyWith(
      sentAt: now,
      resendAt: now.add(cooldown),
      resends: freshSeries ? 1 : resends + 1,
      attempts: 0,
      awaiting: true,
    );
  }

  SignupVerification failedAttempt() => copyWith(attempts: attempts + 1);

  SignupVerification holdResend() {
    return copyWith(resendAt: SignupVerificationClock.now().add(cooldown));
  }

  Map<String, Object> toJson() {
    return {
      'email': email,
      'sentAt': sentAt.millisecondsSinceEpoch,
      'resendAt': resendAt.millisecondsSinceEpoch,
      'resends': resends,
      'attempts': attempts,
      'awaiting': awaiting,
    };
  }

  static SignupVerification? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      final email = json['email'];
      final sent = json['sentAt'];
      final resend = json['resendAt'];
      if (email is! String || email.trim().isEmpty) return null;
      if (sent is! int || resend is! int) return null;
      return SignupVerification(
        email: email.trim(),
        sentAt: DateTime.fromMillisecondsSinceEpoch(sent),
        resendAt: DateTime.fromMillisecondsSinceEpoch(resend),
        resends: json['resends'] is int ? json['resends'] as int : 0,
        attempts: json['attempts'] is int ? json['attempts'] as int : 0,
        awaiting: json['awaiting'] != false,
      );
    } catch (_) {
      return null;
    }
  }
}

class SignupVerificationStore {
  const SignupVerificationStore._();

  static SignupVerification? read(SharedPreferences preferences) {
    return SignupVerification.decode(
      preferences.getString(SignupVerification.storageKey),
    );
  }

  static Future<void> save(
    SharedPreferences preferences,
    SignupVerification verification,
  ) {
    return preferences.setString(
      SignupVerification.storageKey,
      jsonEncode(verification.toJson()),
    );
  }

  static Future<void> clear(SharedPreferences preferences) {
    return preferences.remove(SignupVerification.storageKey);
  }

  static bool hasOtpSession(SharedPreferences preferences) {
    return preferences.getBool(SignupVerification.otpSessionKey) ?? false;
  }

  static Future<void> keepOtpSession(SharedPreferences preferences) {
    return preferences.setBool(SignupVerification.otpSessionKey, true);
  }

  static Future<void> clearOtpSession(SharedPreferences preferences) {
    return preferences.remove(SignupVerification.otpSessionKey);
  }

  /// A resend replaces the code. The verify screen must wait on that code.
  static Future<void> noteResend(
    SharedPreferences preferences,
    String email,
  ) async {
    final current = read(preferences);
    final trimmed = email.trim();
    final next = current != null && current.email == trimmed
        ? current.sentAgain()
        : SignupVerification.issued(trimmed);
    await save(preferences, next);
  }
}
