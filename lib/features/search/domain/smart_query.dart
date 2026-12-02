import 'dart:math' as math;

import '../../listings/domain/attribute_choices.dart';

/// A keyword search plus the filters a phrase can fill in today.
///
/// The words left after recognized phrases stay in [keywords] and are sent
/// as the normal `search_listings` text query.
class SmartQuery {
  const SmartQuery({
    this.keywords = '',
    this.categorySlug,
    this.countryCode,
    this.countryLabel,
    this.make,
    this.makeLabel,
    this.model,
    this.modelLabel,
    this.brand,
    this.brandLabel,
    this.year,
    this.minPrice,
    this.maxPrice,
  });

  final String keywords;
  final String? categorySlug;
  final String? countryCode;
  final String? countryLabel;
  final String? make;
  final String? makeLabel;
  final String? model;
  final String? modelLabel;
  final String? brand;
  final String? brandLabel;
  final int? year;
  final int? minPrice;
  final int? maxPrice;

  bool get hasFilters =>
      categorySlug != null ||
      countryCode != null ||
      make != null ||
      model != null ||
      brand != null ||
      year != null ||
      minPrice != null ||
      maxPrice != null;

  bool get isEmpty => keywords.isEmpty && !hasFilters;

  List<SmartChip> get chips => [
    if (categorySlug != null) SmartChip('category', categorySlug!),
    if (countryCode != null) SmartChip('country', countryLabel ?? countryCode!),
    if (make != null) SmartChip('make', makeLabel ?? make!),
    if (model != null) SmartChip('model', modelLabel ?? model!),
    if (brand != null) SmartChip('brand', brandLabel ?? brand!),
    if (year != null) SmartChip('year', '$year'),
    if (minPrice != null) SmartChip('minPrice', '$minPrice'),
    if (maxPrice != null) SmartChip('maxPrice', '$maxPrice'),
  ];

  SmartQuery without(String kind) {
    return SmartQuery(
      keywords: keywords,
      categorySlug: kind == 'category' ? null : categorySlug,
      countryCode: kind == 'country' ? null : countryCode,
      countryLabel: kind == 'country' ? null : countryLabel,
      make: kind == 'make' ? null : make,
      makeLabel: kind == 'make' ? null : makeLabel,
      model: kind == 'model' ? null : model,
      modelLabel: kind == 'model' ? null : modelLabel,
      brand: kind == 'brand' ? null : brand,
      brandLabel: kind == 'brand' ? null : brandLabel,
      year: kind == 'year' ? null : year,
      minPrice: kind == 'minPrice' ? null : minPrice,
      maxPrice: kind == 'maxPrice' ? null : maxPrice,
    );
  }

  /// Reads Arabic, English, and common Gulf phrases into existing filters.
  static SmartQuery parse(String input) {
    final text = normalizeSearchText(input);
    if (text.isEmpty) return const SmartQuery();
    final marks = List<bool>.filled(text.length, false);
    final draft = _Draft();
    _takePrices(text, marks, draft);
    _takeYear(text, marks, draft);
    var index = 0;
    while (index < text.length) {
      if (text[index] == ' ' || marks[index]) {
        index += 1;
        continue;
      }
      final phrase = _phraseAt(text, index, marks);
      if (phrase == null) {
        index += 1;
        continue;
      }
      phrase.apply(draft, phrase.text);
      for (var i = index; i < index + phrase.text.length; i++) {
        marks[i] = true;
      }
      index += phrase.text.length;
    }
    if (draft.make != null && draft.categorySlug == null) {
      draft.categorySlug = 'vehicles';
    }
    if (draft.brand != null && draft.categorySlug == null) {
      draft.categorySlug = 'electronics';
    }
    return SmartQuery(
      keywords: _keywords(text, marks),
      categorySlug: draft.categorySlug,
      countryCode: draft.countryCode,
      countryLabel: draft.countryLabel,
      make: draft.make,
      makeLabel: draft.makeLabel,
      model: draft.model,
      modelLabel: draft.modelLabel,
      brand: draft.brand,
      brandLabel: draft.brandLabel,
      year: draft.year,
      minPrice: draft.minPrice,
      maxPrice: draft.maxPrice,
    );
  }
}

class SmartChip {
  const SmartChip(this.kind, this.label);

  final String kind;
  final String label;
}

/// Folds Arabic and English spelling into one searchable form.
String normalizeSearchText(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    final arabicDigit = arabic.indexOf(char);
    if (arabicDigit >= 0) {
      buffer.write(arabicDigit);
      continue;
    }
    final persianDigit = persian.indexOf(char);
    if (persianDigit >= 0) {
      buffer.write(persianDigit);
      continue;
    }
    buffer.write(char);
  }
  var text = buffer.toString().toLowerCase();
  text = text.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
  text = text
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');
  text = text.replaceAll(RegExp(r'[^0-9a-z\u0600-\u06FF]+'), ' ');
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Great-circle distance in kilometres. Used only to filter pins already
/// loaded for the selected country.
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const earth = 6371.0;
  double rad(double degrees) => degrees * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return earth * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

final class _Draft {
  String? categorySlug;
  String? countryCode;
  String? countryLabel;
  String? make;
  String? makeLabel;
  String? model;
  String? modelLabel;
  String? brand;
  String? brandLabel;
  int? year;
  int? minPrice;
  int? maxPrice;
}

final class _Phrase {
  const _Phrase(this.text, this.apply);

  final String text;
  final void Function(_Draft draft, String label) apply;
}

List<_Phrase>? _phrases;

List<_Phrase> get _phraseList {
  final cached = _phrases;
  if (cached != null) return cached;
  final built = <_Phrase>[];
  final seen = <String>{};
  void add(String raw, void Function(_Draft draft, String label) apply) {
    final text = normalizeSearchText(raw);
    if (text.isEmpty || text == 'other' || text == 'اخري' || !seen.add(text)) {
      return;
    }
    built.add(_Phrase(text, apply));
  }

  void category(String slug, List<String> names) {
    for (final name in names) {
      add(name, (draft, _) => draft.categorySlug = slug);
    }
  }

  category('vehicles', [
    'car',
    'cars',
    'vehicle',
    'vehicles',
    'سيارة',
    'سيارات',
    'موتر',
    'مركبه',
  ]);
  category('real-estate', [
    'apartment',
    'villa',
    'land',
    'property',
    'real estate',
    'شقه',
    'فيلا',
    'عقار',
    'عقارات',
    'ارض',
    'بيت',
  ]);
  category('electronics', [
    'phone',
    'mobile',
    'laptop',
    'جوال',
    'موبايل',
    'تلفون',
    'هاتف',
    'لابتوب',
    'games',
    'playstation',
    'xbox',
    'العاب',
  ]);
  category('fashion-toys', [
    'toys',
    'toy',
    'ألعاب الأطفال',
    'العاب اطفال',
  ]);
  category('furniture', ['furniture', 'sofa', 'اثاث', 'كنب']);
  category('jobs', ['job', 'jobs', 'وظيفه', 'وظائف']);
  category('services', ['service', 'services', 'خدمه', 'خدمات']);
  category('fashion-family', [
    'clothes',
    'fashion',
    'ملابس',
    'فستان',
    'men',
    'mens',
    'رجال',
    'women',
    'womens',
    'نساء',
    'kids',
    'children',
    'اطفال',
  ]);
  category('animals', ['pet', 'pets', 'حيوان', 'حيوانات']);
  category('sports', ['sports', 'رياضه']);
  category('camping', ['camping', 'تخييم']);
  category('education', ['course', 'courses', 'تعليم', 'دوره']);
  category('gifts', ['gift', 'gifts', 'هديه', 'هدايا']);
  category('contracting', ['contractor', 'contracting', 'مقاول', 'مقاولات']);

  void country(String code, List<String> names) {
    for (final name in names) {
      add(name, (draft, label) {
        draft.countryCode = code;
        draft.countryLabel = label;
      });
    }
  }

  country('KW', ['kuwait', 'الكويت', 'كويت']);
  country('SA', [
    'saudi',
    'saudi arabia',
    'riyadh',
    'jeddah',
    'السعوديه',
    'السعودي',
    'الرياض',
    'جده',
  ]);
  country('AE', [
    'uae',
    'emirates',
    'dubai',
    'abu dhabi',
    'الامارات',
    'دبي',
    'ابو ظبي',
    'ابوظبي',
  ]);
  country('QA', ['qatar', 'doha', 'قطر', 'الدوحه']);
  country('BH', ['bahrain', 'manama', 'البحرين', 'المنامه']);
  country('OM', ['oman', 'muscat', 'عمان', 'مسقط']);

  for (final choice in attributeChoices(
    categorySlug: 'vehicles',
    key: 'make',
  )) {
    for (final label in [choice.value, choice.labelEn, choice.labelAr]) {
      add(label, (draft, shown) {
        draft.make = choice.value;
        draft.makeLabel = shown;
        draft.categorySlug ??= 'vehicles';
      });
    }
  }
  add('تويوته', (draft, shown) {
    draft.make = 'toyota';
    draft.makeLabel = shown;
    draft.categorySlug ??= 'vehicles';
  });
  for (final entry in const ['toyota', 'nissan', 'other']) {
    for (final choice in attributeChoices(
      categorySlug: 'vehicles',
      key: 'model',
      make: entry,
    )) {
      for (final label in [choice.value, choice.labelEn, choice.labelAr]) {
        add(label, (draft, shown) {
          draft.model = choice.value;
          draft.modelLabel = shown;
          draft.categorySlug ??= 'vehicles';
        });
      }
    }
  }
  add('لاندكروزر', (draft, shown) {
    draft.model = 'land-cruiser';
    draft.modelLabel = shown;
    draft.categorySlug ??= 'vehicles';
  });
  for (final choice in attributeChoices(
    categorySlug: 'electronics',
    key: 'brand',
  )) {
    for (final label in [choice.value, choice.labelEn, choice.labelAr]) {
      add(label, (draft, shown) {
        draft.brand = choice.value;
        draft.brandLabel = shown;
        draft.categorySlug ??= 'electronics';
      });
    }
  }
  built.sort((a, b) => b.text.length.compareTo(a.text.length));
  return _phrases = built;
}

_Phrase? _phraseAt(String text, int index, List<bool> marks) {
  for (final phrase in _phraseList) {
    final end = index + phrase.text.length;
    if (end > text.length || !text.startsWith(phrase.text, index)) continue;
    final before = index == 0 || text[index - 1] == ' ';
    final after = end == text.length || text[end] == ' ';
    if (!before || !after) continue;
    var blocked = false;
    for (var i = index; i < end; i++) {
      if (marks[i]) blocked = true;
    }
    if (!blocked) return phrase;
  }
  return null;
}

void _takePrices(String text, List<bool> marks, _Draft draft) {
  final range = RegExp(r'(?:من|from|بين)\s+(\d+)\s+(?:الي|و|to)\s+(\d+)');
  final under = RegExp(
    r'(?:تحت|اقل من|under|below|less than)\s+(?:ال\s+)?(\d+)',
  );
  final over = RegExp(
    r'(?:فوق|اكثر من|over|above|more than)\s+(?:ال\s+)?(\d+)',
  );
  for (final match in range.allMatches(text)) {
    _mark(marks, match.start, match.end);
    final first = int.parse(match.group(1)!);
    final second = int.parse(match.group(2)!);
    draft.minPrice = math.min(first, second);
    draft.maxPrice = math.max(first, second);
  }
  for (final match in under.allMatches(text)) {
    if (_marked(marks, match.start, match.end)) continue;
    _mark(marks, match.start, match.end);
    draft.maxPrice = int.parse(match.group(1)!);
  }
  for (final match in over.allMatches(text)) {
    if (_marked(marks, match.start, match.end)) continue;
    _mark(marks, match.start, match.end);
    draft.minPrice = int.parse(match.group(1)!);
  }
}

void _takeYear(String text, List<bool> marks, _Draft draft) {
  final years = RegExp(r'(?:19|20)\d{2}');
  final ceiling = DateTime.now().year + 1;
  for (final match in years.allMatches(text)) {
    if (_marked(marks, match.start, match.end)) continue;
    final before = match.start == 0 || text[match.start - 1] == ' ';
    final after = match.end == text.length || text[match.end] == ' ';
    if (!before || !after) continue;
    final year = int.parse(match.group(0)!);
    if (year < 1950 || year > ceiling) continue;
    draft.year ??= year;
    _mark(marks, match.start, match.end);
  }
}

bool _marked(List<bool> marks, int start, int end) {
  for (var i = start; i < end; i++) {
    if (marks[i]) return true;
  }
  return false;
}

void _mark(List<bool> marks, int start, int end) {
  for (var i = start; i < end; i++) {
    marks[i] = true;
  }
}

const _stopWords = {
  'a',
  'an',
  'the',
  'in',
  'of',
  'for',
  'to',
  'and',
  'on',
  'في',
  'و',
  'من',
  'علي',
  'الى',
  'الي',
  'ابي',
  'ابغى',
  'ابغي',
  'اريد',
  'دور',
  'عندكم',
  'لو',
  'سمحت',
  'يا',
  'ريت',
  'اعلان',
  'اعلانات',
  'listing',
  'listings',
};

String _keywords(String text, List<bool> marks) {
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    buffer.write(marks[i] ? ' ' : text[i]);
  }
  final words = buffer.toString().split(RegExp(r'\s+')).where((word) {
    return word.isNotEmpty && !_stopWords.contains(word);
  });
  return words.join(' ');
}
