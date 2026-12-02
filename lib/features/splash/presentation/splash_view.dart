import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ads/data/fullscreen_ad.dart';
import '../../ads/presentation/fullscreen_ad_overlay.dart';

/// Shared fortress plate. The native launch screen uses the same file.
const splashBackgroundAsset = 'assets/splash/splash_background.jpg';

/// English splash name. The launch screen places the same asset.
const alsoorWordmarkAsset = 'assets/splash/alsoor_wordmark.png';

/// Arabic splash name. The launch screen places the localized asset.
const alsoorWordmarkArabicAsset = 'assets/splash/alsoor_wordmark_ar.png';

const splashNameEnglish = 'ALSOOR SALE';
const splashNameArabic = 'السور سيل';

/// Device language, matching the localized iOS launch screen and home screen.
String splashLanguageCode() {
  final dispatcher = WidgetsBinding.instance.platformDispatcher;
  final locales = dispatcher.locales.isEmpty
      ? [dispatcher.locale]
      : dispatcher.locales;
  for (final locale in locales) {
    final code = locale.languageCode;
    if (code == 'ar' || code == 'en') return code;
  }
  return 'en';
}

String splashDisplayName([String? languageCode]) =>
    (languageCode ?? splashLanguageCode()) == 'ar'
    ? splashNameArabic
    : splashNameEnglish;

String splashWordmarkAsset([String? languageCode]) =>
    (languageCode ?? splashLanguageCode()) == 'ar'
    ? alsoorWordmarkArabicAsset
    : alsoorWordmarkAsset;

/// Arabic line under the name. The launch screen uses the same words.
const splashSlogan = 'سوق أكبر، خيارات أكثر، تجربة أفضل';

/// English line shown after the Arabic introduction.
const splashSloganEnglish = 'Bigger Market, More Choices, Better Experience';

const _nameBlue = Color(0xFF1869BC);
const _nameNavy = Color(0xFF07234D);
const _splashLineHeight = 1.15;

/// Tajawal Bold only. The same face is used for Arabic and English.
const _splashFace = TextStyle(
  fontFamily: 'Tajawal',
  fontFamilyFallback: <String>[],
  fontWeight: FontWeight.w700,
  decoration: TextDecoration.none,
);

/// Decodes the splash picture and wordmark before the first Flutter frame.
///
/// The cache key follows the device pixel ratio, matching the [Image.asset]
/// widgets painted on that frame.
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

/// Cinematic opening for ALSOOR.
///
/// The fortress, wordmark, and slogan are on the first frame, matching the
/// native launch screen. The percentage starts at 0 on that frame and
/// reaches 100 over [motion].
class SplashView extends StatefulWidget {
  const SplashView({super.key, required this.onFinished, this.progress});

  /// Ice blue behind the plate until the picture is painted.
  /// Sampled from the brightened splash sky, matched to the app icon.
  static const sky = Color(0xFFFFFFFF);

  /// Navy from the ALSOOR icon, used for the slogan on the light center.
  static const sloganInk = Color(0xFF000000);

  /// Graphics, wordmark, and slogan grow together from the previous splash.
  static const splashScale = 1.375;

  /// Same fraction of the screen width on every phone.
  static const wordmarkWidthFactor = 0.62 * splashScale;

  static const wordmarkAspect = 474 / 2112;

  /// Space between the orbit artwork and the wordmark. Matches the launch screen.
  static const graphicGap = 28.0;

  static const sloganGap = 12.0;

  /// One continuous introduction. Navigation waits for this long, then for
  /// startup when that work is still unfinished.
  static const motion = Duration(milliseconds: 4000);

  static const deadline = Duration(milliseconds: 4000);

  /// Saved or device language, kept for the startup work that reads it.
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
    _motion.forward();
    _orbit.repeat();
  }

  void _onTick() {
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

  /// One rise and settle across the four seconds. Zero at both ends.
  double _travel(double t) {
    if (_reduceMotion) return 0;
    return math.sin(math.pi * t);
  }

  /// Arabic for the first two seconds, then English for the last two.
  /// The two names never share the screen.
  (double, double) _languageOpacity(double t) {
    if (t < 0.5) return (1, 0);
    return (0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final pixelRatio = view.devicePixelRatio;
    final size = view.physicalSize / pixelRatio;
    final padding = MediaQuery.maybeOf(context)?.padding ?? EdgeInsets.zero;
    return ColoredBox(
      key: const Key('splash-sky'),
      color: SplashView.sky,
      child: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _motion,
              builder: (context, _) {
                final travel = _travel(_motion.value);
                final scale = 1 + (0.018 * travel);
                return ClipRect(
                  child: Transform.translate(
                    offset: Offset(3.5 * travel, -7 * travel),
                    child: Transform.scale(
                      key: const Key('splash-drift'),
                      scale: scale,
                      alignment: Alignment.center,
                      filterQuality: FilterQuality.medium,
                      child: ColoredBox(
                        key: const Key('splash-background'),
                        color: SplashView.sky,
                        child: SizedBox(width: size.width, height: size.height),
                      ),
                    ),
                  ),
                );
              },
            ),
            if (!_reduceMotion)
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    key: const Key('splash-light'),
                    painter: _ScenePainter(spin: _orbit, padding: padding),
                  ),
                ),
              ),
            AnimatedBuilder(
              animation: _motion,
              builder: (context, _) {
                assert(widget.progress == null || widget.progress!.value >= 0);
                final (arabic, english) = _languageOpacity(_motion.value);
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final board = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    final placed = _SplashMetrics.of(board, padding);
                    return Stack(
                      alignment: Alignment.center,
                      fit: StackFit.expand,
                      children: [
                        Positioned(
                          top: placed.markTop,
                          left: 24,
                          right: 24,
                          child: Opacity(
                            key: const Key('splash-mark'),
                            opacity: 1,
                            child: Transform.translate(
                              key: const Key('splash-mark-shift'),
                              offset: Offset.zero,
                              filterQuality: FilterQuality.high,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _SplashNames(
                                    arabic: arabic,
                                    english: english,
                                    reference:
                                        constraints.maxWidth - 48,
                                  ),
                                  const SizedBox(
                                    height: SplashView.sloganGap,
                                  ),
                                  _SplashSloganLine(
                                    arabic: arabic,
                                    english: english,
                                    reference:
                                        constraints.maxWidth - 48,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// The name is set in Tajawal Bold so Arabic letters stay intact.
class _SplashNames extends StatelessWidget {
  const _SplashNames({
    required this.arabic,
    required this.english,
    required this.reference,
  });

  final double arabic;
  final double english;
  final double reference;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      key: const Key('splash-wordmark'),
      fit: BoxFit.scaleDown,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _SplashName(
            text: splashNameArabic,
            direction: TextDirection.rtl,
            opacity: arabic,
            reference: reference,
            label: 'splash-name-ar',
          ),
          _SplashName(
            text: splashNameEnglish,
            direction: TextDirection.ltr,
            opacity: english,
            reference: reference,
            label: 'splash-name-en',
          ),
        ],
      ),
    );
  }
}

class _SplashName extends StatelessWidget {
  const _SplashName({
    required this.text,
    required this.direction,
    required this.opacity,
    required this.reference,
    required this.label,
  });

  final String text;
  final TextDirection direction;
  final double opacity;
  final double reference;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      key: Key(label),
      opacity: opacity.clamp(0, 1),
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) {
          return const LinearGradient(
            colors: [_nameBlue, _nameNavy],
          ).createShader(bounds);
        },
        child: Text(
          text,
          textDirection: direction,
          textAlign: TextAlign.center,
          maxLines: 1,
          softWrap: false,
          style: _splashFace.copyWith(
            fontSize: math.max(reference, 1),
            height: _splashLineHeight,
            color: const Color(0xFFFFFFFF),
          ),
        ),
      ),
    );
  }
}

class _SplashSloganLine extends StatelessWidget {
  const _SplashSloganLine({
    required this.arabic,
    required this.english,
    required this.reference,
  });

  final double arabic;
  final double english;
  final double reference;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _SplashSlogan(
            text: splashSlogan,
            direction: TextDirection.rtl,
            opacity: arabic,
            reference: reference,
            label: 'splash-slogan',
          ),
          _SplashSlogan(
            text: splashSloganEnglish,
            direction: TextDirection.ltr,
            opacity: english,
            reference: reference,
            label: 'splash-slogan-en',
          ),
        ],
      ),
    );
  }
}

class _SplashSlogan extends StatelessWidget {
  const _SplashSlogan({
    required this.text,
    required this.direction,
    required this.opacity,
    required this.reference,
    required this.label,
  });

  final String text;
  final TextDirection direction;
  final double opacity;
  final double reference;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      key: Key(label),
      opacity: opacity.clamp(0, 1),
      child: Text(
        text,
        textAlign: TextAlign.center,
        textDirection: direction,
        maxLines: 1,
        softWrap: false,
        style: _splashFace.copyWith(
          fontSize: math.max(reference, 1),
          height: _splashLineHeight,
          color: SplashView.sloganInk,
        ),
      ),
    );
  }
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

  static const _radiusFactor = 0.17 * SplashView.splashScale;
  static const _iconFactor = 0.078 * SplashView.splashScale;
  static const _strokeFactor = 0.022 * SplashView.splashScale;
  static const _sloganFactor = 0.046;

  static double _reach(double radius, double iconSize, double stroke) {
    final icons = radius + iconSize * 0.77;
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
      final markHeight = markWidthAt(scale) * SplashView.wordmarkAspect;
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

    final radius = radiusAt(fit);
    final iconSize = iconAt(fit);
    final stroke = strokeAt(fit);
    final markWidth = markWidthAt(fit);
    final markHeight = markWidth * SplashView.wordmarkAspect;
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

/// Sky, fortress light, and the lower waves, moving as one pass.
class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.spin, required this.padding})
    : super(repaint: spin);

  final Animation<double> spin;
  final EdgeInsets padding;

  static const _icons = <IconData>[
    Icons.smartphone_rounded,
    Icons.directions_car_filled_rounded,
    Icons.home_rounded,
    Icons.key_rounded,
    Icons.checkroom_rounded,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final metrics = _SplashMetrics.of(size, padding);
    final center = metrics.orbitCenter;
    final radius = metrics.orbitRadius;
    final iconSize = metrics.iconSize;
    final spin = this.spin.value * math.pi * 2;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = metrics.strokeWidth
      ..color = const Color(0xFF2F80ED).withValues(alpha: 0.95);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      spin,
      math.pi * 1.35,
      false,
      arc,
    );
    final echo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = metrics.strokeWidth * 0.45
      ..color = const Color(0xFF7EB6FF).withValues(alpha: 0.9);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.72),
      -spin * 0.85,
      math.pi * 1.05,
      false,
      echo,
    );
    for (var index = 0; index < _icons.length; index++) {
      final angle = spin - math.pi / 2 + index * math.pi * 2 / _icons.length;
      final point =
          center +
          Offset(math.cos(angle), math.sin(angle)) * (radius + iconSize * 0.15);
      _marketIcon(canvas, point, _icons[index], iconSize);
    }
  }

  /// Upright marketplace icons orbiting the arcs. They stay above the wordmark.
  void _marketIcon(Canvas canvas, Offset at, IconData icon, double size) {
    canvas.drawCircle(
      at,
      size * 0.62,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: size,
          height: 1,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: const Color(0xFF16325C),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ScenePainter oldDelegate) {
    return oldDelegate.spin != spin || oldDelegate.padding != padding;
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
