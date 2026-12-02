import 'store_website.dart';

class DigitalStore {
  const DigitalStore({
    required this.id,
    required this.ownerId,
    required this.slug,
    required this.name,
    required this.description,
    required this.themeColor,
    required this.contactNote,
    required this.status,
    required this.isOpen,
    this.logoPath,
    this.bannerPath,
    this.phone,
    this.email,
    this.storeType = 'internal',
    this.websiteUrl,
    this.displayOrder = 0,
  });

  final String id;
  final String ownerId;
  final String slug;
  final String name;
  final String description;
  final String themeColor;
  final String? logoPath;
  final String? bannerPath;
  final String? phone;
  final String? email;
  final String contactNote;
  final String status;
  final bool isOpen;
  final String storeType;
  final String? websiteUrl;
  final int displayOrder;

  bool get isPublic => status == 'active';

  bool get isExternal => storeType == 'external';

  /// A published external store with a logo and a public HTTPS address.
  bool get isDirectoryEntry {
    final logo = logoPath?.trim() ?? '';
    return status == 'active' &&
        storeType == 'external' &&
        logo.isNotEmpty &&
        publicHttpsUrl(websiteUrl ?? '') != null;
  }

  factory DigitalStore.fromJson(Map<String, dynamic> json) {
    return DigitalStore(
      id: json['id'] as String,
      ownerId: (json['owner_id'] as String?) ?? '',
      slug: json['slug'] as String,
      name: json['name'] as String,
      description: (json['description'] as String?) ?? '',
      themeColor: (json['theme_color'] as String?) ?? '#000000',
      logoPath: json['logo_path'] as String?,
      bannerPath: json['banner_path'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      contactNote: (json['contact_note'] as String?) ?? '',
      status: json['status'] as String,
      isOpen: json['is_open'] == true,
      storeType: (json['store_type'] as String?) ?? 'internal',
      websiteUrl: json['external_website_url'] as String?,
      displayOrder: (json['display_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Lowest [DigitalStore.displayOrder] first. A tie uses the id only.
/// Store names, in Arabic or English, never change the rank.
int compareStoresByDisplayOrder(DigitalStore a, DigitalStore b) {
  final order = a.displayOrder.compareTo(b.displayOrder);
  if (order != 0) return order;
  return a.id.compareTo(b.id);
}

class StoreCollection {
  const StoreCollection({
    required this.id,
    required this.storeId,
    required this.name,
    required this.sortOrder,
  });

  final String id;
  final String storeId;
  final String name;
  final int sortOrder;

  factory StoreCollection.fromJson(Map<String, dynamic> json) {
    return StoreCollection(
      id: json['id'] as String,
      storeId: json['store_id'] as String,
      name: json['name'] as String,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class StoreMedia {
  const StoreMedia({
    required this.id,
    required this.kind,
    required this.path,
    required this.sortOrder,
  });

  final String id;
  final String kind;
  final String path;
  final int sortOrder;

  factory StoreMedia.fromJson(Map<String, dynamic> json) {
    return StoreMedia(
      id: json['id'] as String,
      kind: json['kind'] as String,
      path: json['storage_path'] as String,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class StoreVariant {
  const StoreVariant({
    required this.id,
    required this.name,
    required this.stockQty,
    required this.available,
    this.priceFils,
  });

  final String id;
  final String name;
  final int? priceFils;
  final int stockQty;
  final bool available;

  factory StoreVariant.fromJson(Map<String, dynamic> json) {
    return StoreVariant(
      id: json['id'] as String,
      name: json['name'] as String,
      priceFils: (json['price_fils'] as num?)?.toInt(),
      stockQty: (json['stock_qty'] as num?)?.toInt() ?? 0,
      available: json['available'] != false,
    );
  }
}

class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.storeId,
    required this.title,
    required this.description,
    required this.priceFils,
    required this.stockQty,
    required this.status,
    required this.featured,
    required this.createdAt,
    this.collectionId,
    this.collectionName,
    this.media = const [],
    this.variants = const [],
    this.viewCount = 0,
  });

  final String id;
  final String storeId;
  final String? collectionId;
  final String? collectionName;
  final String title;
  final String description;
  final int priceFils;
  final int stockQty;
  final String status;
  final bool featured;
  final DateTime createdAt;
  final List<StoreMedia> media;
  final List<StoreVariant> variants;
  final int viewCount;

  bool get hasVariants => variants.isNotEmpty;

  int stockFor(String? variantId) {
    if (!hasVariants) return stockQty;
    for (final variant in variants) {
      if (variant.id == variantId) return variant.stockQty;
    }
    return 0;
  }

  factory StoreProduct.fromJson(Map<String, dynamic> json) {
    final collection = json['store_collections'];
    final media = json['store_product_media'];
    final variants = json['store_product_variants'];
    final stats = json['store_product_stats'];
    return StoreProduct(
      id: json['id'] as String,
      storeId: json['store_id'] as String,
      collectionId: json['collection_id'] as String?,
      collectionName: collection is Map ? collection['name'] as String? : null,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      priceFils: (json['price_fils'] as num).toInt(),
      stockQty: (json['stock_qty'] as num?)?.toInt() ?? 0,
      status: json['status'] as String,
      featured: json['featured'] == true,
      createdAt: DateTime.parse(json['created_at'] as String),
      media: media is List
          ? [
              for (final item in media)
                if (item is Map)
                  StoreMedia.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      variants: variants is List
          ? [
              for (final item in variants)
                if (item is Map)
                  StoreVariant.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      viewCount: stats is Map ? (stats['view_count'] as num?)?.toInt() ?? 0 : 0,
    );
  }
}

class StoreOffer {
  const StoreOffer({
    required this.id,
    required this.storeId,
    required this.template,
    required this.title,
    required this.body,
    required this.color,
    required this.startsAt,
    required this.productIds,
    this.percentOff,
    this.amountOffFils,
    this.endsAt,
  });

  final String id;
  final String storeId;
  final String template;
  final String title;
  final String body;
  final String color;
  final int? percentOff;
  final int? amountOffFils;
  final DateTime startsAt;
  final DateTime? endsAt;
  final Set<String> productIds;

  bool get isCurrent {
    final now = DateTime.now();
    if (now.isBefore(startsAt)) return false;
    final end = endsAt;
    return end == null || now.isBefore(end);
  }

  factory StoreOffer.fromJson(Map<String, dynamic> json) {
    final links = json['store_offer_products'];
    return StoreOffer(
      id: json['id'] as String,
      storeId: json['store_id'] as String,
      template: json['template'] as String,
      title: json['title'] as String,
      body: (json['body'] as String?) ?? '',
      color: (json['color'] as String?) ?? '#000000',
      percentOff: (json['percent_off'] as num?)?.toInt(),
      amountOffFils: (json['amount_off_fils'] as num?)?.toInt(),
      startsAt: DateTime.parse(json['starts_at'] as String),
      endsAt: json['ends_at'] == null
          ? null
          : DateTime.parse(json['ends_at'] as String),
      productIds: {
        if (links is List)
          for (final item in links)
            if (item is Map && item['product_id'] is String)
              item['product_id'] as String,
      },
    );
  }
}

class StoreOrder {
  const StoreOrder({
    required this.id,
    required this.storeId,
    required this.buyerId,
    required this.productId,
    required this.quantity,
    required this.unitPriceFils,
    required this.status,
    required this.note,
    required this.createdAt,
    this.variantId,
    this.conversationId,
    this.productTitle,
  });

  final String id;
  final String storeId;
  final String buyerId;
  final String productId;
  final String? variantId;
  final int quantity;
  final int unitPriceFils;
  final String status;
  final String note;
  final String? conversationId;
  final DateTime createdAt;
  final String? productTitle;

  factory StoreOrder.fromJson(Map<String, dynamic> json) {
    final product = json['store_products'];
    return StoreOrder(
      id: json['id'] as String,
      storeId: json['store_id'] as String,
      buyerId: json['buyer_id'] as String,
      productId: json['product_id'] as String,
      variantId: json['variant_id'] as String?,
      quantity: (json['quantity'] as num).toInt(),
      unitPriceFils: (json['unit_price_fils'] as num).toInt(),
      status: json['status'] as String,
      note: (json['note'] as String?) ?? '',
      conversationId: json['conversation_id'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      productTitle: product is Map ? product['title'] as String? : null,
    );
  }
}

class StoreOrderResult {
  const StoreOrderResult({
    required this.id,
    required this.unitPriceFils,
    required this.quantity,
    required this.status,
    required this.created,
    this.conversationId,
  });

  final String id;
  final int unitPriceFils;
  final int quantity;
  final String status;
  final String? conversationId;
  final bool created;
}

class StoreSummary {
  const StoreSummary({
    required this.products,
    required this.views,
    required this.pending,
    required this.confirmed,
    required this.cancelled,
    required this.completed,
    required this.completedRequestFils,
  });

  final int products;
  final int views;
  final int pending;
  final int confirmed;
  final int cancelled;
  final int completed;
  final int completedRequestFils;

  factory StoreSummary.fromJson(Map<String, dynamic> json) {
    int read(String key) => (json[key] as num?)?.toInt() ?? 0;
    return StoreSummary(
      products: read('products'),
      views: read('views'),
      pending: read('pending'),
      confirmed: read('confirmed'),
      cancelled: read('cancelled'),
      completed: read('completed'),
      completedRequestFils: read('completed_request_fils'),
    );
  }
}

class StoreAuditEntry {
  const StoreAuditEntry({
    required this.id,
    required this.action,
    required this.createdAt,
    this.actorId,
  });

  final String id;
  final String? actorId;
  final String action;
  final DateTime createdAt;

  factory StoreAuditEntry.fromJson(Map<String, dynamic> json) {
    return StoreAuditEntry(
      id: json['id'] as String,
      actorId: json['actor_id'] as String?,
      action: json['action'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class StoreReport {
  const StoreReport({
    required this.id,
    required this.storeId,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.productId,
  });

  final String id;
  final String storeId;
  final String? productId;
  final String reason;
  final String status;
  final DateTime createdAt;

  factory StoreReport.fromJson(Map<String, dynamic> json) {
    return StoreReport(
      id: json['id'] as String,
      storeId: json['store_id'] as String,
      productId: json['product_id'] as String?,
      reason: json['reason'] as String,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class StoreFailure implements Exception {
  const StoreFailure(this.code, {this.message});

  final String code;
  final String? message;
}

class StoreProvision {
  const StoreProvision({required this.storeId, required this.created});

  final String storeId;
  final bool created;
}
