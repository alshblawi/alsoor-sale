/// Kuwaiti dinar amounts stored as fils. 1 KWD = 1000 fils.
int? kwdToFils(String raw) {
  final text = raw.trim();
  if (!RegExp(r'^\d{1,9}(\.\d{1,3})?$').hasMatch(text)) return null;
  final parts = text.split('.');
  final whole = int.parse(parts[0]);
  final fraction = parts.length == 1 ? 0 : int.parse(parts[1].padRight(3, '0'));
  final fils = whole * 1000 + fraction;
  if (fils > 100000000000) return null;
  return fils;
}

String filsToKwd(int fils) {
  final safe = fils < 0 ? 0 : fils;
  final whole = safe ~/ 1000;
  final fraction = (safe % 1000).toString().padLeft(3, '0');
  return '$whole.$fraction';
}
