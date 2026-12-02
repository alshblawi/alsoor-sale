import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/format/english_digits.dart';

void main() {
  test('arabic and persian digits become english digits', () {
    expect(toEnglishDigits('١٢٣٤٥٦٧٨٩٠'), '1234567890');
    expect(toEnglishDigits('۱۲۳'), '123');
    expect(digitsOnly('١٠٠٬٠٠٠'), '100000');
  });

  test('mileage is stored without commas and the caret stays put', () {
    expect(formatGroupedInteger('100000'), '100,000');
    expect(digitsOnly('100,000'), '100000');

    final next = formatMileageEditingValue(
      const TextEditingValue(
        text: '100000',
        selection: TextSelection.collapsed(offset: 4),
      ),
    );
    expect(next.text, '100,000');
    expect(next.selection.extentOffset, 5);
  });
}
