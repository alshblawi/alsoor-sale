import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../data/public_listing.dart';
import 'listing_photo_viewer.dart';
import 'listing_video.dart';

/// Horizontal photos-and-video slider. Only the visible page and its image
/// neighbors are decoded. The video controller is created on play.
class ListingMediaSlider extends StatefulWidget {
  const ListingMediaSlider({
    super.key,
    required this.imageUrls,
    required this.fallbackEmoji,
    this.videoUrl,
  });

  final List<String> imageUrls;
  final String? videoUrl;
  final String fallbackEmoji;

  @override
  State<ListingMediaSlider> createState() => _ListingMediaSliderState();
}

class _ListingMediaSliderState extends State<ListingMediaSlider> {
  final _session = ListingVideoSession();
  late final PageController _pages;
  var _page = 0;
  var _gallery = false;

  List<ListingSlide> get _slides => [
    for (final url in widget.imageUrls) ListingSlide.image(url),
    if (widget.videoUrl != null) ListingSlide.video(widget.videoUrl!),
  ];

  @override
  void initState() {
    super.initState();
    _pages = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _precache(0));
  }

  @override
  void dispose() {
    _pages.dispose();
    _session.dispose();
    super.dispose();
  }

  void _precache(int index) {
    if (!mounted) return;
    final slides = _slides;
    final width = listingCacheWidth(context, MediaQuery.sizeOf(context).width);
    for (final neighbor in [index - 1, index + 1]) {
      if (neighbor < 0 || neighbor >= slides.length) continue;
      final url = slides[neighbor].imageUrl;
      if (url == null || isHeicListingUrl(url)) continue;
      precacheImage(ResizeImage(NetworkImage(url), width: width), context);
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
    return Column(
      children: [
        ClipRRect(
          borderRadius: AppRadii.lgAll,
          child: SizedBox(
            height: 390,
            child: Stack(
              children: [
                PageView.builder(
                  controller: _pages,
                  itemCount: slides.length,
                  allowImplicitScrolling: false,
                  onPageChanged: (index) {
                    final previous = _page < slides.length
                        ? slides[_page]
                        : null;
                    setState(() => _page = index);
                    if (previous?.isVideo == true && !slides[index].isVideo) {
                      _session.release();
                    }
                    _precache(index);
                  },
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    final videoUrl = slide.videoUrl;
                    if (videoUrl != null) {
                      return ListingVideoPlayer(
                        url: videoUrl,
                        session: _session,
                        active: _page == index && !_gallery,
                        showSurface: _page == index && !_gallery,
                        onFullscreen: () => _openGallery(index),
                      );
                    }
                    return GestureDetector(
                      onTap: () => _openGallery(index),
                      child: NetworkListingImage(
                        url: slide.imageUrl!,
                        cacheWidth: listingCacheWidth(
                          context,
                          MediaQuery.sizeOf(context).width,
                        ),
                        fallback: _SliderFallback(emoji: widget.fallbackEmoji),
                      ),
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
        if (slides.length > 1) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var index = 0; index < slides.length; index++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 6,
                  width: index == _page ? 18 : 6,
                  decoration: BoxDecoration(
                    color: index == _page
                        ? context.palette.textPrimary
                        : context.palette.silver400,
                    borderRadius: AppRadii.pillAll,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SliderFallback extends StatelessWidget {
  const _SliderFallback({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: context.palette.heroGradient),
      child: Center(
        child: Text(
          emoji,
          textAlign: TextAlign.center,
          style: const TextStyle(inherit: false, fontSize: 48, height: 1),
        ),
      ),
    );
  }
}
