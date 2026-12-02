import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/stores/domain/store_website.dart';

void main() {
  test('public store websites stay on the saved https address', () {
    expect(
      publicHttpsUrl('  https://Shop.Example/path?q=1  '),
      'https://shop.example/path?q=1',
    );
    expect(publicHttpsUrl('https://shop.example'), 'https://shop.example');
  });

  test('unsafe and private destinations are rejected', () {
    const rejected = [
      '',
      '   ',
      'http://shop.example',
      'javascript:alert(1)',
      'data:text/html,hi',
      'file:///tmp/store',
      'https://localhost/store',
      'https://shop.local',
      'https://printer.internal',
      'https://127.0.0.1',
      'https://10.1.2.3/admin',
      'https://192.168.1.9',
      'https://172.16.0.4',
      'https://169.254.1.1',
      'https://user:pass@shop.example',
      'https://[::1]/',
      'not a url',
      'https://shop',
    ];
    for (final value in rejected) {
      expect(publicHttpsUrl(value), isNull, reason: value);
    }
  });
}
