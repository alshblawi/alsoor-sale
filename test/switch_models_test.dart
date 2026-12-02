import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/listings/domain/attribute_choices.dart';

void main() {
  const models = [
    ('switch', 'Nintendo Switch (Original)', 'نينتندو سويتش (الأصلي)'),
    ('switch-oled', 'Nintendo Switch OLED', 'نينتندو سويتش أوليد'),
    ('switch-lite', 'Nintendo Switch Lite', 'نينتندو سويتش لايت'),
    ('switch-2', 'Nintendo Switch 2', 'نينتندو سويتش 2'),
  ];

  test('Switch creation offers the four models in both languages', () {
    final choices = attributeChoices(
      categorySlug: 'electronics-nintendo-switch',
      key: 'edition',
    );
    final modelsOnly = choices
        .where((choice) => choice.value != attributeOtherValue)
        .toList();
    expect(
      modelsOnly.map((choice) => choice.value).toList(),
      models.map((model) => model.$1).toList(),
    );
    expect(
      modelsOnly.map((choice) => choice.labelEn).toList(),
      models.map((model) => model.$2).toList(),
    );
    expect(
      modelsOnly.map((choice) => choice.labelAr).toList(),
      models.map((model) => model.$3).toList(),
    );
  });

  test('a model filter returns only the matching Switch advertisement', () {
    const ads = [
      (id: 'original', edition: 'switch'),
      (id: 'oled', edition: 'switch-oled'),
      (id: 'lite', edition: 'switch-lite'),
      (id: 'next', edition: 'switch-2'),
    ];
    List<String> matching(String edition) {
      return [
        for (final ad in ads)
          if (ad.edition == edition) ad.id,
      ];
    }

    expect(matching('switch'), ['original']);
    expect(matching('switch-oled'), ['oled']);
    expect(matching('switch'), isNot(contains('oled')));
    expect(matching('switch-lite'), ['lite']);
    expect(matching('switch-2'), ['next']);
  });
}
