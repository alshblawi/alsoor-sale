import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/notifications/push_service.dart';

void main() {
  test('desktop tests do not treat Firebase as configured', () {
    expect(PushService.configured, isFalse);
  });

  test('an installation id stays stable for the same device', () {
    const stored = 'installation-phone-1';
    expect(PushService.installationIdFrom(stored, 'generated-id-value'), stored);
    expect(
      PushService.installationIdFrom('short', 'generated-id-value-1'),
      'generated-id-value-1',
    );
    expect(
      PushService.installationIdFrom(null, 'generated-id-value-2'),
      'generated-id-value-2',
    );
  });

  test('a generated installation id is accepted on the next launch', () {
    final generated = PushService.generateInstallationId();
    expect(generated, hasLength(32));
    expect(PushService.installationIdFrom(generated, 'other-generated-id'), generated);
  });
}
