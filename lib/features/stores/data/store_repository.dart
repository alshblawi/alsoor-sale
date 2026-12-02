import '../domain/store_models.dart';

const storePageSize = 24;

/// Reads and changes digital stores. Prices and order status are decided
/// by the database, not by the screen that calls these methods.
abstract class StoreRepository {
  const StoreRepository();

  Future<List<DigitalStore>> listPublic({String query = '', int offset = 0});

  Future<DigitalStore?> bySlug(String slug);

  Future<DigitalStore?> mine();

  Future<List<StoreCollection>> collections(String storeId);

  Future<List<StoreProduct>> products({
    required String storeId,
    String query = '',
    String? collectionId,
    bool featuredOnly = false,
    bool ownerView = false,
    int offset = 0,
  });

  Future<StoreProduct?> product(String id);

  Future<List<StoreOffer>> offers(String storeId);

  Future<void> recordView(String productId);

  Future<StoreOrderResult> placeOrder({
    required String productId,
    String? variantId,
    required int quantity,
    required String note,
    required String idempotencyKey,
  });

  Future<StoreSummary> summary(String storeId);

  Future<List<StoreOrder>> orders({
    required String storeId,
    bool asBuyer = false,
    int offset = 0,
  });

  Future<void> setOrderStatus({
    required String orderId,
    required String status,
  });

  Future<void> saveBranding(DigitalStore store);

  Future<String> saveProduct({
    String? id,
    required String storeId,
    required String title,
    required String description,
    required int priceFils,
    required int stockQty,
    required String status,
    required bool featured,
    String? collectionId,
    List<StoreVariantDraft> variants = const [],
  });

  Future<void> addMedia({
    required String storeId,
    required String productId,
    required String kind,
    required String path,
    required String mimeType,
    required int sizeBytes,
  });

  Future<String> uploadStoreFile({
    required String storeId,
    required String objectName,
    required List<int> bytes,
    required String mimeType,
    required bool video,
  });

  Future<void> saveCollection({
    String? id,
    required String storeId,
    required String name,
  });

  Future<void> saveOffer({
    String? id,
    required String storeId,
    required String template,
    required String title,
    required String body,
    required String color,
    int? percentOff,
    int? amountOffFils,
    DateTime? endsAt,
    required List<String> productIds,
  });

  Future<int> bulk({required List<String> productIds, required String action});

  Future<StoreProvision> provision({
    required String ownerId,
    required String name,
    required String description,
  });

  Future<void> assignOwner({required String storeId, required String ownerId});

  Future<void> setStoreStatus({
    required String storeId,
    required String status,
  });

  Future<void> setStoreType({
    required String storeId,
    required String type,
    String? websiteUrl,
  });

  Future<void> saveExternalStore({
    String? id,
    required String name,
    required String websiteUrl,
    required bool published,
    int displayOrder = 0,
    List<int>? logoBytes,
    String? logoContentType,
    String? logoPath,
  });

  Future<void> setStorePosition({
    required String storeId,
    required int position,
  });

  Future<void> retireExternalStore(String id);

  Future<void> deleteStore(String id);

  Future<void> moderateProduct({
    required String productId,
    required String status,
  });

  Future<List<DigitalStore>> adminStores();

  Future<List<StoreReport>> reports();

  Future<void> reviewReport({required String reportId, required String status});

  Future<void> reportStore({
    required String storeId,
    String? productId,
    required String reason,
    String details = '',
  });

  Future<List<StoreAuditEntry>> audit(String storeId);

  String imageUrl(String? path);

  String videoUrl(String? path);
}

class StoreVariantDraft {
  const StoreVariantDraft({
    required this.name,
    required this.stockQty,
    this.priceFils,
  });

  final String name;
  final int? priceFils;
  final int stockQty;
}

class UnavailableStoreRepository implements StoreRepository {
  const UnavailableStoreRepository();

  Future<T> _refuse<T>() {
    return Future<T>.error(const StoreFailure('unavailable'));
  }

  @override
  Future<List<DigitalStore>> listPublic({String query = '', int offset = 0}) =>
      _refuse();

  @override
  Future<DigitalStore?> bySlug(String slug) => _refuse();

  @override
  Future<DigitalStore?> mine() => _refuse();

  @override
  Future<List<StoreCollection>> collections(String storeId) => _refuse();

  @override
  Future<List<StoreProduct>> products({
    required String storeId,
    String query = '',
    String? collectionId,
    bool featuredOnly = false,
    bool ownerView = false,
    int offset = 0,
  }) => _refuse();

  @override
  Future<StoreProduct?> product(String id) => _refuse();

  @override
  Future<List<StoreOffer>> offers(String storeId) => _refuse();

  @override
  Future<void> recordView(String productId) => _refuse();

  @override
  Future<StoreOrderResult> placeOrder({
    required String productId,
    String? variantId,
    required int quantity,
    required String note,
    required String idempotencyKey,
  }) => _refuse();

  @override
  Future<StoreSummary> summary(String storeId) => _refuse();

  @override
  Future<List<StoreOrder>> orders({
    required String storeId,
    bool asBuyer = false,
    int offset = 0,
  }) => _refuse();

  @override
  Future<void> setOrderStatus({
    required String orderId,
    required String status,
  }) => _refuse();

  @override
  Future<void> saveBranding(DigitalStore store) => _refuse();

  @override
  Future<String> saveProduct({
    String? id,
    required String storeId,
    required String title,
    required String description,
    required int priceFils,
    required int stockQty,
    required String status,
    required bool featured,
    String? collectionId,
    List<StoreVariantDraft> variants = const [],
  }) => _refuse();

  @override
  Future<void> addMedia({
    required String storeId,
    required String productId,
    required String kind,
    required String path,
    required String mimeType,
    required int sizeBytes,
  }) => _refuse();

  @override
  Future<String> uploadStoreFile({
    required String storeId,
    required String objectName,
    required List<int> bytes,
    required String mimeType,
    required bool video,
  }) => _refuse();

  @override
  Future<void> saveCollection({
    String? id,
    required String storeId,
    required String name,
  }) => _refuse();

  @override
  Future<void> saveOffer({
    String? id,
    required String storeId,
    required String template,
    required String title,
    required String body,
    required String color,
    int? percentOff,
    int? amountOffFils,
    DateTime? endsAt,
    required List<String> productIds,
  }) => _refuse();

  @override
  Future<int> bulk({
    required List<String> productIds,
    required String action,
  }) => _refuse();

  @override
  Future<StoreProvision> provision({
    required String ownerId,
    required String name,
    required String description,
  }) => _refuse();

  @override
  Future<void> assignOwner({
    required String storeId,
    required String ownerId,
  }) => _refuse();

  @override
  Future<void> setStoreStatus({
    required String storeId,
    required String status,
  }) => _refuse();

  @override
  Future<void> setStoreType({
    required String storeId,
    required String type,
    String? websiteUrl,
  }) => _refuse();

  @override
  Future<void> saveExternalStore({
    String? id,
    required String name,
    required String websiteUrl,
    required bool published,
    int displayOrder = 0,
    List<int>? logoBytes,
    String? logoContentType,
    String? logoPath,
  }) => _refuse();

  @override
  Future<void> setStorePosition({
    required String storeId,
    required int position,
  }) => _refuse();

  @override
  Future<void> retireExternalStore(String id) => _refuse();

  @override
  Future<void> deleteStore(String id) => _refuse();

  @override
  Future<void> moderateProduct({
    required String productId,
    required String status,
  }) => _refuse();

  @override
  Future<List<DigitalStore>> adminStores() => _refuse();

  @override
  Future<List<StoreReport>> reports() => _refuse();

  @override
  Future<void> reviewReport({
    required String reportId,
    required String status,
  }) => _refuse();

  @override
  Future<void> reportStore({
    required String storeId,
    String? productId,
    required String reason,
    String details = '',
  }) => _refuse();

  @override
  Future<List<StoreAuditEntry>> audit(String storeId) => _refuse();

  @override
  String imageUrl(String? path) => '';

  @override
  String videoUrl(String? path) => '';
}
