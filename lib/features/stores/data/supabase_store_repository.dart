import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/store_models.dart';
import '../domain/store_website.dart';
import 'store_repository.dart';

const storeImageBucket = 'store-images';
const storeVideoBucket = 'store-videos';

const _storeColumns =
    'id, owner_id, slug, name, description, theme_color, logo_path, banner_path, phone, email, contact_note, status, is_open, store_type, external_website_url, display_order';

const _legacyStoreColumns =
    'id, owner_id, slug, name, description, theme_color, logo_path, banner_path, phone, email, contact_note, status, is_open';

const _productSelect =
    'id, store_id, collection_id, title, description, price_fils, stock_qty, status, featured, created_at, '
    'store_collections(name), store_product_media(id, kind, storage_path, sort_order), '
    'store_product_variants(id, name, price_fils, stock_qty, available), '
    'store_product_stats(view_count)';

class SupabaseStoreRepository implements StoreRepository {
  const SupabaseStoreRepository(this._client);

  final SupabaseClient _client;

  bool _missingTypeColumn(PostgrestException error) {
    final message = error.message.toLowerCase();
    return message.contains('store_type') ||
        message.contains('external_website_url') ||
        message.contains('display_order');
  }

  @override
  Future<List<DigitalStore>> listPublic({String query = '', int offset = 0}) {
    return _guard(() async {
      Future<List<DigitalStore>> load(
        String columns, {
        required bool directory,
      }) async {
        var request = _client
            .from('digital_stores')
            .select(columns)
            .eq('status', 'active');
        final text = query.trim();
        if (text.isNotEmpty) request = request.ilike('name', '%$text%');
        // Lowest display_order first, then id. Names do not rank stores.
        final stores = <DigitalStore>[];
        const page = 1000;
        for (var start = offset; ; start += page) {
          final ordered = directory
              ? request
                    .order('display_order', ascending: true)
                    .order('id', ascending: true)
              : request.order('created_at', ascending: false);
          final rows = await ordered.range(start, start + page - 1);
          stores.addAll([for (final row in rows) DigitalStore.fromJson(row)]);
          if (rows.length < page) break;
          request = _client
              .from('digital_stores')
              .select(columns)
              .eq('status', 'active');
          if (text.isNotEmpty) request = request.ilike('name', '%$text%');
        }
        if (directory) stores.sort(compareStoresByDisplayOrder);
        return stores;
      }

      try {
        return await load(_storeColumns, directory: true);
      } on PostgrestException catch (error) {
        if (!_missingTypeColumn(error)) rethrow;
        return load(_legacyStoreColumns, directory: false);
      }
    });
  }

  @override
  Future<DigitalStore?> bySlug(String slug) {
    return _guard(() async {
      Future<DigitalStore?> load(String columns) async {
        final row = await _client
            .from('digital_stores')
            .select(columns)
            .eq('slug', slug)
            .maybeSingle();
        return row == null ? null : DigitalStore.fromJson(row);
      }

      try {
        return await load(_storeColumns);
      } on PostgrestException catch (error) {
        if (!_missingTypeColumn(error)) rethrow;
        return load(_legacyStoreColumns);
      }
    });
  }

  @override
  Future<DigitalStore?> mine() {
    return _guard(() async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return null;
      Future<DigitalStore?> load(String columns) async {
        final row = await _client
            .from('digital_stores')
            .select(columns)
            .eq('owner_id', userId)
            .maybeSingle();
        return row == null ? null : DigitalStore.fromJson(row);
      }

      try {
        return await load(_storeColumns);
      } on PostgrestException catch (error) {
        if (!_missingTypeColumn(error)) rethrow;
        return load(_legacyStoreColumns);
      }
    });
  }

  @override
  Future<List<StoreCollection>> collections(String storeId) {
    return _guard(() async {
      final rows = await _client
          .from('store_collections')
          .select('id, store_id, name, sort_order')
          .eq('store_id', storeId)
          .order('sort_order')
          .limit(100);
      return [for (final row in rows) StoreCollection.fromJson(row)];
    });
  }

  @override
  Future<List<StoreProduct>> products({
    required String storeId,
    String query = '',
    String? collectionId,
    bool featuredOnly = false,
    bool ownerView = false,
    int offset = 0,
  }) {
    return _guard(() async {
      var request = _client
          .from('store_products')
          .select(_productSelect)
          .eq('store_id', storeId);
      if (!ownerView) request = request.neq('status', 'archived');
      if (featuredOnly) request = request.eq('featured', true);
      if (collectionId != null) {
        request = request.eq('collection_id', collectionId);
      }
      final text = query.trim();
      if (text.isNotEmpty) request = request.ilike('title', '%$text%');
      final rows = await request
          .order('created_at', ascending: false)
          .range(offset, offset + storePageSize - 1);
      return [for (final row in rows) _sorted(StoreProduct.fromJson(row))];
    });
  }

  StoreProduct _sorted(StoreProduct product) {
    final media = [...product.media]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final variants = [...product.variants];
    return StoreProduct(
      id: product.id,
      storeId: product.storeId,
      collectionId: product.collectionId,
      collectionName: product.collectionName,
      title: product.title,
      description: product.description,
      priceFils: product.priceFils,
      stockQty: product.stockQty,
      status: product.status,
      featured: product.featured,
      createdAt: product.createdAt,
      media: media,
      variants: variants,
      viewCount: product.viewCount,
    );
  }

  @override
  Future<StoreProduct?> product(String id) {
    return _guard(() async {
      final row = await _client
          .from('store_products')
          .select(_productSelect)
          .eq('id', id)
          .maybeSingle();
      return row == null ? null : _sorted(StoreProduct.fromJson(row));
    });
  }

  @override
  Future<List<StoreOffer>> offers(String storeId) {
    return _guard(() async {
      final rows = await _client
          .from('store_offers')
          .select(
            'id, store_id, template, title, body, color, percent_off, amount_off_fils, starts_at, ends_at, store_offer_products(product_id)',
          )
          .eq('store_id', storeId)
          .order('starts_at', ascending: false)
          .limit(50);
      return [for (final row in rows) StoreOffer.fromJson(row)];
    });
  }

  @override
  Future<void> recordView(String productId) async {
    try {
      await _client.rpc(
        'record_store_product_view',
        params: {'p_product': productId},
      );
    } catch (_) {
      // A missed view must not block the product page.
    }
  }

  @override
  Future<StoreOrderResult> placeOrder({
    required String productId,
    String? variantId,
    required int quantity,
    required String note,
    required String idempotencyKey,
  }) {
    return _guard(() async {
      final raw = await _client.rpc(
        'place_store_order',
        params: {
          'p_product': productId,
          'p_variant': variantId,
          'p_quantity': quantity,
          'p_note': note,
          'p_key': idempotencyKey,
        },
      );
      final json = Map<String, dynamic>.from(raw as Map);
      return StoreOrderResult(
        id: json['id'] as String,
        unitPriceFils: (json['unit_price_fils'] as num).toInt(),
        quantity: (json['quantity'] as num).toInt(),
        status: json['status'] as String,
        conversationId: json['conversation_id'] as String?,
        created: json['created'] == true,
      );
    });
  }

  @override
  Future<StoreSummary> summary(String storeId) {
    return _guard(() async {
      final raw = await _client.rpc(
        'store_dashboard_summary',
        params: {'p_store': storeId},
      );
      return StoreSummary.fromJson(Map<String, dynamic>.from(raw as Map));
    });
  }

  @override
  Future<List<StoreOrder>> orders({
    required String storeId,
    bool asBuyer = false,
    int offset = 0,
  }) {
    return _guard(() async {
      var request = _client
          .from('store_orders')
          .select(
            'id, store_id, buyer_id, product_id, variant_id, quantity, unit_price_fils, status, note, conversation_id, created_at, store_products(title)',
          );
      request = asBuyer
          ? request.eq('buyer_id', _client.auth.currentUser?.id ?? '')
          : request.eq('store_id', storeId);
      final rows = await request
          .order('created_at', ascending: false)
          .range(offset, offset + storePageSize - 1);
      return [for (final row in rows) StoreOrder.fromJson(row)];
    });
  }

  @override
  Future<void> setOrderStatus({
    required String orderId,
    required String status,
  }) {
    return _guard(() async {
      await _client.rpc(
        'set_store_order_status',
        params: {'p_order': orderId, 'p_status': status},
      );
    });
  }

  @override
  Future<void> saveBranding(DigitalStore store) {
    return _guard(() async {
      await _client
          .from('digital_stores')
          .update({
            'slug': store.slug,
            'name': store.name,
            'description': store.description,
            'theme_color': store.themeColor,
            'logo_path': store.logoPath,
            'banner_path': store.bannerPath,
            'phone': store.phone,
            'email': store.email,
            'contact_note': store.contactNote,
            'is_open': store.isOpen,
            'external_website_url': store.websiteUrl,
          })
          .eq('id', store.id);
    });
  }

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
  }) {
    return _guard(() async {
      final payload = {
        'store_id': storeId,
        'title': title,
        'description': description,
        'price_fils': priceFils,
        'stock_qty': stockQty,
        'status': status,
        'featured': featured,
        'collection_id': collectionId,
      };
      final String productId;
      if (id == null) {
        final row = await _client
            .from('store_products')
            .insert(payload)
            .select('id')
            .single();
        productId = row['id'] as String;
      } else {
        await _client.from('store_products').update(payload).eq('id', id);
        productId = id;
        await _client
            .from('store_product_variants')
            .delete()
            .eq('product_id', productId);
      }
      if (variants.isNotEmpty) {
        await _client.from('store_product_variants').insert([
          for (var index = 0; index < variants.length; index++)
            {
              'product_id': productId,
              'store_id': storeId,
              'name': variants[index].name,
              'price_fils': variants[index].priceFils,
              'stock_qty': variants[index].stockQty,
              'sort_order': index,
            },
        ]);
      }
      return productId;
    });
  }

  @override
  Future<void> addMedia({
    required String storeId,
    required String productId,
    required String kind,
    required String path,
    required String mimeType,
    required int sizeBytes,
  }) {
    return _guard(() async {
      await _client.from('store_product_media').insert({
        'store_id': storeId,
        'product_id': productId,
        'kind': kind,
        'storage_path': path,
        'mime_type': mimeType,
        'size_bytes': sizeBytes,
      });
    });
  }

  @override
  Future<String> uploadStoreFile({
    required String storeId,
    required String objectName,
    required List<int> bytes,
    required String mimeType,
    required bool video,
  }) {
    return _guard(() async {
      final bucket = video ? storeVideoBucket : storeImageBucket;
      await _client.storage
          .from(bucket)
          .uploadBinary(
            objectName,
            bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
            fileOptions: FileOptions(contentType: mimeType, upsert: false),
          );
      return objectName;
    });
  }

  @override
  Future<void> saveCollection({
    String? id,
    required String storeId,
    required String name,
  }) {
    return _guard(() async {
      if (id == null) {
        await _client.from('store_collections').insert({
          'store_id': storeId,
          'name': name,
        });
      } else {
        await _client
            .from('store_collections')
            .update({'name': name})
            .eq('id', id);
      }
    });
  }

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
  }) {
    return _guard(() async {
      final payload = {
        'store_id': storeId,
        'template': template,
        'title': title,
        'body': body,
        'color': color,
        'percent_off': percentOff,
        'amount_off_fils': amountOffFils,
        'ends_at': endsAt?.toUtc().toIso8601String(),
      };
      final String offerId;
      if (id == null) {
        final row = await _client
            .from('store_offers')
            .insert(payload)
            .select('id')
            .single();
        offerId = row['id'] as String;
      } else {
        await _client.from('store_offers').update(payload).eq('id', id);
        offerId = id;
        await _client
            .from('store_offer_products')
            .delete()
            .eq('offer_id', offerId);
      }
      if (productIds.isNotEmpty) {
        await _client.from('store_offer_products').insert([
          for (final productId in productIds)
            {'offer_id': offerId, 'product_id': productId},
        ]);
      }
    });
  }

  @override
  Future<int> bulk({required List<String> productIds, required String action}) {
    return _guard(() async {
      final raw = await _client.rpc(
        'owner_bulk_store_products',
        params: {'p_ids': productIds, 'p_action': action},
      );
      return (raw as num).toInt();
    });
  }

  @override
  Future<StoreProvision> provision({
    required String ownerId,
    required String name,
    required String description,
  }) {
    return _guard(() async {
      final raw = await _client.rpc(
        'admin_provision_digital_store',
        params: {
          'p_owner': ownerId,
          'p_name': name,
          'p_description': description,
        },
      );
      final row = raw is List ? raw.first as Map : raw as Map;
      return StoreProvision(
        storeId: row['store_id'] as String,
        created: row['created'] == true,
      );
    });
  }

  @override
  Future<void> assignOwner({required String storeId, required String ownerId}) {
    return _guard(() async {
      await _client.rpc(
        'admin_assign_store_owner',
        params: {'p_store': storeId, 'p_owner': ownerId},
      );
    });
  }

  @override
  Future<void> setStoreStatus({
    required String storeId,
    required String status,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_set_store_status',
        params: {'p_store': storeId, 'p_status': status},
      );
    });
  }

  @override
  Future<void> setStoreType({
    required String storeId,
    required String type,
    String? websiteUrl,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_set_store_type',
        params: {'p_store': storeId, 'p_type': type, 'p_url': websiteUrl},
      );
    });
  }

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
  }) {
    return _guard(() async {
      final url = publicHttpsUrl(websiteUrl);
      final trimmed = name.trim();
      if (trimmed.length < 2 || trimmed.length > 80) {
        throw const StoreFailure('store_name');
      }
      if (url == null) throw const StoreFailure('invalid_store_website');
      if (displayOrder < 0) {
        throw const StoreFailure('store_order');
      }
      final storeId = id ?? _directoryId();
      var path = logoPath?.trim();
      if (logoBytes != null) {
        final type = logoContentType ?? '';
        if (type != 'image/jpeg' &&
            type != 'image/png' &&
            type != 'image/webp') {
          throw const StoreFailure('store_logo');
        }
        if (logoBytes.isEmpty || logoBytes.length > 8 * 1024 * 1024) {
          throw const StoreFailure('store_logo');
        }
        final ext = type == 'image/png'
            ? 'png'
            : type == 'image/webp'
            ? 'webp'
            : 'jpg';
        path = '$storeId/logo-${DateTime.now().microsecondsSinceEpoch}.$ext';
        await _client.storage
            .from(storeImageBucket)
            .uploadBinary(
              path,
              logoBytes is Uint8List
                  ? logoBytes
                  : Uint8List.fromList(logoBytes),
              fileOptions: FileOptions(contentType: type, upsert: false),
            );
      }
      if (path == null || path.isEmpty) {
        throw const StoreFailure('store_logo');
      }
      await _client.rpc(
        'admin_save_external_store',
        params: {
          'p_id': storeId,
          'p_name': trimmed,
          'p_url': url,
          'p_logo': path,
          'p_published': published,
          'p_order': displayOrder,
        },
      );
    });
  }

  @override
  Future<void> setStorePosition({
    required String storeId,
    required int position,
  }) {
    return _guard(() async {
      if (position < 1) throw const StoreFailure('store_order');
      await _client.rpc(
        'admin_set_store_position',
        params: {'p_id': storeId, 'p_position': position},
      );
    });
  }

  @override
  Future<void> retireExternalStore(String id) {
    return _guard(() async {
      await _client.rpc('admin_retire_external_store', params: {'p_id': id});
    });
  }

  @override
  Future<void> deleteStore(String id) {
    return _guard(() async {
      await _client.rpc('admin_delete_store', params: {'p_id': id});
    });
  }

  String _directoryId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  @override
  Future<void> moderateProduct({
    required String productId,
    required String status,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_moderate_store_product',
        params: {'p_product': productId, 'p_status': status},
      );
    });
  }

  @override
  Future<List<DigitalStore>> adminStores() {
    return _guard(() async {
      Future<List<DigitalStore>> load(
        String columns, {
        required bool directory,
      }) async {
        var request = _client.from('digital_stores').select(columns);
        final stores = <DigitalStore>[];
        const page = 1000;
        for (var start = 0; ; start += page) {
          final ordered = directory
              ? request
                    .order('display_order', ascending: true)
                    .order('id', ascending: true)
              : request.order('created_at', ascending: false);
          final rows = await ordered.range(start, start + page - 1);
          stores.addAll([for (final row in rows) DigitalStore.fromJson(row)]);
          if (rows.length < page) break;
          request = _client.from('digital_stores').select(columns);
        }
        if (directory) stores.sort(compareStoresByDisplayOrder);
        return stores;
      }

      try {
        return await load(_storeColumns, directory: true);
      } on PostgrestException catch (error) {
        if (!_missingTypeColumn(error)) rethrow;
        return load(_legacyStoreColumns, directory: false);
      }
    });
  }

  @override
  Future<List<StoreReport>> reports() {
    return _guard(() async {
      final rows = await _client
          .from('store_reports')
          .select('id, store_id, product_id, reason, status, created_at')
          .order('created_at', ascending: false)
          .limit(100);
      return [for (final row in rows) StoreReport.fromJson(row)];
    });
  }

  @override
  Future<void> reviewReport({
    required String reportId,
    required String status,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_review_store_report',
        params: {'p_report': reportId, 'p_status': status},
      );
    });
  }

  @override
  Future<void> reportStore({
    required String storeId,
    String? productId,
    required String reason,
    String details = '',
  }) {
    return _guard(() async {
      await _client.from('store_reports').insert({
        'store_id': storeId,
        'product_id': productId,
        'reason': reason,
        'details': details,
        'reporter_id': _client.auth.currentUser?.id,
      });
    });
  }

  @override
  Future<List<StoreAuditEntry>> audit(String storeId) {
    return _guard(() async {
      final rows = await _client
          .from('store_audit_logs')
          .select('id, actor_id, action, created_at')
          .eq('store_id', storeId)
          .order('created_at', ascending: false)
          .limit(50);
      return [for (final row in rows) StoreAuditEntry.fromJson(row)];
    });
  }

  @override
  String imageUrl(String? path) => _publicUrl(storeImageBucket, path);

  @override
  String videoUrl(String? path) => _publicUrl(storeVideoBucket, path);

  String _publicUrl(String bucket, String? path) {
    final trimmed = path?.trim() ?? '';
    if (trimmed.isEmpty || trimmed.contains('..')) return '';
    return _client.storage.from(bucket).getPublicUrl(trimmed);
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on StoreFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw StoreFailure(_code(error.message), message: error.message);
    } on StorageException catch (error) {
      throw StoreFailure('storage', message: error.message);
    } on AuthException catch (error) {
      throw StoreFailure('not_authenticated', message: error.message);
    }
  }

  String _code(String message) {
    final text = message.toLowerCase();
    const codes = [
      'admin_required',
      'owner_not_available',
      'owner_already_has_store',
      'store_forbidden',
      'store_unavailable',
      'cannot_order_own_store',
      'product_unavailable',
      'variant_required',
      'insufficient_stock',
      'order_transition_invalid',
      'rate_limit_exceeded',
      'product_has_orders',
      'store_name_invalid',
    ];
    for (final code in codes) {
      if (text.contains(code)) return code;
    }
    return 'unknown';
  }
}
