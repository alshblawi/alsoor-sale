import '../../categories/domain/ad_category.dart';
import 'listing_specs.dart';

/// A private inspection file the viewer is allowed to open.
class ListingInspectionLink {
  const ListingInspectionLink({required this.path, required this.fileName});

  final String path;
  final String fileName;
}

/// A live listing that guests and signed-in users can read.
class Ad {
  const Ad({
    required this.id,
    required this.title,
    required this.price,
    required this.currency,
    required this.cityEn,
    required this.cityAr,
    required this.category,
    this.subcategorySlug,
    required this.createdAt,
    this.rankedAt,
    this.description = '',
    this.imageUrls = const [],
    this.videoUrl,
    this.latitude,
    this.longitude,
    this.sellerName = '',
    this.sellerBio = '',
    this.sellerAvatarUrl,
    this.companyNameEn = '',
    this.companyNameAr = '',
    this.contactPhone,
    this.ownerId,
    this.companyId,
    this.specs = const [],
    this.condition,
    this.sellerVerified = false,
    this.companyVerified = false,
    this.sold = false,
    this.pinned = false,
    this.viewCount,
    this.listingNumber,
    this.inspection,
    this.applicationsClosed = false,
    this.onBid = false,
    this.currentOffer,
    this.simulated = false,
    this.inAppChat = true,
    this.modelYear,
    this.mileageText,
  });

  final String id;
  final String title;
  final String description;
  final num? price;
  final String currency;
  final String cityEn;
  final String cityAr;
  final AdCategory category;

  /// Stable subcategory slug when the listing is filed under a child category.
  final String? subcategorySlug;
  final DateTime createdAt;

  /// Feed order. Category pages keep using [createdAt].
  final DateTime? rankedAt;
  final List<String> imageUrls;
  final String? videoUrl;
  final double? latitude;
  final double? longitude;
  final String sellerName;
  final String sellerBio;
  final String? sellerAvatarUrl;
  final String companyNameEn;
  final String companyNameAr;
  final List<ListingSpec> specs;

  /// Present only when the seller agreed to publish it.
  final String? contactPhone;
  final String? ownerId;
  final String? companyId;
  final String? condition;

  /// Server-owned flags. The client never writes these.
  final bool sellerVerified;
  final bool companyVerified;

  /// True when the listing status is `sold`. The ribbon uses this flag.
  final bool sold;

  /// True when an administrator has pinned the listing.
  final bool pinned;

  /// Real total from `listing_stats`. Null when this row did not load stats.
  /// Cards leave it null so they never show a view count.
  final int? viewCount;

  /// Permanent public number. Null until the database column is available.
  final int? listingNumber;
  final ListingInspectionLink? inspection;

  /// True when a vacancy deadline date is before today. The listing stays public.
  final bool applicationsClosed;

  /// True when the seller chose على السوم. [price] stays the asking price.
  final bool onBid;

  /// Current highest offer. Null unless [onBid] is true. Never copied into [price].
  final num? currentOffer;

  /// True for an administrator-generated sample, which is not a genuine offer.
  final bool simulated;

  /// False for sample listings. Genuine listings keep in-app chat.
  final bool inAppChat;

  /// Model year for a vehicle card. Hidden when the listing has none.
  final String? modelYear;

  /// Mileage with its unit for a vehicle card. Hidden when the listing has none.
  final String? mileageText;

  Ad withInspection(ListingInspectionLink? inspection) {
    return Ad(
      id: id,
      title: title,
      price: price,
      currency: currency,
      cityEn: cityEn,
      cityAr: cityAr,
      category: category,
      subcategorySlug: subcategorySlug,
      createdAt: createdAt,
      rankedAt: rankedAt,
      description: description,
      imageUrls: imageUrls,
      videoUrl: videoUrl,
      latitude: latitude,
      longitude: longitude,
      sellerName: sellerName,
      sellerBio: sellerBio,
      sellerAvatarUrl: sellerAvatarUrl,
      companyNameEn: companyNameEn,
      companyNameAr: companyNameAr,
      contactPhone: contactPhone,
      ownerId: ownerId,
      companyId: companyId,
      specs: specs,
      condition: condition,
      sellerVerified: sellerVerified,
      companyVerified: companyVerified,
      sold: sold,
      pinned: pinned,
      viewCount: viewCount,
      listingNumber: listingNumber,
      inspection: inspection,
      applicationsClosed: applicationsClosed,
      onBid: onBid,
      currentOffer: currentOffer,
      simulated: simulated,
      inAppChat: inAppChat,
      modelYear: modelYear,
      mileageText: mileageText,
    );
  }

  /// First uploaded photo, in the advertiser's order.
  ///
  /// Blank entries and category-asset paths are skipped. Null means the card
  /// should show the ALSOOR logo because the listing has no photo.
  String? get imageUrl {
    for (final raw in imageUrls) {
      final url = raw.trim();
      if (url.isEmpty) continue;
      final path = (Uri.tryParse(url)?.path ?? url).toLowerCase();
      if (path.contains('assets/categories/')) continue;
      return url;
    }
    return null;
  }

  String cityFor(String languageCode) {
    if (languageCode == 'ar' && cityAr.trim().isNotEmpty) return cityAr;
    if (cityEn.trim().isNotEmpty) return cityEn;
    return cityAr;
  }

  /// Company name when this listing belongs to one, otherwise the seller.
  String sellerLabel(String languageCode) {
    final company = companyNameFor(languageCode).trim();
    if (company.isNotEmpty) return company;
    return sellerName.trim();
  }

  String companyNameFor(String languageCode) {
    if (languageCode == 'ar' && companyNameAr.trim().isNotEmpty) {
      return companyNameAr;
    }
    if (companyNameEn.trim().isNotEmpty) return companyNameEn;
    return companyNameAr;
  }
}
