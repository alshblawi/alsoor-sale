import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../data/public_listing.dart';
import 'cached_public_image.dart';
import 'heic_listing_image.dart';
import 'listing_image_bounds.dart';
import 'listing_video.dart';
import 'listing_watermark.dart';

/// One frame in a listing gallery. Video frames carry a URL only.
class ListingSlide {
  const ListingSlide.image(this.imageUrl) : videoUrl = null;

  const ListingSlide.video(this.videoUrl) : imageUrl = null;

  final String? imageUrl;
  final String? videoUrl;

  bool get isVideo => videoUrl != null;
}

int listingCacheWidth(BuildContext context, double logicalWidth) {
  final ratio = MediaQuery.devicePixelRatioOf(context);
  final safeRatio = ratio.isFinite && ratio > 0 ? ratio : 1.0;
  var width = logicalWidth;
  if (!width.isFinite || width <= 0) {
    final screen = MediaQuery.sizeOf(context).width;
    width = screen.isFinite && screen > 0 ? screen : 400;
  }
  final scaled = width * safeRatio;
  if (!scaled.isFinite || scaled <= 0) return 1;
  final pixels = scaled.round();
  if (pixels < 1) return 1;
  if (pixels > 1600) return 1600;
  return pixels;
}

class NetworkListingImage extends StatelessWidget {
  const NetworkListingImage({
    super.key,
    required this.url,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.filterQuality = FilterQuality.medium,
    this.deferFallback = false,
    this.showWatermark = true,
  });

  final String url;
  final Widget fallback;
  final BoxFit fit;
  final int? cacheWidth;
  final FilterQuality filterQuality;

  /// Draws the ALSOOR mark over the photo. The network bytes stay unchanged.
  final bool showWatermark;

  /// Keeps [fallback] off the screen until the photo fails to decode.
  ///
  /// Feed cards use this so a category placeholder never covers a photo that
  /// is still loading.
  final bool deferFallback;

  @override
  Widget build(BuildContext context) {
    final Widget image;
    if (isHeicListingUrl(url)) {
      image = HeicListingPhoto(
        url: url,
        fallback: fallback,
        fit: fit,
        maxEdge: cacheWidth,
      );
    } else {
      image = CachedPublicImage(
        url: url,
        fallback: fallback,
        fit: fit,
        cacheWidth: cacheWidth,
        filterQuality: filterQuality,
        deferFallback: deferFallback,
      );
    }
    if (!showWatermark) return image;
    return ListingWatermarkedPhoto(child: image);
  }
}

/// Full-size pages for one listing. Neighbors are built as they are swiped to.
class ListingPhotoViewer extends StatefulWidget {
  const ListingPhotoViewer({
    super.key,
    required this.slides,
    required this.initialIndex,
    this.video,
  });

  final List<ListingSlide> slides;
  final int initialIndex;
  final ListingVideoSession? video;

  static Route<void> route({
    required List<ListingSlide> slides,
    required int initialIndex,
    ListingVideoSession? video,
  }) {
    return PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 180),
      reverseTransitionDuration: const Duration(milliseconds: 140),
      pageBuilder: (context, animation, secondary) => ListingPhotoViewer(
        slides: slides,
        initialIndex: initialIndex,
        video: video,
      ),
      transitionsBuilder: appPlatformTransition,
    );
  }

  @override
  State<ListingPhotoViewer> createState() => _ListingPhotoViewerState();
}

class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({
    required this.controller,
    required this.onDoubleTap,
    required this.child,
  });

  final TransformationController controller;
  final ValueChanged<Offset> onDoubleTap;
  final Widget child;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  var _zoomed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) => widget.onDoubleTap(details.localPosition),
      child: InteractiveViewer(
        transformationController: widget.controller,
        minScale: 1,
        maxScale: 4,
        panEnabled:
            _zoomed || widget.controller.value.getMaxScaleOnAxis() > 1.05,
        onInteractionEnd: (_) {
          final zoomed = widget.controller.value.getMaxScaleOnAxis() > 1.05;
          if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
        },
        child: widget.child,
      ),
    );
  }
}

class _ListingPhotoViewerState extends State<ListingPhotoViewer>
    with WidgetsBindingObserver {
  late final PageController _pages;
  late final List<TransformationController> _transforms;
  late int _index;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final start = widget.initialIndex.clamp(0, widget.slides.length - 1);
    _index = start;
    _pages = PageController(initialPage: start);
    _transforms = [
      for (var i = 0; i < widget.slides.length; i++) TransformationController(),
    ];
    final slide = widget.slides[start];
    final url = slide.videoUrl;
    if (url != null) widget.video?.open(url);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      widget.video?.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.video?.pause();
    _pages.dispose();
    for (final transform in _transforms) {
      transform.dispose();
    }
    super.dispose();
  }

  void _toggleZoom(int index, Offset focal) {
    final transform = _transforms[index];
    if (transform.value.getMaxScaleOnAxis() > 1.05) {
      transform.value = Matrix4.identity();
    } else {
      const scale = 2.5;
      final matrix = Matrix4.identity();
      matrix.translateByDouble(
        -focal.dx * (scale - 1),
        -focal.dy * (scale - 1),
        0,
        1,
      );
      matrix.scaleByDouble(scale, scale, 1, 1);
      transform.value = matrix;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.slides.length,
            allowImplicitScrolling: false,
            onPageChanged: (index) {
              if (_index < _transforms.length) {
                _transforms[_index].value = Matrix4.identity();
              }
              final slide = widget.slides[index];
              final url = slide.videoUrl;
              if (url == null) {
                widget.video?.pause();
              } else {
                widget.video?.open(url);
              }
              setState(() => _index = index);
            },
            itemBuilder: (context, index) {
              final slide = widget.slides[index];
              final videoUrl = slide.videoUrl;
              final session = widget.video;
              if (videoUrl != null && session != null) {
                return ListingVideoPlayer(
                  url: videoUrl,
                  session: session,
                  active: _index == index,
                  showSurface: _index == index,
                  allowFullscreen: false,
                  fullscreen: true,
                );
              }
              final imageUrl = slide.imageUrl;
              if (imageUrl == null) return const SizedBox.shrink();
              return _ZoomablePhoto(
                controller: _transforms[index],
                onDoubleTap: (focal) => _toggleZoom(index, focal),
                child: _ContainedListingPhoto(
                  key: ValueKey(imageUrl),
                  url: imageUrl,
                ),
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: SizedBox(
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      l10n.listingMediaCount(
                        _index + 1,
                        widget.slides.length,
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        shadows: [
                          Shadow(color: Colors.black87, blurRadius: 8),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        key: const Key('listing-media-close'),
                        tooltip: MaterialLocalizations.of(context)
                            .closeButtonTooltip,
                        onPressed: () => AppBackButton.goBack(context),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                          fixedSize: const Size(44, 44),
                          padding: EdgeInsets.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: const CircleBorder(),
                        ),
                        icon: const Icon(Icons.close_rounded, size: 28),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Photo plus a watermark locked to the contained image, inside the zoom.
class _ContainedListingPhoto extends StatefulWidget {
  const _ContainedListingPhoto({super.key, required this.url});

  final String url;

  @override
  State<_ContainedListingPhoto> createState() => _ContainedListingPhotoState();
}

class _ContainedListingPhotoState extends State<_ContainedListingPhoto> {
  Size? _imageSize;
  var _request = 0;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(_ContainedListingPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _imageSize = null;
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final generation = ++_request;
    Size? size;
    try {
      size = await listingImageSize(widget.url);
    } catch (_) {
      size = null;
    }
    if (!mounted || generation != _request) return;
    setState(() => _imageSize = size);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        final image = _imageSize;
        final rect = image == null
            ? Rect.zero
            : containedImageRect(image: image, viewport: viewport);
        return Stack(
          key: const Key('listing-photo-frame'),
          fit: StackFit.expand,
          children: [
            NetworkListingImage(
              url: widget.url,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              showWatermark: false,
              fallback: const ColoredBox(
                color: Colors.black,
                child: Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white70,
                    size: 48,
                  ),
                ),
              ),
            ),
            if (rect.width > 0 && rect.height > 0)
              Positioned(
                key: const Key('listing-watermark-bounds'),
                left: rect.left,
                top: rect.top,
                width: rect.width,
                height: rect.height,
                child: const Align(
                  alignment: Alignment.bottomRight,
                  child: ListingImageWatermark(),
                ),
              ),
          ],
        );
      },
    );
  }
}
