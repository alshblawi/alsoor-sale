import '../../../core/format/english_digits.dart';
import '../../../core/format/kwd_amount.dart';
import '../../../routing/app_routes.dart';
import 'ad.dart';

const appStoreUrl = 'https://apps.apple.com/app/id6832023269';
const listingShareOrigin = 'https://alsoor.shop';

String listingShareUrl(String id) => '$listingShareOrigin/s/$id';

String? listingIdFromShareUri(Uri? uri) {
  if (uri == null) return null;
  final scheme = uri.scheme.toLowerCase();
  final parts = uri.pathSegments.where((part) => part.isNotEmpty).toList();
  if (scheme == 'alsoor') {
    if (uri.host.toLowerCase() == 's' && parts.length == 1) {
      return _shareListingId(parts.single);
    }
    if ((uri.host.isEmpty || uri.host.toLowerCase() == 'alsoor.shop') &&
        parts.length == 2 &&
        parts.first == 's') {
      return _shareListingId(parts[1]);
    }
    return null;
  }
  final host = uri.host.toLowerCase();
  if (host != 'alsoor.shop' && host != 'www.alsoor.shop') return null;
  if (parts.length != 2 || parts.first != 's') return null;
  return _shareListingId(parts[1]);
}

String? _shareListingId(String value) {
  final id = Uri.decodeComponent(value);
  if (id.length < 8 || id.contains('/')) return null;
  return id;
}

String? listingLocationFromShareUri(Uri? uri) {
  final id = listingIdFromShareUri(uri);
  if (id == null) return null;
  return AppRoutes.listingPath(id);
}

String? listingSharePrice(Ad ad) {
  if (ad.price == null) return null;
  return '${formatKwdAmount(ad.price!)} ${ad.currency}';
}

/// Removes system-written filler while leaving the seller's own wording intact.
String sellerShareText(String value) {
  return value
      .replaceAll('بحسب الإعلان', '')
      .replaceAllMapped(RegExp(r'[ \t]+([.,،])'), (match) => match.group(1)!)
      .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

String listingShareMessage({
  required String title,
  required String description,
  required String? price,
  required String id,
}) {
  final lines = [
    title.trim(),
    sellerShareText(description),
    price == null ? '' : toEnglishDigits(price.trim()),
    listingShareUrl(id),
    appStoreUrl,
  ].where((line) => line.isNotEmpty);
  return lines.join('\n');
}

String listingShareMessageFor(Ad ad) {
  return listingShareMessage(
    title: ad.title,
    description: ad.description,
    price: listingSharePrice(ad),
    id: ad.id,
  );
}

/// Opens the seller's WhatsApp chat with the text filled in. The user sends it.
Uri whatsAppListingUri(String phone, String message) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  return Uri.https('wa.me', '/$digits', {'text': message});
}
