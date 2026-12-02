import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/format/english_digits.dart';

/// Mileage entry. The visible value uses commas. Callers store [digitsOnly].
class MileageField extends StatelessWidget {
  const MileageField({
    super.key,
    required this.controller,
    required this.decoration,
    required this.enabled,
    required this.validator,
  });

  final TextEditingController controller;
  final InputDecoration decoration;
  final bool enabled;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      inputFormatters: const [_MileageFormatter()],
      decoration: decoration,
      validator: validator,
    );
  }
}

class _MileageFormatter extends TextInputFormatter {
  const _MileageFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return formatMileageEditingValue(newValue);
  }
}
