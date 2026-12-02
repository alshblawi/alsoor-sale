import 'package:flutter/widgets.dart';

/// An http(s) image URL, or null when the value is blank or not a web URL.
///
/// Empty and non-http values must not reach [Image.network] or [NetworkImage].
/// Those constructors assert on an empty URL in debug builds.
String? httpImageUrl(String? url) {
  final text = url?.trim() ?? '';
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  if (uri == null ||
      !uri.hasScheme ||
      (uri.scheme != 'http' && uri.scheme != 'https')) {
    return null;
  }
  return text;
}

ImageProvider<Object>? httpAvatar(String? url) {
  final safe = httpImageUrl(url);
  if (safe == null) return null;
  return NetworkImage(safe);
}
