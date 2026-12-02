/// A listing the signed-in user owns, including drafts and expired ads.
class OwnedListing {
  const OwnedListing({
    required this.id,
    required this.title,
    required this.status,
    required this.priceKwd,
    required this.cityEn,
    required this.cityAr,
    required this.createdAt,
    required this.expiresAt,
    this.contactPhone,
    this.reactionUpCount,
    this.reactionDownCount,
    this.viewCount,
    this.contactCount,
    this.favoriteCount,
    this.shareCount,
    this.views7,
    this.views30,
  });

  final String id;
  final String title;
  final String status;
  final num? priceKwd;
  final String cityEn;
  final String cityAr;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final String? contactPhone;

  /// Null until `listing_stats` reaction counts have been read.
  /// Zero is a real count. These are not seller ratings.
  final int? reactionUpCount;
  final int? reactionDownCount;

  /// Null until `listing_stats` has been read. Daily totals stay null when
  /// the seller cannot read `listing_daily_stats`.
  final int? viewCount;
  final int? contactCount;
  final int? favoriteCount;
  final int? shareCount;
  final int? views7;
  final int? views30;

  /// Public details load unexpired active ads and sold ads.
  bool canOpenAt(DateTime now) {
    if (status == 'sold') return true;
    return status == 'active';
  }

  /// The owner can mark an active or reserved listing as sold.
  bool canMarkSoldAt(DateTime now) {
    if (status != 'active' && status != 'reserved') return false;
    return !expiredAt(now);
  }

  String cityFor(String languageCode) {
    if (languageCode == 'ar' && cityAr.trim().isNotEmpty) return cityAr;
    if (cityEn.trim().isNotEmpty) return cityEn;
    return cityAr;
  }

  bool get isDraft => status == 'draft';

  bool get isRemoved => status == 'removed';

  bool get isSuspended => status == 'suspended';

  /// True only when an administrator or the expiry job marked the ad expired.
  /// A publication date never does that.
  bool expiredAt(DateTime now) {
    return status == 'expired';
  }

  bool get canEdit => !isRemoved && !isSuspended;

  bool canRepublishAt(DateTime now) => expiredAt(now);

  bool get canPublishDraft => isDraft;

  OwnedListing copyWith({
    int? reactionUpCount,
    int? reactionDownCount,
    int? viewCount,
    int? contactCount,
    int? favoriteCount,
    int? shareCount,
    int? views7,
    int? views30,
  }) {
    return OwnedListing(
      id: id,
      title: title,
      status: status,
      priceKwd: priceKwd,
      cityEn: cityEn,
      cityAr: cityAr,
      createdAt: createdAt,
      expiresAt: expiresAt,
      contactPhone: contactPhone,
      reactionUpCount: reactionUpCount ?? this.reactionUpCount,
      reactionDownCount: reactionDownCount ?? this.reactionDownCount,
      viewCount: viewCount ?? this.viewCount,
      contactCount: contactCount ?? this.contactCount,
      favoriteCount: favoriteCount ?? this.favoriteCount,
      shareCount: shareCount ?? this.shareCount,
      views7: views7 ?? this.views7,
      views30: views30 ?? this.views30,
    );
  }
}

/// A thumbs-up or thumbs-down on a listing. Not a seller review.
enum ListingReaction { up, down }

class ListingReactionSummary {
  const ListingReactionSummary({
    required this.upCount,
    required this.downCount,
    this.mine,
  });

  final int upCount;
  final int downCount;
  final ListingReaction? mine;
}

/// One saved listing. [unavailable] means the listing row is hidden by RLS.
class FavoriteItem {
  const FavoriteItem({
    required this.id,
    required this.listingId,
    required this.title,
    required this.priceKwd,
    required this.status,
    required this.expiresAt,
    required this.unavailable,
    this.cityEn = '',
    this.cityAr = '',
    this.categorySlug = '',
    this.createdAt,
    this.imageUrl,
    this.pinned = false,
    this.sellerVerified = false,
    this.companyVerified = false,
    this.modelYear,
    this.mileageText,
    this.onBid = false,
    this.currentOffer,
  });

  final String id;
  final String? listingId;
  final String title;
  final num? priceKwd;
  final String status;
  final DateTime? expiresAt;
  final bool unavailable;
  final String cityEn;
  final String cityAr;
  final String categorySlug;
  final DateTime? createdAt;
  final String? imageUrl;
  final bool pinned;
  final bool sellerVerified;
  final bool companyVerified;
  final String? modelYear;
  final String? mileageText;
  final bool onBid;
  final num? currentOffer;

  bool canOpenAt(DateTime now) {
    final listing = listingId;
    if (unavailable || listing == null || listing.isEmpty) return false;
    if (status == 'sold') return true;
    return status == 'active';
  }
}

/// A person or company in the signed-in user's follow graph.
class FollowEntry {
  const FollowEntry({
    required this.id,
    required this.name,
    required this.alternateName,
    required this.isCompany,
    required this.unavailable,
    this.subjectId,
    this.avatarUrl,
    this.followerCount = 0,
    this.isFollowing = false,
  });

  /// Follow-row id. Opening the profile uses [subjectId].
  final String id;
  final String name;
  final String? alternateName;
  final bool isCompany;
  final bool unavailable;

  /// Profile or company id. Null when the row did not include it.
  final String? subjectId;
  final String? avatarUrl;
  final int followerCount;
  final bool isFollowing;

  FollowEntry copyWith({bool? isFollowing}) {
    return FollowEntry(
      id: id,
      name: name,
      alternateName: alternateName,
      isCompany: isCompany,
      unavailable: unavailable,
      subjectId: subjectId,
      avatarUrl: avatarUrl,
      followerCount: followerCount,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }

  String label(String languageCode) {
    if (languageCode == 'ar') {
      final arabic = alternateName?.trim() ?? '';
      if (arabic.isNotEmpty) return arabic;
    }
    final primary = name.trim();
    if (primary.isNotEmpty) return primary;
    return alternateName?.trim() ?? '';
  }
}

/// One public listing shown on a seller or company profile.
class SellerListing {
  const SellerListing({required this.id, required this.title, this.price});

  final String id;
  final String title;
  final num? price;
}

/// A public person or approved company that can be followed.
class PublicProfile {
  const PublicProfile({
    required this.id,
    required this.name,
    required this.alternateName,
    required this.bio,
    required this.followerCount,
    required this.isCompany,
    required this.isFollowing,
    this.ownerId,
    this.avatarUrl,
    this.listings = const [],
    this.verified = false,
    this.phone,
    this.website,
    this.countryName,
    this.countryNameAr,
    this.userNumber,
    this.licenseNumber,
  });

  final String id;
  final String name;
  final String? alternateName;
  final String bio;
  final int followerCount;
  final bool isCompany;
  final bool isFollowing;

  /// Set for a company. Used to hide follow and chat on the owner's profile.
  final String? ownerId;
  final String? avatarUrl;
  final List<SellerListing> listings;

  /// Set by an administrator. A profile cannot turn this on itself.
  final bool verified;

  /// Public company contact. Documents are never included here.
  final String? phone;
  final String? website;
  final String? countryName;
  final String? countryNameAr;

  /// Permanent public account number. Null until the column is available.
  final int? userNumber;

  /// Public commercial license number. Document images are never included.
  final String? licenseNumber;

  PublicProfile copyWith({
    bool? isFollowing,
    int? followerCount,
    List<SellerListing>? listings,
    String? avatarUrl,
  }) {
    return PublicProfile(
      id: id,
      name: name,
      alternateName: alternateName,
      bio: bio,
      followerCount: followerCount ?? this.followerCount,
      isCompany: isCompany,
      isFollowing: isFollowing ?? this.isFollowing,
      ownerId: ownerId,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      listings: listings ?? this.listings,
      verified: verified,
      phone: phone,
      website: website,
      countryName: countryName,
      countryNameAr: countryNameAr,
      userNumber: userNumber,
      licenseNumber: licenseNumber,
    );
  }

  String label(String languageCode) {
    if (languageCode == 'ar') {
      final arabic = alternateName?.trim() ?? '';
      if (arabic.isNotEmpty) return arabic;
    }
    final primary = name.trim();
    if (primary.isNotEmpty) return primary;
    return alternateName?.trim() ?? '';
  }
}

/// One inbox row, read or unread. History is every row still stored.
class InboxNotice {
  const InboxNotice({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
    required this.entityType,
    required this.entityId,
    required this.createdAt,
    required this.read,
    this.type = '',
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final String bodyEn;
  final String bodyAr;
  final String? entityType;
  final String? entityId;
  final DateTime createdAt;
  final bool read;
  final String type;

  String titleFor(String languageCode) {
    if (languageCode == 'ar' && titleAr.trim().isNotEmpty) return titleAr;
    if (titleEn.trim().isNotEmpty) return titleEn;
    return titleAr;
  }

  String bodyFor(String languageCode) {
    if (languageCode == 'ar' && bodyAr.trim().isNotEmpty) return bodyAr;
    if (bodyEn.trim().isNotEmpty) return bodyEn;
    return bodyAr;
  }

  InboxNotice copyWith({bool? read}) {
    return InboxNotice(
      id: id,
      titleEn: titleEn,
      titleAr: titleAr,
      bodyEn: bodyEn,
      bodyAr: bodyAr,
      entityType: entityType,
      entityId: entityId,
      createdAt: createdAt,
      read: read ?? this.read,
      type: type,
    );
  }
}

class SupportTicketSummary {
  const SupportTicketSummary({
    required this.id,
    required this.subject,
    required this.status,
    required this.updatedAt,
    this.category = 'other',
    this.requesterName,
    this.unread = false,
  });

  final String id;
  final String subject;
  final String status;
  final String category;
  final DateTime updatedAt;
  final String? requesterName;
  final bool unread;
}

class SupportChatMessage {
  const SupportChatMessage({
    required this.id,
    required this.body,
    required this.isStaff,
    required this.authorId,
    required this.createdAt,
  });

  final String id;
  final String body;
  final bool isStaff;
  final String? authorId;
  final DateTime createdAt;
}

class SupportThread {
  const SupportThread({
    required this.subject,
    required this.status,
    required this.messages,
    this.category = 'other',
    this.requesterName,
  });

  final String subject;
  final String status;
  final String category;
  final List<SupportChatMessage> messages;
  final String? requesterName;

  bool get isClosed => status == 'closed';
}

/// One row from `public.saved_searches` owned by the signed-in user.
class SavedSearch {
  const SavedSearch({
    required this.id,
    required this.name,
    required this.query,
  });

  final String id;
  final String name;
  final String query;
}

enum SupportFieldError { subject, message }

/// Client-side limits that match `support_tickets.subject` and
/// `support_messages.body`. The database still enforces them.
SupportFieldError? validateSupportDraft({
  required String subject,
  required String body,
}) {
  final trimmedSubject = subject.trim();
  final trimmedBody = body.trim();
  if (trimmedSubject.length < 3 || trimmedSubject.length > 150) {
    return SupportFieldError.subject;
  }
  if (trimmedBody.isEmpty || trimmedBody.length > 5000) {
    return SupportFieldError.message;
  }
  return null;
}

/// A price the administrator has stored. Disabled services stay free.
class ServiceQuote {
  const ServiceQuote({
    required this.enabled,
    required this.price,
    required this.currency,
  });

  const ServiceQuote.free() : enabled = false, price = 0, currency = 'KWD';

  final bool enabled;
  final num price;
  final String currency;

  bool get payable => enabled && price > 0;
}

class CompanyCategoryChoice {
  const CompanyCategoryChoice({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  final String id;
  final String nameEn;
  final String nameAr;

  String label(String languageCode) {
    if (languageCode == 'ar' && nameAr.trim().isNotEmpty) return nameAr;
    if (nameEn.trim().isNotEmpty) return nameEn;
    return nameAr;
  }
}

/// A report filed against an advertisement the signed-in user owns.
class ListingReportAppeal {
  const ListingReportAppeal({
    required this.id,
    required this.reason,
    required this.createdAt,
    this.appealStatus,
  });

  final String id;
  final String reason;
  final DateTime createdAt;
  final String? appealStatus;
}

/// A moderation decision the signed-in user is allowed to appeal.
class AppealTarget {
  const AppealTarget({
    required this.kind,
    required this.id,
    required this.title,
    this.appealStatus,
  });

  /// `sanction`, `listing`, `company`, or `review`.
  final String kind;
  final String id;
  final String title;

  /// Latest appeal status for this decision, when one exists.
  final String? appealStatus;
}
