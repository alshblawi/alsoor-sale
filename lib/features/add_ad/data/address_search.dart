import 'dart:convert';

import 'package:http/http.dart' as http;

/// One address the seller can drop on the map.
class AddressSuggestion {
  const AddressSuggestion({
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  final String label;
  final double latitude;
  final double longitude;
}

/// Nominatim search and reverse geocoding.
///
/// OpenStreetMap's usage policy allows at most one request per second and
/// requires an identifying User-Agent. This client spaces requests and does
/// not send a query until the caller has already debounced typing.
/// https://operations.osmfoundation.org/policies/nominatim/
class NominatimAddressSearch {
  NominatimAddressSearch({http.Client? client, String? userAgent})
    : _client = client ?? http.Client(),
      _ownsClient = client == null,
      userAgent = userAgent ?? 'forsale/1.0 (com.alsoor.app)';

  final http.Client _client;
  final bool _ownsClient;
  final String userAgent;

  static const _minGap = Duration(milliseconds: 1100);
  Future<void> _tail = Future<void>.value();
  DateTime _earliest = DateTime.fromMillisecondsSinceEpoch(0);

  Future<List<AddressSuggestion>> search(
    String query, {
    required String languageCode,
  }) {
    final text = query.trim();
    if (text.length < 3) return Future.value(const []);
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'format': 'jsonv2',
      'addressdetails': '1',
      'limit': '5',
      'q': text,
    });
    return _send(uri, languageCode, parseNominatimSearch);
  }

  /// ISO 3166-1 alpha-2 country, upper case, or null when it is missing.
  Future<String?> countryCode(double latitude, double longitude) {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': latitude.toString(),
      'lon': longitude.toString(),
      'zoom': '3',
      'addressdetails': '1',
    });
    return _send(uri, 'en', _countryCode);
  }

  Future<AddressSuggestion?> reverse(
    double latitude,
    double longitude, {
    required String languageCode,
  }) {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': latitude.toString(),
      'lon': longitude.toString(),
      'zoom': '18',
    });
    return _send(uri, languageCode, parseNominatimReverse);
  }

  Future<T> _send<T>(
    Uri uri,
    String languageCode,
    T Function(Object? body) parse,
  ) {
    final scheduled = _tail.then((_) async {
      final wait = _earliest.difference(DateTime.now());
      if (wait > Duration.zero) await Future<void>.delayed(wait);
      _earliest = DateTime.now().add(_minGap);
      final response = await _client.get(
        uri,
        headers: {
          'User-Agent': userAgent,
          'Accept-Language': languageCode == 'ar' ? 'ar,en' : 'en,ar',
        },
      );
      if (response.statusCode != 200) {
        throw AddressSearchException(
          'Nominatim ${response.statusCode}: ${response.body}',
        );
      }
      return parse(jsonDecode(response.body));
    });
    _tail = scheduled.then((_) {}, onError: (_) {});
    return scheduled;
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}

class AddressSearchException implements Exception {
  const AddressSearchException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Parses a Nominatim `/search` JSON body.
List<AddressSuggestion> parseNominatimSearch(Object? body) {
  if (body is! List) return const [];
  final suggestions = <AddressSuggestion>[];
  for (final item in body) {
    final suggestion = _suggestion(item);
    if (suggestion != null) suggestions.add(suggestion);
  }
  return suggestions;
}

/// Parses a Nominatim `/reverse` JSON body. Null when the point has no label.
AddressSuggestion? parseNominatimReverse(Object? body) => _suggestion(body);

String? _countryCode(Object? body) {
  if (body is! Map) return null;
  final address = body['address'];
  if (address is! Map) return null;
  final code = address['country_code'];
  if (code is! String || code.trim().length != 2) return null;
  return code.trim().toUpperCase();
}

AddressSuggestion? _suggestion(Object? item) {
  if (item is! Map) return null;
  final label = item['display_name'];
  final latitude = double.tryParse('${item['lat']}');
  final longitude = double.tryParse('${item['lon']}');
  if (label is! String ||
      label.trim().isEmpty ||
      latitude == null ||
      longitude == null ||
      latitude < -90 ||
      latitude > 90 ||
      longitude < -180 ||
      longitude > 180) {
    return null;
  }
  return AddressSuggestion(
    label: label.trim(),
    latitude: latitude,
    longitude: longitude,
  );
}
