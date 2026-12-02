import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/fullscreen_ad.dart';

/// One full-screen campaign. The picture keeps its proportions. The close
/// control is available immediately.
class FullscreenAdOverlay extends StatefulWidget {
  const FullscreenAdOverlay({
    super.key,
    required this.ad,
    required this.onClose,
  });

  final FullscreenCreative ad;
  final VoidCallback onClose;

  @override
  State<FullscreenAdOverlay> createState() => _FullscreenAdOverlayState();
}

class _FullscreenAdOverlayState extends State<FullscreenAdOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  Color _top = const Color(0xFF3A3A3F);
  Color _bottom = const Color(0xFF3A3A3F);
  var _closing = false;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _motion.forward();
    unawaited(_matchImage());
  }

  Future<void> _matchImage() async {
    final colors = await _edgeColors(widget.ad.bytes);
    if (!mounted || colors == null) return;
    setState(() {
      _top = colors.$1;
      _bottom = colors.$2;
    });
  }

  void _skip() {
    if (_failed || _closing) return;
    _failed = true;
    widget.onClose();
  }

  void _dismiss() {
    if (_closing || _failed) return;
    _closing = true;
    _motion.reverse().whenComplete(() {
      if (mounted) widget.onClose();
    });
  }

  Future<void> _open() async {
    final destination = widget.ad.destinationUrl;
    if (destination == null) return;
    final uri = Uri.tryParse(destination);
    if (uri == null) return;
    unawaited(FullscreenAdSession.record(widget.ad.id, 'click'));
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final direction =
        Directionality.maybeOf(context) ??
        (WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'ar'
            ? TextDirection.rtl
            : TextDirection.ltr);
    final size = MediaQuery.sizeOf(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (size.width * ratio).round().clamp(1, 1080);
    final curved = CurvedAnimation(
      parent: _motion,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return Directionality(
      textDirection: direction,
      child: FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
          child: Material(
            color: Colors.transparent,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_top, _bottom],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    key: const Key('fullscreen-ad-image'),
                    onTap: widget.ad.destinationUrl == null ? null : _open,
                    child: Image.memory(
                      widget.ad.bytes,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.medium,
                      cacheWidth: cacheWidth,
                      errorBuilder: (context, error, stackTrace) {
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _skip(),
                        );
                        return const SizedBox.expand();
                      },
                    ),
                  ),
                  SafeArea(
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8, right: 12),
                        child: IconButton(
                          key: const Key('fullscreen-ad-close'),
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFFFFFFFF),
                            foregroundColor: const Color(0xFF141418),
                            minimumSize: const Size(32, 32),
                            fixedSize: const Size(32, 32),
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            elevation: 2,
                            shadowColor: const Color(0x33000000),
                          ),
                          onPressed: _dismiss,
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Average color of the top and bottom edges, used behind a contained picture.
Future<(Color, Color)?> _edgeColors(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 8);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final width = image.width;
    final height = image.height;
    image.dispose();
    codec.dispose();
    if (data == null || width == 0 || height == 0) return null;
    Color row(int y) {
      var red = 0;
      var green = 0;
      var blue = 0;
      var count = 0;
      for (var x = 0; x < width; x++) {
        final index = (y * width + x) * 4;
        final alpha = data.getUint8(index + 3);
        if (alpha < 16) continue;
        red += data.getUint8(index);
        green += data.getUint8(index + 1);
        blue += data.getUint8(index + 2);
        count++;
      }
      if (count == 0) return const Color(0xFF3A3A3F);
      return Color.fromARGB(
        255,
        red ~/ count,
        green ~/ count,
        blue ~/ count,
      );
    }

    return (row(0), row(height - 1));
  } catch (_) {
    return null;
  }
}
