import 'dart:math';
import 'dart:typed_data';

import '../../../core/format/kwd_amount.dart';

/// Open requests can still receive offers. Closed and expired cannot.
enum BuyerRequestStatus {
  open,
  closed,
  expired;

  static BuyerRequestStatus parse(String value) {
    return switch (value) {
      'open' => BuyerRequestStatus.open,
      'closed' => BuyerRequestStatus.closed,
      'expired' => BuyerRequestStatus.expired,
      _ => throw FormatException('buyer_request_status:$value'),
    };
  }

  String get wire => name;
}

enum BuyerRequestOfferStatus {
  pending,
  accepted,
  rejected,
  withdrawn;

  static BuyerRequestOfferStatus parse(String value) {
    return switch (value) {
      'pending' => BuyerRequestOfferStatus.pending,
      'accepted' => BuyerRequestOfferStatus.accepted,
      'rejected' => BuyerRequestOfferStatus.rejected,
      'withdrawn' => BuyerRequestOfferStatus.withdrawn,
      _ => throw FormatException('buyer_request_offer_status:$value'),
    };
  }

  String get wire => name;
}

/// Values stored in `listing_condition`, including `scrap`.
const List<String> findItConditions = [
  'new',
  'like_new',
  'used',
  'refurbished',
  'for_parts',
  'scrap',
];

/// KWD amounts in this feature. Whole dinars drop trailing fils.
String formatFindItKwd(num value) => formatKwdAmount(value);

/// A reference photo already stored for a request or an offer.
class FindItImage {
  const FindItImage({
    required this.id,
    required this.storagePath,
    required this.sortOrder,
    this.requestId,
    this.offerId,
    this.createdAt,
    this.url,
  });

  final String id;
  final String? requestId;
  final String? offerId;
  final String storagePath;
  final int sortOrder;
  final DateTime? createdAt;
  final String? url;

  factory FindItImage.fromMap(Map<String, dynamic> row, {String? url}) {
    final id = _text(row['id']);
    if (id.isEmpty) throw const FormatException('buyer_request_image');
    return FindItImage(
      id: id,
      requestId: _optionalText(row['request_id']),
      offerId: _optionalText(row['offer_id']),
      storagePath: _text(row['storage_path']),
      sortOrder: _int(row['sort_order']),
      createdAt: _optionalTime(row['created_at']),
      url: url,
    );
  }
}

/// Bytes ready for the `buyer-request-images` bucket.
class FindItImageUpload {
  const FindItImageUpload({required this.bytes, required this.mimeType});

  final Uint8List bytes;
  final String mimeType;
}

class BuyerRequest {
  const BuyerRequest({
    required this.id,
    required this.requestNumber,
    required this.buyerId,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.status,
    required this.expiresAt,
    required this.createdAt,
    required this.updatedAt,
    this.subcategoryId,
    this.categorySlug,
    this.subcategorySlug,
    this.categoryNameEn,
    this.categoryNameAr,
    this.subcategoryNameEn,
    this.subcategoryNameAr,
    this.maxBudgetKwd,
    this.condition,
    this.closedAt,
    this.closedBy,
    this.clientRequestId,
    this.images = const [],
  });

  final String id;
  final int requestNumber;
  final String buyerId;
  final String title;
  final String description;
  final String categoryId;
  final String? subcategoryId;
  final String? categorySlug;
  final String? subcategorySlug;
  final String? categoryNameEn;
  final String? categoryNameAr;
  final String? subcategoryNameEn;
  final String? subcategoryNameAr;
  final num? maxBudgetKwd;
  final String? condition;
  final BuyerRequestStatus status;
  final DateTime expiresAt;
  final DateTime? closedAt;
  final String? closedBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? clientRequestId;
  final List<FindItImage> images;

  /// Open on the server and not past [expiresAt].
  bool get isOpen =>
      status == BuyerRequestStatus.open && expiresAt.isAfter(DateTime.now());

  String categoryLabel(String languageCode) {
    final main = languageCode == 'ar'
        ? _prefer(categoryNameAr, categoryNameEn)
        : _prefer(categoryNameEn, categoryNameAr);
    final sub = languageCode == 'ar'
        ? _prefer(subcategoryNameAr, subcategoryNameEn)
        : _prefer(subcategoryNameEn, subcategoryNameAr);
    final mainText = main.isNotEmpty ? main : (categorySlug ?? '');
    final subText = sub.isNotEmpty ? sub : (subcategorySlug ?? '');
    if (mainText.isEmpty) return subText;
    if (subText.isEmpty) return mainText;
    return '$mainText · $subText';
  }

  String? get budgetLabel =>
      maxBudgetKwd == null ? null : formatFindItKwd(maxBudgetKwd!);

  factory BuyerRequest.fromMap(Map<String, dynamic> row) {
    final id = _text(row['id']);
    if (id.isEmpty) throw const FormatException('buyer_request');
    return BuyerRequest(
      id: id,
      requestNumber: _int(row['request_number']),
      buyerId: _text(row['buyer_id']),
      title: _text(row['title']),
      description: _text(row['description']),
      categoryId: _text(row['category_id']),
      subcategoryId: _optionalText(row['subcategory_id']),
      maxBudgetKwd: _num(row['max_budget_kwd']),
      condition: _optionalText(row['condition']),
      status: BuyerRequestStatus.parse(_text(row['status'])),
      expiresAt: _time(row['expires_at']),
      closedAt: _optionalTime(row['closed_at']),
      closedBy: _optionalText(row['closed_by']),
      createdAt: _time(row['created_at']),
      updatedAt: _time(row['updated_at']),
      clientRequestId: _optionalText(row['client_request_id']),
    );
  }

  BuyerRequest copyWith({
    String? categorySlug,
    String? subcategorySlug,
    String? categoryNameEn,
    String? categoryNameAr,
    String? subcategoryNameEn,
    String? subcategoryNameAr,
    List<FindItImage>? images,
  }) {
    return BuyerRequest(
      id: id,
      requestNumber: requestNumber,
      buyerId: buyerId,
      title: title,
      description: description,
      categoryId: categoryId,
      subcategoryId: subcategoryId,
      categorySlug: categorySlug ?? this.categorySlug,
      subcategorySlug: subcategorySlug ?? this.subcategorySlug,
      categoryNameEn: categoryNameEn ?? this.categoryNameEn,
      categoryNameAr: categoryNameAr ?? this.categoryNameAr,
      subcategoryNameEn: subcategoryNameEn ?? this.subcategoryNameEn,
      subcategoryNameAr: subcategoryNameAr ?? this.subcategoryNameAr,
      maxBudgetKwd: maxBudgetKwd,
      condition: condition,
      status: status,
      expiresAt: expiresAt,
      closedAt: closedAt,
      closedBy: closedBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
      clientRequestId: clientRequestId,
      images: images ?? this.images,
    );
  }
}

class BuyerRequestDraft {
  const BuyerRequestDraft({
    required this.title,
    required this.description,
    required this.categorySlug,
    required this.expiresAt,
    this.subcategorySlug,
    this.maxBudgetKwd,
    this.condition,
    this.clientRequestId,
    this.images = const [],
  });

  final String title;
  final String description;
  final String categorySlug;
  final String? subcategorySlug;
  final num? maxBudgetKwd;
  final String? condition;
  final DateTime expiresAt;
  final String? clientRequestId;
  final List<FindItImageUpload> images;
}

class BuyerRequestUpdate {
  const BuyerRequestUpdate({
    required this.requestId,
    required this.title,
    required this.description,
    required this.categorySlug,
    required this.expiresAt,
    this.subcategorySlug,
    this.maxBudgetKwd,
    this.condition,
  });

  final String requestId;
  final String title;
  final String description;
  final String categorySlug;
  final String? subcategorySlug;
  final num? maxBudgetKwd;
  final String? condition;
  final DateTime expiresAt;
}

class BuyerRequestOffer {
  const BuyerRequestOffer({
    required this.id,
    required this.requestId,
    required this.sellerId,
    required this.priceKwd,
    required this.title,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.listingId,
    this.message,
    this.clientOfferId,
    this.sellerName,
    this.images = const [],
  });

  final String id;
  final String requestId;
  final String sellerId;
  final String? listingId;
  final num priceKwd;
  final String title;
  final String description;
  final String? message;
  final BuyerRequestOfferStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? clientOfferId;
  final String? sellerName;
  final List<FindItImage> images;

  bool get isPending => status == BuyerRequestOfferStatus.pending;

  String get priceLabel => formatFindItKwd(priceKwd);

  factory BuyerRequestOffer.fromMap(Map<String, dynamic> row) {
    final id = _text(row['id']);
    if (id.isEmpty) throw const FormatException('buyer_request_offer');
    final price = _num(row['price_kwd']);
    if (price == null) throw const FormatException('buyer_request_offer_price');
    return BuyerRequestOffer(
      id: id,
      requestId: _text(row['request_id']),
      sellerId: _text(row['seller_id']),
      listingId: _optionalText(row['listing_id']),
      priceKwd: price,
      title: _text(row['title']),
      description: _text(row['description']),
      message: _optionalText(row['message']),
      status: BuyerRequestOfferStatus.parse(_text(row['status'])),
      createdAt: _time(row['created_at']),
      updatedAt: _time(row['updated_at']),
      clientOfferId: _optionalText(row['client_offer_id']),
    );
  }

  BuyerRequestOffer copyWith({
    BuyerRequestOfferStatus? status,
    String? sellerName,
    List<FindItImage>? images,
  }) {
    return BuyerRequestOffer(
      id: id,
      requestId: requestId,
      sellerId: sellerId,
      listingId: listingId,
      priceKwd: priceKwd,
      title: title,
      description: description,
      message: message,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
      clientOfferId: clientOfferId,
      sellerName: sellerName ?? this.sellerName,
      images: images ?? this.images,
    );
  }
}

class BuyerOfferDraft {
  const BuyerOfferDraft({
    required this.requestId,
    required this.priceKwd,
    required this.title,
    this.description = '',
    this.message,
    this.listingId,
    this.clientOfferId,
    this.images = const [],
  });

  final String requestId;
  final num priceKwd;
  final String title;
  final String description;
  final String? message;
  final String? listingId;
  final String? clientOfferId;
  final List<FindItImageUpload> images;
}

enum FindItFailureKind {
  notConfigured,
  notAuthenticated,
  invalidRequest,
  invalidBudget,
  invalidPrice,
  invalidExpires,
  invalidCategory,
  invalidListing,
  closed,
  expired,
  notFound,
  notEligible,
  ownRequest,
  offerPending,
  imageLimit,
  imageRejected,
  rateLimited,
  blocked,
  restricted,
  network,
  serverMissing,
  unknown,
}

class FindItFailure implements Exception {
  const FindItFailure(this.kind, {this.code, this.message});

  final FindItFailureKind kind;
  final String? code;
  final String? message;

  @override
  String toString() => 'FindItFailure($kind, code: $code, message: $message)';
}

/// Idempotency key for a create call. A repeat with the same id returns
/// the original row.
String findItNewId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

int compareFindItImages(FindItImage a, FindItImage b) {
  final order = a.sortOrder.compareTo(b.sortOrder);
  if (order != 0) return order;
  final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  return left.compareTo(right);
}

String _text(Object? value) => value == null ? '' : '$value'.trim();

String? _optionalText(Object? value) {
  final text = _text(value);
  return text.isEmpty ? null : text;
}

String _prefer(String? preferred, String? fallback) {
  final first = preferred?.trim() ?? '';
  if (first.isNotEmpty) return first;
  return fallback?.trim() ?? '';
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(_text(value)) ?? 0;
}

num? _num(Object? value) {
  if (value == null) return null;
  if (value is num) return value;
  return num.tryParse(_text(value));
}

DateTime _time(Object? value) {
  if (value is DateTime) return value;
  final parsed = DateTime.tryParse(_text(value));
  if (parsed == null) throw const FormatException('buyer_request_time');
  return parsed;
}

DateTime? _optionalTime(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  final text = _text(value);
  if (text.isEmpty) return null;
  return DateTime.tryParse(text);
}
