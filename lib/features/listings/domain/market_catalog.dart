/// A row that can be inserted in `market_catalog` after the app ships.
class MarketCatalogRow {
  const MarketCatalogRow({
    required this.family,
    required this.attributeKey,
    required this.parentValue,
    required this.value,
    required this.labelEn,
    required this.labelAr,
    this.sortOrder = 0,
    this.isActive = true,
  });

  final String family;
  final String attributeKey;
  final String parentValue;
  final String value;
  final String labelEn;
  final String labelAr;
  final int sortOrder;
  final bool isActive;

  factory MarketCatalogRow.fromJson(Map<String, dynamic> json) {
    return MarketCatalogRow(
      family: '${json['family'] ?? ''}',
      attributeKey: '${json['attribute_key'] ?? ''}',
      parentValue: '${json['parent_value'] ?? ''}',
      value: '${json['value'] ?? ''}',
      labelEn: '${json['label_en'] ?? ''}',
      labelAr: '${json['label_ar'] ?? ''}',
      sortOrder: json['sort_order'] is int ? json['sort_order'] as int : 0,
      isActive: json['is_active'] != false,
    );
  }
}

/// Remote additions merged onto the bundled catalog.
///
/// A missing table leaves this empty. The bundled lists still work.
class MarketCatalog {
  static List<MarketCatalogRow> remote = const [];

  static void replaceRemote(List<MarketCatalogRow> rows) {
    final active = [
      for (final row in rows)
        if (row.isActive &&
            row.family.isNotEmpty &&
            row.attributeKey.isNotEmpty &&
            row.value.isNotEmpty &&
            row.labelEn.isNotEmpty &&
            row.labelAr.isNotEmpty)
          row,
    ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    remote = active;
  }

  static void debugReset() => remote = const [];
}

/// Case-insensitive partial match, including Arabic letter variants.
bool catalogQueryMatches(String query, String label, String value) {
  final folded = foldCatalogQuery(query);
  if (folded.isEmpty) return true;
  return foldCatalogQuery(label).contains(folded) ||
      foldCatalogQuery(value).contains(folded);
}

String foldCatalogQuery(String value) {
  var text = value.trim().toLowerCase();
  text = text.replaceAll(RegExp(r'[\u064B-\u0652\u0670]'), '');
  const folded = {
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ى': 'ي',
    'ة': 'ه',
    'ؤ': 'و',
    'ئ': 'ي',
  };
  text = text.split('').map((char) => folded[char] ?? char).join();
  return text;
}
