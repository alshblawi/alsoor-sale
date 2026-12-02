import '../../ads/domain/listing_specs.dart';
import '../../listings/domain/listing_input.dart';
import '../domain/account_models.dart';

Map<String, dynamic>? readMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return null;
}

List<Map<String, dynamic>> readRows(Object? value) {
  if (value is! List) return const [];
  final rows = <Map<String, dynamic>>[];
  for (final item in value) {
    final row = readMap(item);
    if (row != null) rows.add(row);
  }
  return rows;
}

num? readNum(Object? value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value);
  return null;
}

DateTime? readTime(Object? value) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
  return null;
}

String readText(Object? value) => value is String ? value.trim() : '';

String? _publishedPhone(Object? value) {
  final phone = readText(value);
  return GccPhone.isE164(phone) ? phone : null;
}

OwnedListing? parseOwnedListing(Map<String, dynamic> row) {
  final id = readText(row['id']);
  final title = readText(row['title']);
  if (id.isEmpty || title.isEmpty) return null;
  final city = readMap(row['cities']);
  return OwnedListing(
    id: id,
    title: title,
    status: readText(row['status']),
    priceKwd: readNum(row['price_kwd']),
    cityEn: readText(city?['name_en']),
    cityAr: readText(city?['name_ar']),
    createdAt:
        readTime(row['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    expiresAt: readTime(row['expires_at']),
    contactPhone: _publishedPhone(row['contact_phone']),
  );
}

FavoriteItem? parseFavorite(
  Map<String, dynamic> row, {
  String Function(String path)? imageUrl,
}) {
  final id = readText(row['id']);
  if (id.isEmpty) return null;
  final listing = readMap(row['listings']);
  if (listing == null) {
    return FavoriteItem(
      id: id,
      listingId: _optional(row['listing_id']),
      title: '',
      priceKwd: null,
      status: '',
      expiresAt: null,
      unavailable: true,
    );
  }
  final city = readMap(listing['cities']);
  final category = readMap(listing['categories']);
  final seller = readMap(listing['profiles']);
  final company = readMap(listing['companies']);
  final path = _favoriteImagePath(listing['listing_media']);
  final resolved = path == null || imageUrl == null ? null : imageUrl(path);
  return FavoriteItem(
    id: id,
    listingId: _optional(listing['id']) ?? _optional(row['listing_id']),
    title: readText(listing['title']),
    priceKwd: readNum(listing['price_kwd']),
    status: readText(listing['status']),
    expiresAt: readTime(listing['expires_at']),
    unavailable: false,
    cityEn: readText(city?['name_en']),
    cityAr: readText(city?['name_ar']),
    categorySlug: readText(category?['slug']),
    createdAt: readTime(listing['created_at']),
    imageUrl: resolved,
    pinned: listing['pinned_at'] != null,
    sellerVerified: seller?['is_verified'] == true,
    companyVerified: company?['is_verified'] == true,
    modelYear: vehicleCardYear(listing['attributes']),
    mileageText: vehicleCardMileage(listing['attributes']),
    onBid: listing['pricing_mode'] == 'bid',
    currentOffer: listing['pricing_mode'] == 'bid'
        ? readNum(listing['offer_kwd'])
        : null,
  );
}

String? _favoriteImagePath(Object? media) {
  final rows = List<Map<String, dynamic>>.of(readRows(media));
  rows.sort((a, b) {
    final left = readNum(a['position']) ?? 0;
    final right = readNum(b['position']) ?? 0;
    return left.compareTo(right);
  });
  for (final row in rows) {
    if (row['media_type'] != 'image') continue;
    final path = readText(row['storage_path']);
    if (path.isNotEmpty) return path;
  }
  return null;
}

FollowEntry? parseFollowed(Map<String, dynamic> row) {
  final id = readText(row['id']);
  if (id.isEmpty) return null;
  final company = readMap(row['followed_company']);
  if (company != null) {
    final english = readText(company['name_en']);
    final arabic = readText(company['name_ar']);
    return FollowEntry(
      id: id,
      name: english,
      alternateName: arabic.isEmpty ? null : arabic,
      isCompany: true,
      unavailable: english.isEmpty && arabic.isEmpty,
      subjectId: _subject(company['id']),
      avatarUrl: _optionalPath(company['logo_path']),
      followerCount: readNum(company['follower_count'])?.toInt() ?? 0,
      isFollowing: true,
    );
  }
  final user = readMap(row['followed_user']);
  final name = readText(user?['display_name']);
  return FollowEntry(
    id: id,
    name: name,
    alternateName: null,
    isCompany: false,
    unavailable: name.isEmpty,
    subjectId: _subject(user?['id']),
    avatarUrl: _optionalPath(user?['avatar_path']),
    followerCount: readNum(user?['follower_count'])?.toInt() ?? 0,
    isFollowing: true,
  );
}

FollowEntry? parseFollower(Map<String, dynamic> row) {
  final id = readText(row['id']);
  if (id.isEmpty) return null;
  final user = readMap(row['follower']);
  final name = readText(user?['display_name']);
  return FollowEntry(
    id: id,
    name: name,
    alternateName: null,
    isCompany: false,
    unavailable: name.isEmpty,
    subjectId: _subject(user?['id']),
    avatarUrl: _optionalPath(user?['avatar_path']),
    followerCount: readNum(user?['follower_count'])?.toInt() ?? 0,
  );
}

String? _subject(Object? value) {
  final id = readText(value);
  return id.isEmpty ? null : id;
}

String? _optionalPath(Object? value) {
  final path = readText(value);
  return path.isEmpty ? null : path;
}

InboxNotice? parseNotice(Map<String, dynamic> row) {
  final id = readText(row['id']);
  if (id.isEmpty) return null;
  return InboxNotice(
    id: id,
    titleEn: readText(row['title_en']),
    titleAr: readText(row['title_ar']),
    bodyEn: readText(row['body_en']),
    bodyAr: readText(row['body_ar']),
    entityType: _optional(row['entity_type']),
    entityId: _optional(row['entity_id']),
    createdAt:
        readTime(row['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    read: row['read_at'] != null,
    type: readText(row['type']),
  );
}

SupportTicketSummary? parseTicket(Map<String, dynamic> row) {
  final id = readText(row['id']);
  final subject = readText(row['subject']);
  if (id.isEmpty || subject.isEmpty) return null;
  final named = readText(row['requester_name']);
  final profile = readMap(row['profiles']);
  final requester = named.isNotEmpty
      ? named
      : readText(profile?['display_name']);
  final category = readText(row['category']);
  return SupportTicketSummary(
    id: id,
    subject: subject,
    status: readText(row['status']),
    category: category.isEmpty ? 'other' : category,
    updatedAt:
        readTime(row['updated_at']) ??
        readTime(row['created_at']) ??
        DateTime.fromMillisecondsSinceEpoch(0),
    requesterName: requester.isEmpty ? null : requester,
    unread: row['unread'] == true,
  );
}

SupportChatMessage? parseSupportMessage(Map<String, dynamic> row) {
  final id = readText(row['id']);
  final body = row['body'];
  if (id.isEmpty || body is! String || body.trim().isEmpty) return null;
  return SupportChatMessage(
    id: id,
    body: body.trim(),
    isStaff: row['is_staff'] == true,
    authorId: _optional(row['author_id']),
    createdAt:
        readTime(row['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
  );
}

String? _optional(Object? value) {
  final text = readText(value);
  return text.isEmpty ? null : text;
}
