import 'package:flutter/material.dart';

/// Brings the first invalid form field into view after [FormState.validate].
void revealFirstInvalidField(FormState form) {
  final invalid = <FormFieldState<dynamic>>[];
  void visit(Element element) {
    final state = element is StatefulElement ? element.state : null;
    if (state is FormFieldState<dynamic> && state.hasError) {
      invalid.add(state);
    }
    element.visitChildElements(visit);
  }

  form.context.visitChildElements(visit);
  if (invalid.isEmpty) return;
  Scrollable.ensureVisible(
    invalid.first.context,
    alignment: 0.2,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );
}
