import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/location/application/browse_country.dart';

void main() {
  test('gcc points map to the smaller country before Saudi Arabia', () {
    expect(gccCountryCodeForPoint(29.37, 47.98), 'KW');
    expect(gccCountryCodeForPoint(25.20, 55.27), 'AE');
    expect(gccCountryCodeForPoint(26.07, 50.55), 'BH');
    expect(gccCountryCodeForPoint(24.45, 54.37), 'AE');
    expect(gccCountryCodeForPoint(24.71, 46.67), 'SA');
    expect(gccCountryCodeForPoint(30.04, 31.24), isNull);
  });

  test('manufacturing years are newest first and stop at the current year', () {
    final years = manufacturingYears(
      min: 1950,
      max: 2100,
      today: DateTime(2026, 11, 4),
    );
    expect(years.first, 2026);
    expect(years.last, 1950);
    expect(years, contains(2018));
    expect(years, isNot(contains(2027)));
    expect(
      manufacturingYears(
        min: 2010,
        max: 2018,
        selected: 2004,
        today: DateTime(2026),
      ),
      [2018, 2017, 2016, 2015, 2014, 2013, 2012, 2011, 2010, 2004],
    );
  });
}
