import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// One Arabic-capable face. Device faces fall back to the bundled Tajawal.
enum StoryTypeface { tajawal, manrope, geeza, damascus, kufi }

/// Layout stored with a story. Existing plain-text stories use [standard].
class StoryDesign {
  const StoryDesign({
    this.typeface = StoryTypeface.tajawal,
    this.size = 28,
    this.bold = false,
    this.align = TextAlign.center,
    this.text = const Color(0xFFFFFFFF),
    this.background = const Color(0xFF0E1C2F),
    this.gradient,
    this.highlight,
    this.dx = 0,
    this.dy = 0,
  });

  static const standard = StoryDesign();
  static const separator = '\u001e';

  final StoryTypeface typeface;
  final double size;
  final bool bold;
  final TextAlign align;
  final Color text;
  final Color background;
  final List<Color>? gradient;
  final Color? highlight;
  final double dx;
  final double dy;

  bool get isStandard =>
      typeface == StoryTypeface.tajawal &&
      size == 28 &&
      !bold &&
      align == TextAlign.center &&
      text.toARGB32() == 0xFFFFFFFF &&
      background.toARGB32() == 0xFF0E1C2F &&
      gradient == null &&
      highlight == null &&
      dx == 0 &&
      dy == 0;

  String get family => switch (typeface) {
    StoryTypeface.tajawal => AppTheme.arabicFont,
    StoryTypeface.manrope => AppTheme.englishFont,
    StoryTypeface.geeza => 'Geeza Pro',
    StoryTypeface.damascus => 'Damascus',
    StoryTypeface.kufi => 'Diwan Kufi',
  };

  TextStyle style() {
    return TextStyle(
      fontFamily: family,
      fontFamilyFallback: const [AppTheme.arabicFont, AppTheme.englishFont],
      fontSize: size.clamp(18, 64),
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      color: text,
      height: 1.35,
    );
  }

  /// Plain text stays plain. A custom design is appended after a separator
  /// so older story rows, which have no separator, are left unchanged.
  String pack(String visible) {
    final shown = visible.trim();
    if (isStandard) return shown;
    final payload = jsonEncode({
      'f': typeface.index,
      'z': size.round(),
      'b': bold ? 1 : 0,
      'a': switch (align) {
        TextAlign.right => 1,
        TextAlign.left => 2,
        _ => 0,
      },
      'c': _hex(text),
      'bg': _hex(background),
      'g': gradient == null ? -1 : _gradients.indexOf(gradient!),
      'k': highlight == null ? '' : _hex(highlight!),
      'x': dx,
      'y': dy,
    });
    return '$shown$separator$payload';
  }

  static ({String text, StoryDesign design}) unpack(String body) {
    final split = body.split(separator);
    if (split.length < 2) return (text: body, design: standard);
    final design = _read(split.sublist(1).join(separator));
    return (text: split.first, design: design ?? standard);
  }

  static StoryDesign? _read(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      final face = json['f'];
      final size = json['z'];
      final gradient = json['g'];
      final highlight = json['k'];
      return StoryDesign(
        typeface: face is int && face >= 0 && face < StoryTypeface.values.length
            ? StoryTypeface.values[face]
            : StoryTypeface.tajawal,
        size: size is num ? size.toDouble().clamp(18, 64) : 28,
        bold: json['b'] == 1,
        align: switch (json['a']) {
          1 => TextAlign.right,
          2 => TextAlign.left,
          _ => TextAlign.center,
        },
        text: _color(json['c']) ?? const Color(0xFFFFFFFF),
        background: _color(json['bg']) ?? const Color(0xFF0E1C2F),
        gradient:
            gradient is int && gradient >= 0 && gradient < _gradients.length
            ? _gradients[gradient]
            : null,
        highlight: highlight is String && highlight.isNotEmpty
            ? _color(highlight)
            : null,
        dx: json['x'] is num ? (json['x'] as num).toDouble().clamp(-1, 1) : 0,
        dy: json['y'] is num ? (json['y'] as num).toDouble().clamp(-1, 1) : 0,
      );
    } catch (_) {
      return null;
    }
  }
}

const storyPalettes = <Color>[
  Color(0xFF0E1C2F),
  Color(0xFF123524),
  Color(0xFF3D2418),
  Color(0xFF1D1B2F),
  Color(0xFF102A43),
  Color(0xFFFFFFFF),
  Color(0xFFF4E8D4),
  Color(0xFFC6A15B),
  Color(0xFFDC2626),
  Color(0xFF0F766E),
];

const storyGradients = <List<Color>>[
  [Color(0xFF0E1C2F), Color(0xFF1E4D8C)],
  [Color(0xFF123524), Color(0xFFC6A15B)],
  [Color(0xFF3D2418), Color(0xFF8C3A2A)],
  [Color(0xFF1D1B2F), Color(0xFF5B4B8A)],
];

const _gradients = storyGradients;

String _hex(Color color) =>
    color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2);

Color? _color(Object? value) {
  if (value is! String || value.length != 6) return null;
  final parsed = int.tryParse(value, radix: 16);
  if (parsed == null) return null;
  return Color(0xFF000000 | parsed);
}

/// The story card. Text can be dragged when [onMove] is set.
class StoryCanvas extends StatelessWidget {
  const StoryCanvas({
    super.key,
    required this.design,
    required this.text,
    this.media,
    this.onMove,
    this.clear = false,
  });

  final StoryDesign design;
  final String text;
  final Widget? media;
  final ValueChanged<Offset>? onMove;

  /// Draws only the text, so a photo or video remains visible behind it.
  final bool clear;

  @override
  Widget build(BuildContext context) {
    final background = clear
        ? const BoxDecoration(color: Colors.transparent)
        : design.gradient == null
        ? BoxDecoration(color: design.background)
        : BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: design.gradient!,
            ),
          );
    return DecoratedBox(
      decoration: background,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            fit: StackFit.expand,
            children: [
              ?media,
              Align(
                alignment: Alignment(design.dx, design.dy),
                child: GestureDetector(
                  onPanUpdate: onMove == null
                      ? null
                      : (details) {
                          final width = constraints.maxWidth;
                          final height = constraints.maxHeight;
                          if (width == 0 || height == 0) return;
                          onMove!(
                            Offset(
                              (design.dx + details.delta.dx / (width / 2))
                                  .clamp(-1, 1),
                              (design.dy + details.delta.dy / (height / 2))
                                  .clamp(-1, 1),
                            ),
                          );
                        },
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: design.highlight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: design.highlight == null ? 0 : 12,
                          vertical: design.highlight == null ? 0 : 8,
                        ),
                        child: Text(
                          text,
                          textAlign: design.align,
                          textDirection: TextDirection.rtl,
                          style: design.style(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
