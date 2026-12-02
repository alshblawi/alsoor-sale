import 'dart:typed_data';

/// A country row the client is allowed to read.
class ListingCountry {
  const ListingCountry({
    required this.id,
    required this.code,
    required this.nameEn,
    required this.nameAr,
  });

  final String id;
  final String code;
  final String nameEn;
  final String nameAr;

  String labelFor(String languageCode) =>
      languageCode == 'ar' ? nameAr : nameEn;
}

/// A city row. Listings store this as the ad's location.
class ListingCity {
  const ListingCity({
    required this.id,
    required this.countryId,
    required this.nameEn,
    required this.nameAr,
  });

  final String id;
  final String countryId;
  final String nameEn;
  final String nameAr;

  String labelFor(String languageCode) =>
      languageCode == 'ar' ? nameAr : nameEn;
}

/// A public category or subcategory. Identifiers are the database ids.
class ListingCategoryChoice {
  const ListingCategoryChoice({
    required this.id,
    required this.slug,
    required this.nameEn,
    required this.nameAr,
    this.parentId,
  });

  final String id;
  final String slug;
  final String nameEn;
  final String nameAr;
  final String? parentId;

  bool get isMain => parentId == null || parentId!.isEmpty;

  String labelFor(String languageCode) =>
      languageCode == 'ar' ? nameAr : nameEn;
}

/// An area inside a city. Shown only when the database has rows for that city.
class ListingDistrict {
  const ListingDistrict({
    required this.id,
    required this.cityId,
    required this.nameEn,
    required this.nameAr,
  });

  final String id;
  final String cityId;
  final String nameEn;
  final String nameAr;

  String labelFor(String languageCode) =>
      languageCode == 'ar' ? nameAr : nameEn;
}

enum ListingAttributeType {
  text,
  integer,
  number,
  boolean,
  select,
  multiSelect,
  date,
}

class ListingAttributeOption {
  const ListingAttributeOption({
    required this.value,
    required this.labelEn,
    required this.labelAr,
  });

  final String value;
  final String labelEn;
  final String labelAr;

  String labelFor(String languageCode) =>
      languageCode == 'ar' ? labelAr : labelEn;
}

/// A category attribute that must be present before [publish_listing] succeeds.
class ListingAttribute {
  const ListingAttribute({
    required this.key,
    required this.labelEn,
    required this.labelAr,
    required this.type,
    this.options = const [],
    this.min,
    this.max,
    this.isRequired = true,
  });

  final String key;
  final String labelEn;
  final String labelAr;
  final ListingAttributeType type;
  final List<ListingAttributeOption> options;
  final num? min;
  final num? max;
  final bool isRequired;

  String labelFor(String languageCode) =>
      languageCode == 'ar' ? labelAr : labelEn;
}

/// One photo destined for the public `listing-images` bucket.
class ListingImage {
  const ListingImage({required this.bytes, required this.mimeType});

  /// Matches the `listing-images` bucket limit of 8 MiB.
  static const int maxBytes = 8388608;

  /// New photos stop at 5. A listing that already has more can keep them.
  static const int maxCount = 5;

  /// Older rows may still occupy positions 0 through 9.
  static const int storedCount = 10;

  static const Set<String> allowedMimeTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
    'image/heic',
  };

  final Uint8List bytes;
  final String mimeType;
}

/// Optional clip for the public `listing-videos` bucket. At most one.
class ListingVideo {
  const ListingVideo({
    required this.bytes,
    required this.mimeType,
    this.durationSeconds,
  });

  /// Matches the `listing-videos` bucket limit of 100 MiB.
  static const int maxBytes = 104857600;

  /// New listing videos cannot exceed 30 seconds. Exactly 30 is allowed.
  static const double maxDurationSeconds = 30;

  static const Set<String> allowedMimeTypes = {'video/mp4', 'video/quicktime'};

  final Uint8List bytes;
  final String mimeType;
  final double? durationSeconds;
}

/// Optional inspection report. It is stored apart from listing photos.
class ListingInspectionUpload {
  const ListingInspectionUpload({
    required this.bytes,
    required this.mimeType,
    required this.fileName,
  });

  final Uint8List bytes;
  final String mimeType;
  final String fileName;
}

/// Approximate map point stored on `listings.latitude` / `longitude`.
class ListingPin {
  const ListingPin({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// Fields the signed-in user is allowed to send when creating a listing.
///
/// `owner_id` and `status` are intentionally absent. The database sets the
/// owner from the session and forces the row to stay a draft until
/// `publish_listing` runs.
class ListingDraft {
  const ListingDraft({
    required this.categorySlug,
    required this.title,
    required this.description,
    required this.priceKwd,
    required this.countryId,
    required this.cityId,
    required this.attributes,
    required this.images,
    this.video,
    this.latitude,
    this.longitude,
    required this.contactPhone,
    this.condition,
    this.inspection,
    this.onBid = false,
    this.offerKwd,
    this.plateOriginals = const [],
    this.districtId,
    this.allowEmptyPhotos = false,
  });

  final String categorySlug;
  final String title;
  final String description;
  final num? priceKwd;
  final String? countryId;
  final String? cityId;
  final Map<String, Object> attributes;
  final List<ListingImage> images;
  final ListingVideo? video;
  final double? latitude;
  final double? longitude;

  /// E.164 GCC number the seller agreed to publish with this listing.
  final String contactPhone;

  /// `new`, `used`, or `scrap` for a vehicle. Null leaves the database default.
  final String? condition;
  final ListingInspectionUpload? inspection;

  /// على السوم. [priceKwd] stays the normal asking price and is unused.
  final bool onBid;

  /// Current highest offer. Stored separately from [priceKwd].
  final num? offerKwd;

  /// Uncovered bytes aligned with [images]. Null when that photo is public
  /// as taken. A covered photo can be shown again only when this copy exists.
  final List<ListingImage?> plateOriginals;

  /// Optional area inside [cityId]. Null leaves the column empty.
  final String? districtId;

  /// A car published by an assigned dealership or agency may omit photos.
  final bool allowEmptyPhotos;
}

/// One photo already stored on a listing the seller owns.
class StoredListingImage {
  const StoredListingImage({
    required this.id,
    required this.url,
    required this.position,
  });

  final String id;
  final String url;
  final int position;
}

/// Optional video already stored on a listing the seller owns.
class StoredListingVideo {
  const StoredListingVideo({required this.id, required this.url});

  final String id;
  final String url;
}

/// The seller's own listing, including drafts and expired ads.
class EditableListing {
  const EditableListing({
    required this.id,
    required this.title,
    required this.description,
    required this.priceKwd,
    required this.status,
    required this.categoryId,
    required this.categorySlug,
    required this.countryId,
    required this.cityId,
    required this.attributes,
    required this.images,
    this.video,
    this.latitude,
    this.longitude,
    this.contactPhone,
    this.condition,
    this.inspectionName,
    this.onBid = false,
    this.offerKwd,
    this.plateOriginalMediaIds = const {},
  });

  final String id;
  final String title;
  final String description;
  final num? priceKwd;
  final String status;
  final String categoryId;
  final String categorySlug;
  final String? countryId;
  final String? cityId;
  final Map<String, Object> attributes;
  final List<StoredListingImage> images;
  final StoredListingVideo? video;
  final double? latitude;
  final double? longitude;
  final String? contactPhone;
  final String? condition;
  final String? inspectionName;
  final bool onBid;
  final num? offerKwd;

  /// Media ids whose private original is still stored. A covered public
  /// photo cannot be restored without one of these.
  final Set<String> plateOriginalMediaIds;

  /// The database rejects category and country changes after the draft is published.
  bool get coreFieldsLocked => status != 'draft';
}

/// An ordered photo in an edit: either an existing row or a new file.
class ListingPhotoChange {
  const ListingPhotoChange.existing(this.existingId) : image = null;

  const ListingPhotoChange.file(this.image) : existingId = null;

  final String? existingId;
  final ListingImage? image;

  bool get isNew => image != null;
}

/// What should happen to the single optional video.
class ListingVideoChange {
  const ListingVideoChange.keep() : action = 'keep', video = null;

  const ListingVideoChange.delete() : action = 'delete', video = null;

  const ListingVideoChange.set(this.video) : action = 'set';

  final String action;
  final ListingVideo? video;
}

/// Fields a seller may change on a listing they already own.
class ListingUpdate {
  const ListingUpdate({
    required this.id,
    required this.title,
    required this.description,
    required this.priceKwd,
    required this.cityId,
    required this.contactPhone,
    required this.photos,
    required this.video,
    this.categorySlug,
    this.countryId,
    this.attributes,
    this.latitude,
    this.longitude,
    this.condition,
    this.inspection,
    this.removeInspection = false,
    this.onBid = false,
    this.offerKwd,
    this.plateOriginals = const [],
  });

  final String id;
  final String title;
  final String description;
  final num? priceKwd;
  final String? cityId;
  final String contactPhone;
  final List<ListingPhotoChange> photos;
  final ListingVideoChange video;

  /// Sent only while the listing is still a draft.
  final String? categorySlug;
  final String? countryId;
  final Map<String, Object>? attributes;
  final double? latitude;
  final double? longitude;
  final String? condition;
  final ListingInspectionUpload? inspection;
  final bool removeInspection;
  final bool onBid;
  final num? offerKwd;

  /// Uncovered bytes aligned with [photos]. Stored privately for a new file
  /// that was published with the plate covered.
  final List<ListingImage?> plateOriginals;
}
