import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/admin/domain/user_number_query.dart';

void main() {
  test('user number search keeps the stored integer', () {
    expect(exactUserNumber('1042'), 1042);
    expect(exactUserNumber(' 001042 '), 1042);
    expect(exactUserNumber('٠٠١٠٤٢'), 1042);
    expect(exactUserNumber('0'), isNull);
    expect(exactUserNumber('000'), isNull);
    expect(exactUserNumber('1042a'), isNull);
    expect(exactUserNumber('user@example.com'), isNull);
    expect(exactUserNumber(''), isNull);
    expect(exactUserNumber('9223372036854775808'), isNull);
  });
}
