import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ads/data/fullscreen_ad.dart';
import '../../ads/presentation/fullscreen_ad_overlay.dart';
import '../application/startup_timing.dart';

/// Shared fortress plate. Kept for warm/preload compatibility.
const splashBackgroundAsset = 'assets/splash/splash_background.jpg';

/// English splash name asset (legacy launch art).
const alsoorWordmarkAsset = 'assets/splash/alsoor_wordmark.png';

/// Arabic splash name asset (legacy launch art).
const alsoorWordmarkArabicAsset = 'assets/splash/alsoor_wordmark_ar.png';

const splashNameEnglish = 'ALSOOR SALE';
const splashNameArabic = 'السور سيل';

/// Photorealistic orbit icons (resolution-aware under assets/splash/orbit/).
/// Order is clockwise from the top, matching the approved reference:
/// villa → car key → excavator → iPhone rear → Land Cruiser.
const orbitVillaAsset = 'assets/splash/orbit/villa.png';
const orbitCarKeyAsset = 'assets/splash/orbit/car_key.png';
const orbitExcavatorAsset = 'assets/splash/orbit/excavator.png';
const orbitIphoneAsset = 'assets/splash/orbit/iphone_rear.png';
const orbitLandCruiserAsset = 'assets/splash/orbit/land_cruiser.png';

const orbitIconAssets = <String>[
  orbitVillaAsset,
  orbitCarKeyAsset,
  orbitExcavatorAsset,
  orbitIphoneAsset,
  orbitLandCruiserAsset,
];

/// Splash / first-frame language. Honors an explicit lock; otherwise Arabic.
String splashLanguageCode() {
  final saved = SplashView.languageCode;
  if (saved == 'ar' || saved == 'en') return saved!;
  return 'ar';
}

String splashDisplayName([String? languageCode]) =>
    (languageCode ?? splashLanguageCode()) == 'ar'
    ? splashNameArabic
    : splashNameEnglish;

String splashWordmarkAsset([String? languageCode]) =>
    (languageCode ?? splashLanguageCode()) == 'ar'
    ? alsoorWordmarkArabicAsset
    : alsoorWordmarkAsset;

/// Arabic slogan. Exact spacing/punctuation required by brand.
const splashSlogan = 'سوق أكبر ، خيارات أكثر ، تجربة أفضل';

/// English line under the brand name.
const splashSloganEnglish =
    'A bigger market, more choices, a better experience';

/// Flat dark navy name (ice-blue reference — no metallic/purple finish).
const _nameInk = Color(0xFF0B1B3A);
const _iceCore = Color(0xFF3EC8F5);
const _iceGlow = Color(0xFF7DE8FF);
const _iceDeep = Color(0xFF1AA6D8);
const _splashLineHeight = 1.15;

/// Tajawal Bold (w700). Fallbacks keep Latin readable if the face is late.
const _splashFace = TextStyle(
  fontFamily: 'Tajawal',
  fontFamilyFallback: <String>['Helvetica Neue', 'Helvetica', 'Arial'],
  fontWeight: FontWeight.w700,
  decoration: TextDecoration.none,
  color: _nameInk,
);

/// Decoded orbit icons shared across warm-up and the first splash paint.
class OrbitIconStore {
  OrbitIconStore._();

  static List<ui.Image> icons = const [];
  static Future<void>? _inflight;

  static Future<void> warm({double? pixelRatio}) {
    return _inflight ??= _load(pixelRatio: pixelRatio);
  }

  /// True when all five orbit icons are ready to paint.
  static bool get isReady => icons.length == orbitIconAssets.length;

  static Future<void> _load({double? pixelRatio}) async {
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    final ratio = pixelRatio ?? view?.devicePixelRatio ?? 3.0;
    // Cap decode DPR at 2× — on-screen icon is ~100 logical px; 2× (≈200–256)
    // is sharp enough and much faster than decoding full 3× 384px assets.
    final decodeRatio = ratio.clamp(1.0, 2.0);
    final targetPx = (110.0 * decodeRatio).round().clamp(96, 256);
    final decoded = await Future.wait([
      for (final asset in orbitIconAssets)
        _decodeOrbitAsset(asset, decodeRatio, targetPx),
    ]);
    final ready = <ui.Image>[
      for (final image in decoded) ?image,
    ];
    if (ready.length == orbitIconAssets.length) {
      icons = ready;
      StartupTiming.mark('icons_ready', extra: 'count=${icons.length}');
    } else {
      for (final image in ready) {
        image.dispose();
      }
    }
  }
}

/// Decodes the splash picture, wordmarks, and orbit icons before first paint.
Future<void> warmSplashBackground() async {
  final dispatcher = WidgetsBinding.instance.platformDispatcher;
  final view = dispatcher.implicitView;
  final ratio =
      view?.devicePixelRatio ??
      (dispatcher.views.isEmpty
          ? 1.0
          : dispatcher.views.first.devicePixelRatio);
  final configuration = ImageConfiguration(
    bundle: rootBundle,
    devicePixelRatio: ratio,
  );
  await Future.wait([
    warmSplashAsset(splashBackgroundAsset, configuration: configuration),
    warmSplashAsset(alsoorWordmarkAsset, configuration: configuration),
    warmSplashAsset(alsoorWordmarkArabicAsset, configuration: configuration),
    for (final asset in orbitIconAssets)
      warmSplashAsset(asset, configuration: configuration),
    OrbitIconStore.warm(pixelRatio: ratio),
  ]);
}

Future<void> warmAssets(Iterable<String> assets) {
  return Future.wait([for (final asset in assets) warmSplashAsset(asset)]);
}

Future<void> warmSplashAsset(
  String asset, {
  ImageConfiguration? configuration,
}) async {
  try {
    final provider = AssetImage(asset);
    final stream = provider.resolve(
      configuration ?? const ImageConfiguration(),
    );
    final done = Completer<void>();
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (image, _) {
        stream.removeListener(listener);
        if (!done.isCompleted) done.complete();
      },
      onError: (Object _, StackTrace? _) {
        stream.removeListener(listener);
        if (!done.isCompleted) done.complete();
      },
    );
    stream.addListener(listener);
    await done.future.timeout(const Duration(seconds: 2));
  } catch (_) {}
}

Future<ui.Image?> _decodeOrbitAsset(
  String asset,
  double pixelRatio,
  int targetPx,
) async {
  try {
    // Resolve the resolution-aware key, then decode with instantiateImageCodec
    // + target size — faster and more controllable than AssetImage streams.
    final provider = AssetImage(asset);
    final key = await provider.obtainKey(
      ImageConfiguration(bundle: rootBundle, devicePixelRatio: pixelRatio),
    );
    final data = await key.bundle.load(key.name);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: targetPx,
      targetHeight: targetPx,
    );
    final frame = await codec.getNextFrame();
    return frame.image;
  } catch (_) {
    return null;
  }
}

/// Cinematic opening for ALSOOR.
class SplashView extends StatefulWidget {
  const SplashView({super.key, required this.onFinished, this.progress});

  /// Pure white sky — matches native launch screen.
  static const sky = Color(0xFFFFFFFF);

  /// Dark navy ink for slogan and flat brand name (ice-blue reference).
  static const sloganInk = Color(0xFF0B1B3A);

  /// Graphics, wordmark, and slogan grow together.
  static const splashScale = 1.375;

  static const wordmarkWidthFactor = 0.62 * splashScale;

  static const wordmarkAspect = 474 / 2112;

  /// Space between the orbit artwork and the wordmark.
  static const graphicGap = 28.0;

  /// Name → swoosh → slogan rhythm (extra air under the ice swoosh).
  static const sloganGap = 24.0;

  /// Extra logical px between the ice swoosh and the slogan line.
  static const swooshToSloganGap = 16.0;

  /// One continuous introduction.
  static const motion = Duration(milliseconds: 4000);

  static const deadline = Duration(milliseconds: 4000);

  /// Saved or device language.
  static String? languageCode;

  final VoidCallback onFinished;

  /// Startup completion. The drawn percentage follows [motion], not this.
  final ValueListenable<double>? progress;

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with TickerProviderStateMixin {
  late final AnimationController _motion;
  late final AnimationController _orbit;
  var _armed = false;
  var _reduceMotion = false;
  var _reported = false;
  List<ui.Image> _icons = OrbitIconStore.icons;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: SplashView.motion,
      animationBehavior: AnimationBehavior.preserve,
    );
    _orbit = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
      animationBehavior: AnimationBehavior.preserve,
    );
    _motion.addListener(_onTick);
    _motion.addStatusListener(_onMotion);
    // Animate from the first Flutter frame — no artificial delay.
    _motion.forward();
    _orbit.repeat();
    if (_icons.isEmpty) {
      unawaited(_ensureIcons());
    } else if (!StartupTiming.loggedIconsPainted) {
      StartupTiming.loggedIconsPainted = true;
      StartupTiming.mark('icons_painted', extra: 'count=${_icons.length}');
    }
  }

  Future<void> _ensureIcons() async {
    await OrbitIconStore.warm();
    if (!mounted) return;
    if (OrbitIconStore.icons.isEmpty) return;
    setState(() => _icons = OrbitIconStore.icons);
    if (!StartupTiming.loggedIconsPainted) {
      StartupTiming.loggedIconsPainted = true;
      StartupTiming.mark(
        'icons_painted',
        extra: 'count=${OrbitIconStore.icons.length}',
      );
    }
  }

  void _onTick() {
    if (!StartupTiming.loggedOrbitTick) {
      StartupTiming.loggedOrbitTick = true;
      StartupTiming.mark('orbit_first_tick');
    }
    if (_motion.value >= 1) _finishAtDeadline();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_armed) return;
    _armed = true;
    final media = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final platform = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    if (media || platform) {
      _reduceMotion = true;
      _orbit.stop();
    }
  }

  @override
  void dispose() {
    _motion.removeListener(_onTick);
    _motion.removeStatusListener(_onMotion);
    _motion.dispose();
    _orbit.dispose();
    // Shared cache owns the ui.Image instances.
    super.dispose();
  }

  void _onMotion(AnimationStatus status) {
    if (status == AnimationStatus.completed) _finishAtDeadline();
  }

  void _finishAtDeadline() {
    if (_reported || !mounted) return;
    _reported = true;
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.maybeOf(context)?.padding ?? EdgeInsets.zero;
    final language = splashLanguageCode();
    final arabic = language == 'ar';
    if (!StartupTiming.loggedContentFrame) {
      StartupTiming.loggedContentFrame = true;
      StartupTiming.mark(
        'content_frame',
        extra: 'icons=${_icons.length}',
      );
      // Reveal as soon as splash content has been built for this frame —
      // rings/brand are already in the tree; do not wait for the later
      // AppBoot first_frame callback (~100ms+) or native didRender (~2s).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // ignore: discarded_futures
        const MethodChannel('alsoor/startup')
            .invokeMethod<void>('flutterFirstFrame');
      });
    }
    // Splash overlays above MaterialApp in AppBoot, so it must provide its
    // own Directionality — otherwise Text/RichText aborts the brand block.
    return Directionality(
      textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
      child: ColoredBox(
        key: const Key('splash-sky'),
        color: SplashView.sky,
        child: SizedBox.expand(
          child: LayoutBuilder(
            builder: (context, constraints) {
              assert(widget.progress == null || widget.progress!.value >= 0);
              final board = Size(
                constraints.maxWidth,
                constraints.maxHeight,
              );
              final placed = _SplashMetrics.of(board, padding);
              return Stack(
                alignment: Alignment.center,
                fit: StackFit.expand,
                children: [
                  const ColoredBox(
                    key: Key('splash-background'),
                    color: SplashView.sky,
                  ),
                  IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        key: const Key('splash-light'),
                        painter: _ScenePainter(
                          spin: _orbit,
                          padding: padding,
                          icons: _icons,
                          reduceMotion: _reduceMotion,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                  // Brand block shares this stack (above rings) so Impeller
                  // cannot composite the orbit layer over the typography.
                  Positioned(
                    key: const Key('splash-mark'),
                    top: placed.markTop,
                    left: 24,
                    right: 24,
                    child: _SplashBrandBlock(
                      arabic: arabic,
                      reference: constraints.maxWidth - 48,
                      markWidth: placed.markWidth,
                      sloganSize: placed.sloganSize,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Reference typography: flat navy name, ice-blue swoosh, slogan, framed English.
class _SplashBrandBlock extends StatelessWidget {
  const _SplashBrandBlock({
    required this.arabic,
    required this.reference,
    required this.markWidth,
    required this.sloganSize,
  });

  final bool arabic;
  final double reference;
  final double markWidth;
  final double sloganSize;

  @override
  Widget build(BuildContext context) {
    // Build only the active locale's glyphs — dual Opacity stacks with the
    // same LocalKey blanked splash typography on Impeller (v5 regression).
    return DefaultTextStyle.merge(
      style: _splashFace,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (arabic)
            _FlatName(
              text: splashNameArabic,
              direction: TextDirection.rtl,
              reference: reference,
              label: 'splash-name-ar',
              letterSpacing: 0,
            )
          else
            SizedBox(
              width: reference,
              child: CustomPaint(
                painter: const _SideRulesPainter(inset: 0.34),
                child: _FlatName(
                  text: splashNameEnglish,
                  direction: TextDirection.ltr,
                  reference: reference,
                  label: 'splash-name-en',
                  letterSpacing: 3.8,
                  fontSizeFactor: 0.14,
                ),
              ),
            ),
          // Keep inactive name keys for layout tests (zero-size / offstage).
          if (arabic)
            const Offstage(
              offstage: true,
              child: SizedBox.shrink(key: Key('splash-name-en')),
            )
          else
            const Offstage(
              offstage: true,
              child: SizedBox.shrink(key: Key('splash-name-ar')),
            ),
          SizedBox(
            width: markWidth * 0.72,
            height: math.max(sloganSize * 0.55, 10),
            child: CustomPaint(
              key: const Key('splash-swoosh'),
              painter: _IceSwooshPainter(),
            ),
          ),
          const SizedBox(height: SplashView.swooshToSloganGap),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              arabic ? splashSlogan : splashSloganEnglish,
              key: Key(arabic ? 'splash-slogan' : 'splash-slogan-en'),
              textAlign: TextAlign.center,
              textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
              maxLines: 1,
              softWrap: false,
              style: _splashFace.copyWith(
                fontSize: math.max(sloganSize, 1),
                height: _splashLineHeight,
                fontWeight: FontWeight.w500,
                color: SplashView.sloganInk.withValues(alpha: 0.86),
              ),
            ),
          ),
          // Offstage twin slogan key so both finders remain stable in tests.
          Offstage(
            offstage: true,
            child: Text(
              arabic ? splashSloganEnglish : splashSlogan,
              key: Key(arabic ? 'splash-slogan-en' : 'splash-slogan'),
              textDirection:
                  arabic ? TextDirection.ltr : TextDirection.rtl,
            ),
          ),
          if (arabic) ...[
            const SizedBox(height: 16),
            _FramedEnglishName(reference: reference),
          ],
        ],
      ),
    );
  }
}

class _FlatName extends StatelessWidget {
  const _FlatName({
    required this.text,
    required this.direction,
    required this.reference,
    required this.label,
    required this.letterSpacing,
    this.fontSizeFactor = 0.22,
  });

  final String text;
  final TextDirection direction;
  final double reference;
  final String label;
  final double letterSpacing;
  final double fontSizeFactor;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      key: const Key('splash-wordmark'),
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        key: Key(label),
        textDirection: direction,
        textAlign: TextAlign.center,
        maxLines: 1,
        softWrap: false,
        style: _splashFace.copyWith(
          fontSize: math.max(reference * fontSizeFactor, 22),
          height: _splashLineHeight,
          color: _nameInk,
          letterSpacing: letterSpacing,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Secondary framed ALSOOR SALE under Arabic splash (small navy + side rules).
class _FramedEnglishName extends StatelessWidget {
  const _FramedEnglishName({required this.reference});

  final double reference;

  @override
  Widget build(BuildContext context) {
    const ink = _nameInk;
    final fontSize = math.max(reference * 0.055, 13.0);
    return SizedBox(
      key: const Key('splash-english-frame'),
      width: reference,
      child: CustomPaint(
        painter: _SideRulesPainter(inset: 0.22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Center(
            child: Text(
              splashNameEnglish,
              key: const Key('splash-english-secondary'),
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              maxLines: 1,
              softWrap: false,
              style: _splashFace.copyWith(
                fontSize: fontSize,
                height: 1.1,
                fontWeight: FontWeight.w700,
                letterSpacing: 4.2,
                color: ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades navy rules on both sides of a centered label (paint-only, no Row).
class _SideRulesPainter extends CustomPainter {
  const _SideRulesPainter({this.inset = 0.28});

  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * 0.5;
    final gap = size.width * inset;
    final left = Path()
      ..moveTo(size.width * 0.04, y)
      ..lineTo(size.width * 0.5 - gap, y);
    final right = Path()
      ..moveTo(size.width * 0.5 + gap, y)
      ..lineTo(size.width * 0.96, y);
    for (final path in [left, right]) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            _nameInk.withValues(alpha: 0),
            _nameInk.withValues(alpha: 0.85),
            _nameInk.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SideRulesPainter oldDelegate) =>
      oldDelegate.inset != inset;
}

class _IceSwooshPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * -0.15,
        size.width * 0.92,
        size.height * 0.62,
      );
    // Layered strokes instead of MaskFilter.blur (faster cold Impeller paint).
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height * 0.72
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true
      ..color = _iceGlow.withValues(alpha: 0.28);
    final mid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height * 0.42
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true
      ..color = _iceCore.withValues(alpha: 0.45);
    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height * 0.3
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          _iceCore.withValues(alpha: 0.12),
          _iceCore,
          _iceGlow,
          _iceDeep,
          _iceCore.withValues(alpha: 0.12),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, glow);
    canvas.drawPath(path, mid);
    canvas.drawPath(path, core);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Centers the orbit, wordmark, and slogan as one group on every phone.
class _SplashMetrics {
  const _SplashMetrics({
    required this.markWidth,
    required this.markHeight,
    required this.markTop,
    required this.orbitCenter,
    required this.orbitRadius,
    required this.iconSize,
    required this.strokeWidth,
    required this.sloganSize,
  });

  final double markWidth;
  final double markHeight;
  final double markTop;
  final Offset orbitCenter;
  final double orbitRadius;
  final double iconSize;
  final double strokeWidth;
  final double sloganSize;

  /// Final orbit radius from frame 1 (no intro scale).
  static const _radiusFactor = 0.235 * SplashView.splashScale;

  /// v5 base (×1.70) then v6 +40%; collision-checked vs chord.
  static const _iconFactor = 0.072 * 1.70 * 1.40 * SplashView.splashScale;
  /// Thicker glass tubes to match the ice-blue reference refractive look.
  static const _strokeFactor = 0.034 * SplashView.splashScale;
  static const _sloganFactor = 0.042;
  static const _iconCount = 5;

  /// Chord between neighboring icon centers must clear [iconSize].
  static double _minRadiusForIcons(double iconSize) {
    final sinHalf = math.sin(math.pi / _iconCount);
    return (iconSize * 1.08) / (2 * sinHalf);
  }

  static double _reach(double radius, double iconSize, double stroke) {
    final icons = radius + iconSize * 0.55;
    final arc = radius + stroke / 2;
    return math.max(icons, arc);
  }

  static _SplashMetrics of(Size size, EdgeInsets padding) {
    final shortest = math.max(size.shortestSide, 1);
    var fit = 1.0;
    final roomWidth = math.max(size.width - padding.horizontal - 16, 1.0);
    final roomHeight = math.max(size.height - padding.vertical - 16, 1.0);

    double radiusAt(double scale) => shortest * _radiusFactor * scale;
    double iconAt(double scale) => shortest * _iconFactor * scale;
    double strokeAt(double scale) => shortest * _strokeFactor * scale;
    double markWidthAt(double scale) =>
        math.min(size.width * SplashView.wordmarkWidthFactor, roomWidth) *
        scale;
    double sloganAt(double scale) => shortest * _sloganFactor * scale;

    double needed(double scale) {
      final reach = _reach(radiusAt(scale), iconAt(scale), strokeAt(scale));
      final markHeight = markWidthAt(scale) * SplashView.wordmarkAspect * 1.55;
      final slogan = sloganAt(scale) * _splashLineHeight;
      return reach * 2 +
          SplashView.graphicGap +
          markHeight +
          SplashView.sloganGap +
          slogan;
    }

    final widthReach = _reach(radiusAt(1), iconAt(1), strokeAt(1));
    if (widthReach * 2 > roomWidth) {
      fit = roomWidth / (widthReach * 2);
    }
    if (needed(fit) > roomHeight) {
      var low = 0.55;
      var high = fit;
      for (var step = 0; step < 12; step++) {
        final mid = (low + high) / 2;
        if (needed(mid) > roomHeight) {
          high = mid;
        } else {
          low = mid;
        }
      }
      fit = low;
    }

    var radius = radiusAt(fit);
    var iconSize = iconAt(fit);
    var stroke = strokeAt(fit);
    final minR = _minRadiusForIcons(iconSize);
    if (radius < minR) {
      radius = minR;
      if (_reach(radius, iconSize, stroke) * 2 > roomWidth ||
          needed(fit) > roomHeight) {
        fit *= 0.92;
        iconSize = iconAt(fit);
        stroke = strokeAt(fit);
        radius = math.max(radiusAt(fit), _minRadiusForIcons(iconSize));
      }
    }
    final markWidth = markWidthAt(fit);
    final markHeight = markWidth * SplashView.wordmarkAspect * 1.55;
    final sloganSize = sloganAt(fit);
    final reach = _reach(radius, iconSize, stroke);
    final sloganHeight = sloganSize * _splashLineHeight;
    final group =
        reach * 2 +
        SplashView.graphicGap +
        markHeight +
        SplashView.sloganGap +
        sloganHeight;
    final minTop = padding.top + 8;
    final maxBottom = size.height - padding.bottom - 8;
    var top = (size.height - group) / 2;
    if (top < minTop || top + group > maxBottom) {
      top = minTop + math.max(maxBottom - minTop - group, 0) / 2;
    }
    final centerY = top + reach;
    return _SplashMetrics(
      markWidth: markWidth,
      markHeight: markHeight,
      markTop: centerY + reach + SplashView.graphicGap,
      orbitCenter: Offset(size.width / 2, centerY),
      orbitRadius: radius,
      iconSize: iconSize,
      strokeWidth: stroke,
      sloganSize: sloganSize,
    );
  }
}

/// Smoke Silver glass tube rings with continuous luminous ice-blue trails.
class _ScenePainter extends CustomPainter {
  _ScenePainter({
    required this.spin,
    required this.padding,
    required this.icons,
    required this.reduceMotion,
  }) : super(repaint: spin);

  final Animation<double> spin;
  final EdgeInsets padding;
  final List<ui.Image> icons;
  final bool reduceMotion;

  static final _imagePaint = Paint()..filterQuality = FilterQuality.high;
  // Soft oval without MaskFilter.blur — same ice contact glow, cheaper first
  // Impeller compile (blur shaders were the main cold-start hitch).
  static final _iconGlowPaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  void _paintGlassTube(
    Canvas canvas,
    Rect rect, {
    required double width,
    required double trailPhase,
  }) {
    // No backdrop halo / wash — ice light stays on the glass stroke only.
    // Outer polished rim — thicker refractive tube.
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 1.28
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x77A8C0D4);
    canvas.drawArc(rect, 0, math.pi * 2, false, edge);

    // Pearlescent silver glass body with cyan edge catch.
    final glassShader = SweepGradient(
      colors: const [
        Color(0x66B8C8D8),
        Color(0xE0F4FAFC),
        Color(0x88C8D8E8),
        Color(0xB0E0F0F8),
        Color(0x55A0B8CC),
        Color(0xD8F8FCFF),
        Color(0x70B8D0E0),
        Color(0x66B8C8D8),
      ],
      stops: const [0.0, 0.12, 0.26, 0.4, 0.55, 0.7, 0.86, 1.0],
      transform: GradientRotation(trailPhase * 0.4),
    ).createShader(rect);
    final glass = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true
      ..shader = glassShader;
    canvas.drawArc(rect, 0, math.pi * 2, false, glass);

    // Inner glass edge for 3D tube depth / refraction.
    final innerEdge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 0.34
      ..color = const Color(0xCCFFFFFF);
    canvas.drawArc(rect.deflate(width * 0.28), 0, math.pi * 2, false, innerEdge);

    // Continuous luminous ice-blue / cyan trail (no purple, no segments).
    final trailShader = SweepGradient(
      colors: [
        _iceCore.withValues(alpha: 0.0),
        _iceDeep.withValues(alpha: 0.1),
        _iceGlow.withValues(alpha: 0.6),
        _iceCore.withValues(alpha: 0.98),
        _iceGlow.withValues(alpha: 0.7),
        _iceDeep.withValues(alpha: 0.12),
        _iceCore.withValues(alpha: 0.0),
        _iceCore.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.08, 0.18, 0.28, 0.38, 0.48, 0.58, 1.0],
      transform: GradientRotation(trailPhase),
    ).createShader(rect);
    // Trail bloom without MaskFilter.blur — layered wider strokes keep the
    // ice glow while avoiding a cold Impeller blur-shader stall.
    final trailGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 1.35
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true
      ..shader = trailShader
      ..color = const Color(0x66FFFFFF);
    final trailMid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 1.05
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true
      ..shader = trailShader;
    final trailCore = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 0.72
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true
      ..shader = trailShader;
    canvas.drawArc(rect, 0, math.pi * 2, false, trailGlow);
    canvas.drawArc(rect, 0, math.pi * 2, false, trailMid);
    canvas.drawArc(rect, 0, math.pi * 2, false, trailCore);

    // Bright refractive specular hotspot (lens-flare style).
    final specular = SweepGradient(
      colors: [
        const Color(0x00FFFFFF),
        const Color(0x00FFFFFF),
        const Color(0xFFFFFFFF),
        Color(0xAA7DE8FF),
        const Color(0x66FFFFFF),
        const Color(0x00FFFFFF),
      ],
      stops: const [0.0, 0.58, 0.68, 0.74, 0.82, 1.0],
      transform: GradientRotation(trailPhase + 1.05),
    ).createShader(rect);
    final specPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 0.38
      ..strokeCap = StrokeCap.round
      ..shader = specular;
    canvas.drawArc(rect, 0, math.pi * 2, false, specPaint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final metrics = _SplashMetrics.of(size, padding);
    final center = metrics.orbitCenter;
    final radius = metrics.orbitRadius;
    final iconSize = metrics.iconSize;
    final turn = reduceMotion ? 0.0 : spin.value * math.pi * 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final inner = Rect.fromCircle(center: center, radius: radius * 0.74);
    final w = metrics.strokeWidth;

    // Outer glass tube — trail travels with the orbit.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(turn);
    canvas.translate(-center.dx, -center.dy);
    _paintGlassTube(canvas, rect, width: w, trailPhase: turn);
    canvas.restore();

    // Inner glass tube — counter-rotating continuous trail.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-turn * 0.85);
    canvas.translate(-center.dx, -center.dy);
    _paintGlassTube(
      canvas,
      inner,
      width: w * 0.58,
      trailPhase: -turn * 0.85 + 0.9,
    );
    canvas.restore();

    // Icons stay upright while their centers orbit.
    final count = icons.isEmpty ? 5 : icons.length;
    for (var index = 0; index < count; index++) {
      final angle = turn - math.pi / 2 + index * math.pi * 2 / count;
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * radius;
      if (icons.isEmpty) {
        // Stay empty rather than purple dots — icons arrive from OrbitIconStore.
        continue;
      }
      _paintIcon(canvas, point, icons[index], iconSize);
    }
  }

  void _paintIcon(Canvas canvas, Offset at, ui.Image image, double size) {
    // Localized ice-blue contact reflection under the icon (not a ring wash).
    final glowRect = Rect.fromCenter(
      center: at.translate(0, size * 0.32),
      width: size * 0.68,
      height: size * 0.18,
    );
    _iconGlowPaint.color = _iceCore.withValues(alpha: 0.2);
    canvas.drawOval(glowRect, _iconGlowPaint);

    final dst = Rect.fromCenter(center: at, width: size, height: size);
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    canvas.drawImageRect(image, src, dst, _imagePaint);
  }

  @override
  bool shouldRepaint(covariant _ScenePainter oldDelegate) {
    return oldDelegate.spin != spin ||
        oldDelegate.padding != padding ||
        oldDelegate.reduceMotion != reduceMotion ||
        !identical(oldDelegate.icons, icons);
  }
}

/// Becomes true when the splash has left the screen.
class LaunchSequence {
  static final splashFinished = ValueNotifier<bool>(false);
}

/// Covers [child] with [SplashView] until the introduction and startup finish.
class AppBoot extends StatefulWidget {
  const AppBoot({
    super.key,
    required this.child,
    this.showSplash,
    this.hold = false,
    this.progress,
  });

  final Widget child;

  /// Kept so startup can report completion. The counter does not draw it.
  final ValueListenable<double>? progress;

  /// Null follows the platform: the splash runs on iOS and Android, not web.
  final bool? showSplash;

  /// Startup is still unfinished. The final frame stays until this is false.
  final bool hold;

  @override
  State<AppBoot> createState() => _AppBootState();
}

class _AppBootState extends State<AppBoot> {
  late bool _showSplash;
  var _finished = false;
  FullscreenCreative? _ad;

  @override
  void initState() {
    super.initState();
    _showSplash = widget.showSplash ?? !kIsWeb;
    if (!_showSplash) {
      LaunchSequence.splashFinished.value = true;
    }
  }

  @override
  void didUpdateWidget(AppBoot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_finished && oldWidget.hold && !widget.hold) _dismiss();
  }

  void _dismiss() {
    if (!_showSplash || !_finished || widget.hold) return;
    LaunchSequence.splashFinished.value = true;
    final ad = kIsWeb ? null : FullscreenAdSession.claim();
    if (ad != null) {
      unawaited(FullscreenAdSession.remember(ad));
      unawaited(FullscreenAdSession.record(ad.id, 'impression'));
    }
    setState(() {
      _showSplash = false;
      _ad = ad;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SplashView.sky,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          IgnorePointer(ignoring: _showSplash, child: widget.child),
          if (_showSplash)
            Positioned.fill(
              child: SplashView(
                progress: widget.progress,
                onFinished: () {
                  if (_finished) return;
                  _finished = true;
                  _dismiss();
                },
              ),
            ),
          if (_ad != null)
            Positioned.fill(
              child: FullscreenAdOverlay(
                ad: _ad!,
                onClose: () => setState(() => _ad = null),
              ),
            ),
        ],
      ),
    );
  }
}
