import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/signup_verification.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final start = DateTime.utc(2026, 11, 17, 12);

  setUp(() {
    SignupVerificationClock.now = () => start;
  });

  tearDown(() {
    SignupVerificationClock.now = DateTime.now;
  });

  test('a fresh code waits a minute and expires after an hour', () {
    final issued = SignupVerification.issued('ada@example.com');
    expect(issued.waitSeconds(), 60);
    expect(issued.canResend, isFalse);
    expect(issued.codeExpired, isFalse);

    SignupVerificationClock.now = () => start.add(const Duration(seconds: 60));
    expect(issued.canResend, isTrue);

    SignupVerificationClock.now = () => start.add(const Duration(hours: 1));
    expect(issued.codeExpired, isTrue);
    expect(issued.canResend, isTrue);
  });

  test('five wrong codes and five resends are the limit', () {
    var record = SignupVerification.issued('ada@example.com');
    for (var attempt = 0; attempt < SignupVerification.maxAttempts; attempt++) {
      record = record.failedAttempt();
    }
    expect(record.attemptsLocked, isTrue);

    SignupVerificationClock.now = () => start.add(const Duration(seconds: 60));
    for (var send = 0; send < SignupVerification.maxResends; send++) {
      expect(record.canResend, isTrue);
      record = record.sentAgain();
      expect(record.attempts, 0);
      SignupVerificationClock.now = () => record.resendAt;
    }
    expect(record.resends, SignupVerification.maxResends);
    expect(record.resendsExhausted, isTrue);
    expect(record.canResend, isFalse);

    SignupVerificationClock.now = () =>
        record.sentAt.add(SignupVerification.lifetime);
    expect(record.canResend, isTrue);
    final again = record.sentAgain();
    expect(again.resends, 1);
  });

  test('the pending code survives a restart until it is cleared', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final issued = SignupVerification.issued('ada@example.com');
    await SignupVerificationStore.save(preferences, issued);

    final restored = SignupVerificationStore.read(preferences);
    expect(restored?.email, 'ada@example.com');
    expect(restored?.shouldResume, isTrue);
    expect(restored?.waitSeconds(), 60);

    final paused = restored!.copyWith(awaiting: false);
    await SignupVerificationStore.save(preferences, paused);
    expect(SignupVerificationStore.read(preferences)?.shouldResume, isFalse);

    await SignupVerificationStore.clear(preferences);
    expect(SignupVerificationStore.read(preferences), isNull);
    expect(SignupVerification.decode('not-json'), isNull);
  });
}
