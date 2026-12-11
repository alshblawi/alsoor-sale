import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/pump_app.dart';

void main() {
  const widths = <double>[320, 375, 390, 393, 402, 414, 428, 430, 440];
  const scales = <double>[1, 1.3, 3];

  for (final locale in ['en', 'ar']) {
    testWidgets('bottom labels stay inside the bar ($locale)', (tester) async {
      final labels = locale == 'ar'
          ? ['الرئيسية', 'الأقسام', 'أضف إعلان', 'المحادثات', 'حسابي']
          : ['Home', 'Categories', 'Add Ad', 'Chats', 'Profile'];
      final sizes = <Size>[
        for (final width in widths) Size(width, width < 360 ? 568 : 844),
        const Size(568, 320),
        const Size(844, 390),
        const Size(932, 430),
      ];

      for (final scale in scales) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        for (final size in sizes) {
          await pumpApp(
            tester,
            size: size,
            preferences: {'app.locale': locale},
          );
          expect(tester.takeException(), isNull, reason: '$size @$scale');
          _expectNavLabels(tester, labels, reason: '$locale $size @$scale');
        }
      }
    });
  }
}

void _expectNavLabels(
  WidgetTester tester,
  List<String> labels, {
  required String reason,
}) {
  final bar = find.byType(NavigationBar);
  final nav = tester.getRect(bar);
  final inset = MediaQuery.paddingOf(tester.element(bar)).bottom;
  final contentTop = nav.top;
  final contentBottom = nav.bottom - inset;
  final contentCenter = (contentTop + contentBottom) / 2;
  final slot = nav.width / labels.length;
  final rtl = Directionality.of(tester.element(bar)) == TextDirection.rtl;

  final boxes = <Rect>[];
  for (var i = 0; i < labels.length; i++) {
    final label = find.descendant(of: bar, matching: find.text(labels[i]));
    expect(label, findsOneWidget, reason: reason);
    final paragraph = tester.renderObject<RenderParagraph>(label);
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: '$reason ${labels[i]}',
    );
    final box = tester.getRect(label);
    boxes.add(box);
    expect(box.top, greaterThanOrEqualTo(contentTop - 0.5), reason: reason);
    expect(box.bottom, lessThanOrEqualTo(contentBottom + 0.5), reason: reason);
    expect(box.width, lessThanOrEqualTo(slot + 0.5), reason: reason);
    final slotCenter = rtl
        ? nav.right - slot * (i + 0.5)
        : nav.left + slot * (i + 0.5);
    expect((box.center.dx - slotCenter).abs(), lessThan(1.5), reason: reason);

    final icon = find.descendant(of: bar, matching: find.byType(Icon)).at(i);
    final iconBox = tester.getRect(icon);
    final groupCenter = (iconBox.top + box.bottom) / 2;
    expect(
      (groupCenter - contentCenter).abs(),
      lessThan(4),
      reason: '$reason ${labels[i]}',
    );
  }

  boxes.sort((a, b) => a.left.compareTo(b.left));
  for (var i = 0; i < boxes.length - 1; i++) {
    expect(
      boxes[i].right,
      lessThanOrEqualTo(boxes[i + 1].left + 0.5),
      reason: reason,
    );
  }

  // Outline tabs share a row; the selected glyph can sit ~1.5px higher from
  // the selection scale, and Add uses a shorter plate glyph.
  final iconTops = <double>[
    for (var i = 0; i < labels.length; i++)
      if (i != 2)
        tester
            .getRect(find.descendant(of: bar, matching: find.byType(Icon)).at(i))
            .top,
  ];
  final baseline = iconTops.first;
  for (final top in iconTops.skip(1)) {
    expect(top, closeTo(baseline, 2.0), reason: reason);
  }
}
