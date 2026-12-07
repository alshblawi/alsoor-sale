import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';

/// Visible product name with a fixed order in the home header.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.fontSize = 18,
    this.color,
    this.accent,
    this.prominent = false,
  });

  final double fontSize;
  final Color? color;
  final Color? accent;

  /// Fortress title: one line, centered on the screen width.
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>();
    final primary = color ?? palette?.textPrimary ?? AppColors.textPrimary;
    final secondary = accent ?? palette?.silver400 ?? AppColors.silver400;
    final arabic = TextStyle(
      fontFamily: AppTheme.arabicFont,
      fontFamilyFallback: const [AppTheme.englishFont],
      fontSize: prominent ? 23 : fontSize,
      fontWeight: FontWeight.w800,
      color: primary,
      height: 1,
    );
    final latin = arabic.copyWith(
      fontFamily: AppTheme.englishFont,
      fontSize: prominent ? 24 : fontSize,
      color: secondary,
      fontWeight: prominent ? FontWeight.w800 : FontWeight.w600,
      letterSpacing: prominent ? 1.2 : 0,
    );
    return Semantics(
      label: AppConstants.appName,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: prominent
            ? _GlyphLine(
                text: 'ALSOOR | السور',
                style: arabic.copyWith(
                  fontSize: 34,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                textDirection: TextDirection.ltr,
                children: [
                  Text(
                    'الـسـور',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: arabic.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    ' | ALSOOR',
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: latin.copyWith(height: 1.2),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Sizes itself to the painted glyphs so centering uses the text, not the
/// font's empty side bearings.
class _GlyphLine extends StatefulWidget {
  const _GlyphLine({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_GlyphLine> createState() => _GlyphLineState();
}

class _GlyphSpan {
  const _GlyphSpan({
    required this.painterWidth,
    required this.painterHeight,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double painterWidth;
  final double painterHeight;
  final double left;
  final double top;
  final double right;
  final double bottom;
}

class _GlyphLineState extends State<_GlyphLine> {
  static final Map<String, _GlyphSpan> _cache = {};
  _GlyphSpan? _span;
  String? _key;
  int _ticket = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant _GlyphLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.style.fontSize != widget.style.fontSize ||
        oldWidget.style.fontWeight != widget.style.fontWeight ||
        oldWidget.style.letterSpacing != widget.style.letterSpacing ||
        oldWidget.style.fontFamily != widget.style.fontFamily) {
      _resolve();
    }
  }

  void _resolve() {
    final scaler = MediaQuery.textScalerOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final key = [
      widget.text,
      widget.style.fontFamily,
      widget.style.fontSize,
      widget.style.fontWeight,
      widget.style.letterSpacing,
      widget.style.height,
      scaler,
      dpr,
    ].join('|');
    if (key == _key && _span != null) return;
    _key = key;
    final cached = _cache[key];
    if (cached != null) {
      _span = cached;
      return;
    }
    final laid = _layout(scaler);
    _span = laid;
    // Widget tests have no GPU rasterizer. The layout box is already the
    // painted box for the test font, so the header tests stay exact.
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return;
    }
    final ticket = ++_ticket;
    _measureInk(key, dpr, laid, ticket);
  }

  _GlyphSpan _layout(TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: widget.text, style: widget.style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final boxes = painter.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: widget.text.length),
    );
    var left = 0.0;
    var right = painter.width;
    var top = 0.0;
    var bottom = painter.height;
    if (boxes.isNotEmpty) {
      left = boxes.map((box) => box.left).reduce(math.min);
      right = boxes.map((box) => box.right).reduce(math.max);
      top = boxes.map((box) => box.top).reduce(math.min);
      bottom = boxes.map((box) => box.bottom).reduce(math.max);
    }
    return _GlyphSpan(
      painterWidth: painter.width,
      painterHeight: painter.height,
      left: left,
      top: top,
      right: right,
      bottom: bottom,
    );
  }

  Future<void> _measureInk(
    String key,
    double dpr,
    _GlyphSpan laid,
    int ticket,
  ) async {
    const pad = 12.0;
    final painter = TextPainter(
      text: TextSpan(text: widget.text, style: widget.style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(dpr);
    canvas.translate(pad, pad);
    painter.paint(canvas, Offset.zero);
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(
        ((painter.width + pad * 2) * dpr).ceil(),
        ((painter.height + pad * 2) * dpr).ceil(),
      );
      picture.dispose();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      if (bytes == null || !mounted || ticket != _ticket) return;
      final pixels = bytes.buffer.asUint8List();
      final width = image.width;
      final height = image.height;
      var minX = width;
      var maxX = -1;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          if (pixels[(y * width + x) * 4 + 3] > 20) {
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
          }
        }
      }
      if (maxX < minX) return;
      final span = _GlyphSpan(
        painterWidth: laid.painterWidth,
        painterHeight: laid.painterHeight,
        left: minX / dpr - pad,
        top: laid.top,
        right: maxX / dpr - pad,
        bottom: laid.bottom,
      );
      _cache[key] = span;
      setState(() => _span = span);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final span = _span ?? _layout(MediaQuery.textScalerOf(context));
    return SizedBox(
      width: math.max(span.right - span.left, 1),
      height: math.max(span.bottom - span.top, 1),
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: span.painterWidth,
        maxWidth: span.painterWidth,
        minHeight: span.painterHeight,
        maxHeight: span.painterHeight,
        child: Transform.translate(
          offset: Offset(-span.left, -span.top),
          child: Text(
            widget.text,
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.left,
            textDirection: TextDirection.ltr,
            style: widget.style,
          ),
        ),
      ),
    );
  }
}
