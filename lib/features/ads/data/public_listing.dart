import '../../categories/domain/ad_category.dart';
import '../../categories/domain/ad_subcategory.dart';
import '../../listings/domain/catalog_fields.dart';
import '../../listings/domain/listing_input.dart';
import '../domain/ad.dart';
import '../domain/listing_specs.dart';

const String listingImagesBucket = 'listing-images';
const String listingVideosBucket = 'listing-videos';

const Set<String> _usableListingMimes = {
  'image/jpeg',
  'image/jpg',
  'image/png',
  'image/webp',
  'image/heic',
  'image/heif',
};

/// True when a stored row is an uploaded listing photo.
///
/// HEIC is included. The file stays in storage, and the feed decodes it for
/// display instead of replacing it with the ALSOOR logo.
bool isDisplayableListingPhoto(String path, String mimeType) {
  final clean = path.trim();
  if (clean.isEmpty || clean.contains('..')) return false;
  final mime = mimeType.trim().toLowerCase();
  if (mime.isEmpty) return true;
  return _usableListingMimes.contains(mime);
}

/// True when [url] points at an HEIC or HEIF listing photo.
bool isHeicListingUrl(String url) {
  final path = (Uri.tryParse(url.trim())?.path ?? url).toLowerCase();
  return path.endsWith('.heic') || path.endsWith('.heif');
}

/// True when the row is an active listing. Age does not hide it.
bool isActivePublicListing(Map<String, dynamic> row, DateTime now) {
  return row['status'] == 'active';
}

/// Active listings, plus sold listings still inside the public 30-day window.
bool isVisiblePublicListing(Map<String, dynamic> row, DateTime now) {
  if (row['status'] == 'sold') {
    final soldAt = _time(row['sold_at']);
    if (soldAt == null) return false;
    if (!soldAt.toUtc().isAfter(
      now.toUtc().subtract(const Duration(days: 30)),
    )) {
      return false;
    }
  } else if (!isActivePublicListing(row, now)) {
    return false;
  }
  return true;
}

/// PostgREST filter matching [isVisiblePublicListing].
String publicListingFilter({DateTime? now}) {
  final clock = (now ?? DateTime.now()).toUtc();
  final soldAfter =
      '"${clock.subtract(const Duration(days: 30)).toIso8601String()}"';
  return 'status.eq.active,and(status.eq.sold,sold_at.gt.$soldAfter)';
}

/// Maps one PostgREST listing row, including city, category, and media.
///
/// Returns null when the row is not an active public listing or its category
/// is not one of the app's categories. A subcategory uses its parent category.
Ad? parsePublicListing(
  Map<String, dynamic> row, {
  required String Function(String bucket, String path) publicUrl,
  required DateTime now,
}) {
  if (!isVisiblePublicListing(row, now)) return null;
  final id = row['id'];
  final title = row['title'];
  final categorySlug = _text(_map(row['categories'])?['slug']);
  final category = categoryForStoredSlug(categorySlug);
  final subcategorySlug =
      AdSubcategory.values.any((item) => item.slug == categorySlug)
      ? categorySlug
      : null;
  final createdAt = _time(row['created_at']);
  if (id is! String || id.isEmpty || title is! String || title.isEmpty) {
    return null;
  }
  if (category == null || createdAt == null) return null;

  final city = _map(row['cities']);
  final images = <({int position, String url})>[];
  String? videoUrl;
  for (final media in _list(row['listing_media'])) {
    final path = _text(media['storage_path']);
    if (path.isEmpty) continue;
    if (media['media_type'] == 'video') {
      videoUrl ??= publicUrl(listingVideosBucket, path);
      continue;
    }
    if (media['media_type'] != 'image') continue;
    if (!isDisplayableListingPhoto(path, _text(media['mime_type']))) continue;
    final url = publicUrl(listingImagesBucket, path).trim();
    if (url.isEmpty) continue;
    final position = media['position'];
    images.add((
      position: position is num ? position.toInt() : images.length,
      url: url,
    ));
  }
  images.sort((a, b) => a.position.compareTo(b.position));

  final latitude = _number(row['latitude'])?.toDouble();
  final longitude = _number(row['longitude'])?.toDouble();
  final hasPin = latitude != null && longitude != null;
  final seller = _map(row['profiles']);
  final company = _map(row['companies']);
  final publishedPhone = row['contact_phone_published'] == true;
  final phone = _text(row['contact_phone']);
  final ownerId = _text(row['owner_id']);
  final avatarPath = _text(seller?['avatar_path']);
  final categoryMap = _map(row['categories']);

  return Ad(
    id: id,
    title: title,
    description: _text(row['description']),
    price: _number(row['price_kwd']),
    currency: 'KWD',
    cityEn: _text(city?['name_en']),
    cityAr: _text(city?['name_ar']),
    category: category,
    subcategorySlug: subcategorySlug,
    createdAt: createdAt.toLocal(),
    rankedAt: _time(row['ranked_at'])?.toLocal(),
    imageUrls: [for (final image in images) image.url],
    videoUrl: videoUrl,
    latitude: hasPin ? latitude : null,
    longitude: hasPin ? longitude : null,
    sellerName: _text(seller?['display_name']),
    sellerBio: _text(seller?['bio']),
    sellerAvatarUrl: _safeAvatar(avatarPath, publicUrl),
    companyNameEn: _text(company?['name_en']),
    companyNameAr: _text(company?['name_ar']),
    contactPhone: publishedPhone && GccPhone.isE164(phone) ? phone : null,
    ownerId: ownerId.isEmpty ? null : ownerId,
    companyId: _text(row['company_id']).isEmpty
        ? null
        : _text(row['company_id']),
    condition: _text(row['condition']).isEmpty ? null : _text(row['condition']),
    sellerVerified: seller?['is_verified'] == true,
    companyVerified: company?['is_verified'] == true,
    sold: row['status'] == 'sold',
    pinned: row['pinned_at'] != null,
    viewCount: _viewCount(row),
    listingNumber: _listingNumber(row),
    applicationsClosed: applicationsClosed(
      _map(row['attributes'])?['application_deadline'],
      now,
    ),
    onBid: row['pricing_mode'] == 'bid',
    currentOffer: row['pricing_mode'] == 'bid'
        ? _number(row['offer_kwd'])
        : null,
    simulated: row['listing_origin'] == 'simulated',
    inAppChat:
        row['in_app_chat'] != false && row['listing_origin'] != 'simulated',
    modelYear: vehicleCardYear(row['attributes']),
    mileageText: vehicleCardMileage(row['attributes']),
    specs: buildListingSpecs(
      attributes: row['attributes'],
      definitions: categoryMap?['category_attributes'],
      categorySlug: category.slug,
      condition: _text(row['condition']).isEmpty
          ? null
          : _text(row['condition']),
    ),
  );
}

/// Known catalog slugs keep their parent. A newer child slug still belongs
/// to the top-level category encoded in its prefix, so the listing is not
/// dropped from the category it was published in.
AdCategory? categoryForStoredSlug(String slug) {
  final known = AdSubcategory.parentOf(slug);
  if (known != null) return known;
  final head = slug.split('-').first;
  return AdCategory.fromSlug(head);
}

String? _safeAvatar(
  String path,
  String Function(String bucket, String path) publicUrl,
) {
  if (path.isEmpty || path.contains('..') || path.contains('://')) return null;
  return publicUrl('avatars', path);
}

Map<String, dynamic>? _map(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  if (value is List && value.isNotEmpty) return _map(value.first);
  return null;
}

List<Map<String, dynamic>> _list(Object? value) {
  if (value is! List) return const [];
  return [for (final item in value) ?_map(item)];
}

String _text(Object? value) => value is String ? value : '';

num? _number(Object? value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value);
  return null;
}

DateTime? _time(Object? value) {
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

/// Stats are loaded only for listing details. A missing embed stays null
/// so the screen does not invent a zero.
int? _viewCount(Map<String, dynamic> row) {
  if (!row.containsKey('listing_stats') || row['listing_stats'] == null) {
    return null;
  }
  final stats = _map(row['listing_stats']);
  if (stats == null || !stats.containsKey('view_count')) return null;
  return _whole(stats['view_count']);
}

int? _listingNumber(Map<String, dynamic> row) {
  if (!row.containsKey('listing_number')) return null;
  return _whole(row['listing_number']);
}

int? _whole(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}
