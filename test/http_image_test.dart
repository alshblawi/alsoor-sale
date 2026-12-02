import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/shared/widgets/http_image.dart';

void main() {
  test('avatar urls reject blank and non-http values', () {
    expect(httpImageUrl(null), isNull);
    expect(httpImageUrl(''), isNull);
    expect(httpImageUrl('   '), isNull);
    expect(httpImageUrl('not a url'), isNull);
    expect(httpImageUrl('file:///tmp/a.jpg'), isNull);
    expect(httpImageUrl('https://cdn.test/a.jpg'), 'https://cdn.test/a.jpg');
    expect(httpAvatar(''), isNull);
    expect(httpAvatar('https://cdn.test/a.jpg'), isA<NetworkImage>());
  });
}
