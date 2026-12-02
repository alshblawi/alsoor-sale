/// A public HTTPS address a customer may open. Returns null when the
/// address is empty, malformed, or points at a local or private host.
/// The host is lowercased. The rest of the address is left unchanged.
String? publicHttpsUrl(String raw) {
  final text = raw.trim();
  if (text.isEmpty || text.contains(' ') || text.contains('\\')) return null;
  final uri = Uri.tryParse(text);
  if (uri == null || uri.scheme != 'https' || !uri.hasAuthority) return null;
  if (uri.userInfo.isNotEmpty || uri.host.isEmpty) return null;
  final host = uri.host.toLowerCase();
  if (_blockedHost(host)) return null;
  final at = text.toLowerCase().indexOf('://$host');
  if (at < 0) return null;
  final hostStart = at + 3;
  final hostEnd = hostStart + host.length;
  if (text.substring(hostStart, hostEnd) == host) return text;
  return text.replaceRange(hostStart, hostEnd, host);
}

bool _blockedHost(String host) {
  if (host == 'localhost' ||
      host.endsWith('.localhost') ||
      host.endsWith('.local') ||
      host.endsWith('.internal')) {
    return true;
  }
  if (host.contains(':') || host.contains('[')) return true;
  if (!host.contains('.')) return true;
  final parts = host.split('.');
  if (parts.length == 4 && parts.every((part) => int.tryParse(part) != null)) {
    final numbers = [for (final part in parts) int.parse(part)];
    if (numbers.any((number) => number < 0 || number > 255)) return true;
    final a = numbers[0];
    final b = numbers[1];
    if (a == 0 || a == 10 || a == 127) return true;
    if (a == 169 && b == 254) return true;
    if (a == 192 && b == 168) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
  }
  return !RegExp(r'^[a-z0-9.-]+$').hasMatch(host);
}
