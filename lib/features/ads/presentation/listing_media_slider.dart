import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../data/public_image_store.dart';
import '../data/public_listing.dart';
import 'listing_photo_viewer.dart';
import 'listing_video.dart';

/// Prefetch the cover photo before a listing detail opens.
void warmListingCover(BuildContext context, List<String> imageUrls) {
  if (imageUrls.isEmpty) return;
  final url = imageUrls.first;
  unawaited(PublicImageStore.ensure(url));
  if (isHeicListingUrl(url)) return;
  final width = listingCacheWidth(context, MediaQuery.sizeOf(context).width);
  unawaited(
    precacheImage(
      ResizeImage(NetworkImage(url), width: width),
      context,
      onError: (_, _) {},
    ),
  );
}

/// Horizontal photos-and-video slider with a cheap parallax page transition.
///
/// Stationary pages show exactly one clipped image. Transforms stay inside
/// each page slot so neighbors never peek at rest.
class ListingMediaSlider extends StatefulWidget {
  const ListingMediaSlider({
    super.key,
    required this.imageUrls,
    this.videoUrl,
  });

  final List<String> imageUrls;
  final String? videoUrl;

  @override
  State<ListingMediaSlider> createState() => _ListingMediaSliderState();
}

class _ListingMediaSliderState extends State<ListingMediaSlider> {
  final _session = ListingVideoSession();
  late final PageController _pages;
  var _page = 0;
  var _gallery = false;
  var _bgCursor = 0;
  static const _bgConcurrency = 2;
  var _bgBusy = 0;

  List<ListingSlide> get _slides => [
        for (final url in widget.imageUrls) ListingSlide.image(url),
        if (widget.videoUrl != null) ListingSlide.video(widget.videoUrl!),
      ];

  @override
  void initState() {
    super.initState();
    _pages = PageController(viewportFraction: 1.0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _precacheAround(0);
      _warmBackground();
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _session.dispose();
    super.dispose();
  }

  int? _cacheWidth() {
    if (!mounted) return null;
    return listingCacheWidth(context, MediaQuery.sizeOf(context).width);
  }

  Future<void> _warmUrl(String url, {required int? width}) async {
    unawaited(PublicImageStore.ensure(url));
    if (!mounted || isHeicListingUrl(url) || width == null) return;
    await precacheImage(
      ResizeImage(NetworkImage(url), width: width),
      context,
      onError: (_, _) {},
    );
  }

  void _precacheAround(int index) {
    if (!mounted) return;
    final slides = _slides;
    final width = _cacheWidth();
    for (final neighbor in [index, index - 1, index + 1]) {
      if (neighbor < 0 || neighbor >= slides.length) continue;
      final url = slides[neighbor].imageUrl;
      if (url == null) continue;
      unawaited(_warmUrl(url, width: width));
    }
  }

  void _warmBackground() {
    if (!mounted) return;
    final slides = _slides;
    final width = _cacheWidth();
    while (_bgBusy < _bgConcurrency && _bgCursor < slides.length) {
      final index = _bgCursor++;
      final url = slides[index].imageUrl;
      if (url == null) continue;
      _bgBusy++;
      unawaited(
        _warmUrl(url, width: width).whenComplete(() {
          _bgBusy--;
          _warmBackground();
        }),
      );
    }
  }

  Future<void> _openGallery(int index) async {
    final slides = _slides;
    if (slides.isEmpty || _gallery) return;
    final videoUrl = index < slides.length ? slides[index].videoUrl : null;
    setState(() => _gallery = true);
    if (videoUrl == null) {
      await _session.pause();
    } else {
      unawaited(_session.open(videoUrl));
    }
    if (!mounted) return;
    await Navigator.of(context, rootNavigator: true).push(
      ListingPhotoViewer.route(
        slides: slides,
        initialIndex: index,
        video: _session,
      ),
    );
    if (!mounted) return;
    setState(() => _gallery = false);
    await _session.pause();
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    if (slides.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final mediaColor = context.palette.silver50;
    return Column(
      children: [
        ClipRRect(
          borderRadius: AppRadii.lgAll,
          child: ColoredBox(
            color: mediaColor,
            child: SizedBox(
              height: 390,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _pages,
                    itemCount: slides.length,
                    allowImplicitScrolling: false,
                    padEnds: false,
                    clipBehavior: Clip.hardEdge,
                    onPageChanged: (index) {
                      final previous = _page < slides.length
                          ? slides[_page]
                          : null;
                      setState(() => _page = index);
                      if (previous?.isVideo == true &&
                          !slides[index].isVideo) {
                        _session.release();
                      }
                      _precacheAround(index);
                    },
                    itemBuilder: (context, index) {
                      final slide = slides[index];
                      final videoUrl = slide.videoUrl;
                      final page = videoUrl != null
                          ? ListingVideoPlayer(
                              url: videoUrl,
                              session: _session,
                              active: _page == index && !_gallery,
                              showSurface: _page == index && !_gallery,
                              onFullscreen: () => _openGallery(index),
                            )
                          : GestureDetector(
                              onTap: () => _openGallery(index),
                              behavior: HitTestBehavior.opaque,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Positioned.fill(
                                    child: ColoredBox(color: mediaColor),
                                  ),
                                  Positioned.fill(
                                    child: LayoutBuilder(
                                      builder: (context, constraints) {
                                        return NetworkListingImage(
                                          url: slide.imageUrl!,
                                          fit: BoxFit.cover,
                                          cacheWidth: listingCacheWidth(
                                            context,
                                            constraints.maxWidth,
                                          ),
                                          deferFallback: true,
                                          fallback:
                                              ColoredBox(color: mediaColor),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            );
                      return _ParallaxPage(
                        controller: _pages,
                        index: index,
                        enabled: !reduceMotion && slides.length > 1,
                        child: SizedBox.expand(child: page),
                      );
                    },
                  ),
                  PositionedDirectional(
                    top: AppSpacing.sm,
                    end: AppSpacing.sm,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: AppRadii.pillAll,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xxs,
                        ),
                        child: Text(
                          l10n.listingMediaCount(_page + 1, slides.length),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (slides.length > 1) ...[
          const SizedBox(height: AppSpacing.sm),
          _ParallaxDots(
            controller: _pages,
            count: slides.length,
            fallbackIndex: _page,
          ),
        ],
      ],
    );
  }
}

/// Gesture-driven depth clipped to the page slot so neighbors never spill.
class _ParallaxPage extends StatelessWidget {
  const _ParallaxPage({
    required this.controller,
    required this.index,
    required this.enabled,
    required this.child,
  });

  final PageController controller;
  final int index;
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final framed = RepaintBoundary(child: child);
    if (!enabled) return ClipRect(child: framed);
    return ClipRect(
      child: AnimatedBuilder(
        animation: controller,
        child: framed,
        builder: (context, child) {
          var page = index.toDouble();
          if (controller.hasClients &&
              controller.position.hasContentDimensions) {
            page = controller.page ?? page;
          }
          final delta = (page - index).clamp(-1.0, 1.0);
          final depth = delta.abs();
          // Keep motion inside the page so a settled slide shows one image.
          final scale = 1.0 - (depth * 0.05);
          final shiftX = delta * -14;
          final shiftY = depth * 6;
          return Transform(
            key: const Key('listing-media-parallax'),
            alignment: Alignment.center,
            filterQuality: FilterQuality.medium,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..translateByDouble(shiftX, shiftY, 0, 1)
              ..scaleByDouble(scale, scale, 1, 1),
            child: child,
          );
        },
      ),
    );
  }
}

class _ParallaxDots extends StatelessWidget {
  const _ParallaxDots({
    required this.controller,
    required this.count,
    required this.fallbackIndex,
  });

  final PageController controller;
  final int count;
  final int fallbackIndex;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        var page = fallbackIndex.toDouble();
        if (controller.hasClients &&
            controller.position.hasContentDimensions) {
          page = controller.page ?? page;
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var index = 0; index < count; index++)
              Builder(
                builder: (context) {
                  final closeness =
                      (1.0 - (page - index).abs()).clamp(0.0, 1.0);
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 6,
                    width: 6 + closeness * 12,
                    decoration: BoxDecoration(
                      color: Color.lerp(
                        palette.silver400,
                        palette.textPrimary,
                        closeness,
                      ),
                      borderRadius: AppRadii.pillAll,
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
