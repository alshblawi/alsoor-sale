import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show Bidi;

/// Gives user content its own reading direction, independent of the UI.
class ContentText extends Text {
  ContentText(
    String data, {
    super.key,
    super.style,
    super.maxLines,
    super.overflow,
  }) : super(
         data,
         textAlign: TextAlign.start,
         textDirection: Bidi.startsWithRtl(data)
             ? TextDirection.rtl
             : Bidi.startsWithLtr(data)
             ? TextDirection.ltr
             : null,
       );
}
