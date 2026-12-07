import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../data/public_listing.dart';

const _listingImageChannel = MethodChannel('forsale/listing_images');

/// In-memory JPEG previews. The stored HEIC file is never replaced.
final _previewCache = <String, Uint8List>{};

/// Shows an HEIC listing photo by decoding a preview in memory.
///
/// Flutter's image codec cannot read HEIC. iOS ImageIO and Android
/// ImageDecoder produce a JPEG for this widget only.
class HeicListingPhoto extends StatefulWidget {
  const HeicListingPhoto({
    super.key,
    required this.url,
    required this.fallback,
    required this.fit,
    this.maxEdge,
  });

  final String url;
  final Widget fallback;
  final BoxFit fit;
  final int? maxEdge;

  @override
  State<HeicListingPhoto> createState() => _HeicListingPhotoState();
}

class _HeicListingPhotoState extends State<HeicListingPhoto> {
  Uint8List? _preview;
  var _failed = false;
  var _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(HeicListingPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.maxEdge != widget.maxEdge) {
      _failed = false;
      _preview = _previewCache[_cacheKey];
      _load();
    }
  }

  String get _cacheKey => '${widget.url}@${widget.maxEdge ?? 0}';

  Future<void> _load() async {
    final generation = ++_request;
    final cached = _previewCache[_cacheKey];
    if (cached != null) {
      if (mounted) setState(() => _preview = cached);
      return;
    }
    try {
      final preview = await previewListingHeic(
        widget.url,
        maxEdge: widget.maxEdge,
      );
      if (!mounted || generation != _request) return;
      setState(() => _preview = preview);
    } catch (_) {
      if (!mounted || generation != _request) return;
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    if (preview != null) {
      return SizedBox.expand(
        child: Image.memory(
          preview,
          fit: widget.fit,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => widget.fallback,
        ),
      );
    }
    if (_failed) return widget.fallback;
    return const SizedBox.expand();
  }
}

/// Downloads [url] and returns a JPEG preview. Does not write storage.
///
/// Tests replace this with an in-memory preview so cards do not fetch photos.
Future<Uint8List> Function(String url, {int? maxEdge}) listingHeicPreview =
    downloadListingHeic;

Future<Uint8List> previewListingHeic(String url, {int? maxEdge}) {
  return listingHeicPreview(url, maxEdge: maxEdge);
}

Future<Uint8List> downloadListingHeic(String url, {int? maxEdge}) async {
  final key = '$url@${maxEdge ?? 0}';
  final cached = _previewCache[key];
  if (cached != null) return cached;
  if (!isHeicListingUrl(url)) {
    throw StateError('Not an HEIC listing photo');
  }
  final uri = Uri.tryParse(url.trim());
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
    throw StateError('Listing photo URL is not fetchable');
  }
  final response = await http.get(uri);
  if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
    throw StateError('Listing photo is unavailable');
  }
  final edge = maxEdge == null || maxEdge < 1 ? 1600 : maxEdge;
  final raw = await _listingImageChannel.invokeMethod<Object?>('previewJpeg', {
    'bytes': response.bodyBytes,
    'maxEdge': edge,
  });
  final preview = _bytes(raw);
  if (preview == null || preview.isEmpty) {
    throw StateError('Listing photo could not be decoded');
  }
  if (_previewCache.length > 24) {
    _previewCache.remove(_previewCache.keys.first);
  }
  _previewCache[key] = preview;
  return preview;
}

Uint8List? _bytes(Object? value) {
  if (value is Uint8List) return value;
  if (value is List<int>) return Uint8List.fromList(value);
  return null;
}
