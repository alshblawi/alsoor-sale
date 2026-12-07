import 'dart:io';

import 'package:flutter/material.dart';

import '../data/public_image_store.dart';

/// Shows a public image from disk when it was saved on a previous launch,
/// and falls back to the network image on a first install.
class CachedPublicImage extends StatefulWidget {
  const CachedPublicImage({
    super.key,
    required this.url,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.filterQuality = FilterQuality.medium,
    this.deferFallback = false,
  });

  final String url;
  final Widget fallback;
  final BoxFit fit;
  final int? cacheWidth;
  final FilterQuality filterQuality;
  final bool deferFallback;

  @override
  State<CachedPublicImage> createState() => _CachedPublicImageState();
}

class _CachedPublicImageState extends State<CachedPublicImage> {
  File? _file;

  @override
  void initState() {
    super.initState();
    _file = PublicImageStore.peek(widget.url);
    if (_file == null) _resolve();
  }

  @override
  void didUpdateWidget(CachedPublicImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url == widget.url) return;
    _file = PublicImageStore.peek(widget.url);
    if (_file == null) _resolve();
  }

  Future<void> _resolve() async {
    final file = await PublicImageStore.ensure(widget.url);
    if (!mounted || file == null) return;
    setState(() => _file = file);
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    if (file != null) {
      return SizedBox.expand(
        child: Image.file(
          file,
          fit: widget.fit,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: widget.cacheWidth,
          filterQuality: widget.filterQuality,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => widget.fallback,
          frameBuilder: (context, child, frame, loaded) {
            if (loaded || frame != null) return child;
            if (widget.deferFallback) return const SizedBox.expand();
            return widget.fallback;
          },
        ),
      );
    }
    if (PublicImageStore.cacheable(widget.url)) return widget.fallback;
    return SizedBox.expand(
      child: Image.network(
        widget.url,
        fit: widget.fit,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: widget.cacheWidth,
        filterQuality: widget.filterQuality,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => widget.fallback,
        frameBuilder: (context, child, frame, loaded) {
          if (loaded || frame != null) return child;
          if (widget.deferFallback) return const SizedBox.expand();
          return widget.fallback;
        },
      ),
    );
  }
}
