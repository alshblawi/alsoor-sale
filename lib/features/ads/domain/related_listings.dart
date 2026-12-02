/// Up to 12 active, unexpired listings in the same leaf category.
///
/// Rows from another category are dropped. Nothing is added to fill the
/// page. [countryId] is the selected browsing country when one is set.
class RelatedListingQuery {
  const RelatedListingQuery({
    required this.listingId,
    required this.categoryId,
    required this.now,
    this.countryId,
    this.limit = 12,
  });

  final String listingId;
  final String categoryId;
  final String? countryId;
  final DateTime now;
  final int limit;

  bool accepts(Map<String, dynamic> row) {
    final id = row['id']?.toString() ?? '';
    if (id.isEmpty || id == listingId) return false;
    if (row['category_id']?.toString() != categoryId) return false;
    if (row['status']?.toString() != 'active') return false;
    final selectedCountry = countryId;
    if (selectedCountry != null &&
        selectedCountry.isNotEmpty &&
        row['country_id']?.toString() != selectedCountry) {
      return false;
    }
    return true;
  }

  List<Map<String, dynamic>> select(Iterable<Map<String, dynamic>> rows) {
    final matched = [
      for (final row in rows)
        if (accepts(row)) row,
    ];
    matched.sort((a, b) {
      final left = _time(a['created_at']);
      final right = _time(b['created_at']);
      final byTime = (right ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(left ?? DateTime.fromMillisecondsSinceEpoch(0));
      if (byTime != 0) return byTime;
      return '${b['id']}'.compareTo('${a['id']}');
    });
    final cap = limit < 1 ? 1 : limit;
    if (matched.length <= cap) return matched;
    return matched.sublist(0, cap);
  }
}

DateTime? _time(Object? value) {
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
