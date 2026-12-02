import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/format/kuwait_clock.dart';

void main() {
  test('listing time is a 12-hour Kuwait clock with English digits', () {
    final morning = DateTime.utc(2026, 6, 1, 5, 30);
    final evening = DateTime.utc(2026, 6, 1, 17, 30);
    final noon = DateTime.utc(2026, 6, 1, 9, 6);
    final midnight = DateTime.utc(2026, 5, 31, 21, 6);

    expect(kuwaitListingTime(morning, arabic: false), '08:30 AM');
    expect(kuwaitListingTime(morning, arabic: true), '08:30 ص');
    expect(kuwaitListingTime(evening, arabic: false), '08:30 PM');
    expect(kuwaitListingTime(evening, arabic: true), '08:30 م');
    expect(kuwaitListingTime(noon, arabic: false), '12:06 PM');
    expect(kuwaitListingTime(noon, arabic: true), '12:06 م');
    expect(kuwaitListingTime(midnight, arabic: false), '12:06 AM');
    expect(kuwaitListingTime(midnight, arabic: true), '12:06 ص');
  });
}
