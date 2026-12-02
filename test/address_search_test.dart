import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/add_ad/data/address_search.dart';

void main() {
  test('Nominatim results keep a label and coordinates', () {
    final results = parseNominatimSearch([
      {'display_name': 'الكويت, Kuwait', 'lat': '29.3759', 'lon': '47.9774'},
      {'display_name': 'missing coordinates', 'lat': 'north', 'lon': '1'},
      {'error': 'Unable to geocode'},
    ]);

    expect(results, hasLength(1));
    expect(results.single.label, 'الكويت, Kuwait');
    expect(results.single.latitude, 29.3759);
    expect(results.single.longitude, 47.9774);
    expect(
      parseNominatimReverse({
        'display_name': 'Salmiya, Kuwait',
        'lat': '29.333',
        'lon': '48.076',
      })?.label,
      'Salmiya, Kuwait',
    );
    expect(parseNominatimReverse({'error': 'Unable to geocode'}), isNull);
  });
}
