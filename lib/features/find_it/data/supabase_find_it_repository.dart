import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/find_it_models.dart';
import 'find_it_repository.dart';

const String buyerRequestImageBucket = 'buyer-request-images';

/// Storage path `{userId}/{objectId}.{ext}`. The first segment must be the
/// lowercase user id, matching `assert_buyer_request_image_path`.
String buyerRequestStoragePath({
  required String ownerId,
  required String mimeType,
  String? objectId,
}) {
  final owner = ownerId.trim().toLowerCase();
  final extension = switch (mimeType) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    'image/heic' => 'heic',
    'image/jpeg' => 'jpg',
    _ => throw const FindItFailure(FindItFailureKind.imageRejected),
  };
  final name = objectId ?? findItNewId();
  final path = '$owner/$name.$extension';
  if (!_imagePathOk(owner, path)) {
    throw const FindItFailure(FindItFailureKind.imageRejected);
  }
  return path;
}

/// Normalizes a PostgREST RPC payload into row maps.
///
/// A single composite comes back as a map. `setof` comes back as a list.
List<Map<String, dynamic>> findItRpcRows(Object? raw) {
  if (raw is List) {
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }
  if (raw is Map) return [Map<String, dynamic>.from(raw)];
  return const [];
}

FindItFailure findItFailureFrom(Object error) {
  if (error is FindItFailure) return error;
  if (error is PostgrestException) {
    final blob = '${error.code} ${error.message} ${error.details} ${error.hint}'
        .toLowerCase();
    return FindItFailure(
      _kindFor(blob),
      code: error.code,
      message: error.message,
    );
  }
  if (error is StorageException) {
    final blob = '${error.statusCode} ${error.message} ${error.error}'
        .toLowerCase();
    final rejected =
        blob.contains('413') ||
        blob.contains('payload') ||
        blob.contains('mime') ||
        blob.contains('file size') ||
        blob.contains('invalid');
    return FindItFailure(
      rejected ? FindItFailureKind.imageRejected : FindItFailureKind.unknown,
      code: error.statusCode,
      message: error.message,
    );
  }
  if (error is AuthException) {
    return FindItFailure(
      FindItFailureKind.notAuthenticated,
      code: error.code,
      message: error.message,
    );
  }
  final text = error.toString().toLowerCase();
  if (text.contains('socketexception') ||
      text.contains('clientexception') ||
      text.contains('failed host lookup') ||
      text.contains('networkexception')) {
    return FindItFailure(FindItFailureKind.network, message: error.toString());
  }
  return FindItFailure(FindItFailureKind.unknown, message: error.toString());
}

class SupabaseFindItRepository implements FindItRepository {
  SupabaseFindItRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<BuyerRequest> createRequest(BuyerRequestDraft draft) {
    return _guard(() async {
      _validateRequest(
        title: draft.title,
        description: draft.description,
        expiresAt: draft.expiresAt,
        budget: draft.maxBudgetKwd,
        condition: draft.condition,
        imageCount: draft.images.length,
      );
      final userId = _requireUser();
      final category = await _categoryIds(
        draft.categorySlug,
        draft.subcategorySlug,
      );
      final uploaded = <String>[];
      var committed = false;
      try {
        for (final image in draft.images) {
          final path = buyerRequestStoragePath(
            ownerId: userId,
            mimeType: image.mimeType,
          );
          await _upload(path, image);
          uploaded.add(path);
        }
        final raw = await _client.rpc(
          'create_buyer_request',
          params: {
            'p_title': draft.title.trim(),
            'p_description': draft.description.trim(),
            'p_category_id': category.categoryId,
            'p_expires_at': draft.expiresAt.toUtc().toIso8601String(),
            'p_subcategory_id': category.subcategoryId,
            'p_max_budget_kwd': draft.maxBudgetKwd,
            'p_condition': draft.condition,
            'p_client_request_id': draft.clientRequestId,
            if (uploaded.isNotEmpty) 'p_image_paths': uploaded,
          },
        );
        committed = true;
        final detailed = await _withRequestDetails([_request(raw)]);
        final kept = {
          for (final image in detailed.first.images) image.storagePath,
        };
        await _discard([
          for (final path in uploaded)
            if (!kept.contains(path)) path,
        ]);
        return detailed.first;
      } catch (error) {
        if (!committed) await _discard(uploaded);
        throw findItFailureFrom(error);
      }
    });
  }

  @override
  Future<List<BuyerRequest>> listMyRequests({
    BuyerRequestStatus? status,
    int limit = 20,
    int offset = 0,
  }) {
    return _guard(() async {
      _requireUser();
      final raw = await _client.rpc(
        'list_my_buyer_requests',
        params: {
          'p_limit': limit,
          'p_offset': offset,
          if (status != null) 'p_status': status.wire,
        },
      );
      return _withRequestDetails([
        for (final row in findItRpcRows(raw)) BuyerRequest.fromMap(row),
      ]);
    });
  }

  @override
  Future<BuyerRequest> getRequest(String requestId) {
    return _guard(() async {
      _requireUser();
      final raw = await _client.rpc(
        'get_buyer_request',
        params: {'p_request_id': requestId},
      );
      final detailed = await _withRequestDetails([_request(raw)]);
      return detailed.first;
    });
  }

  @override
  Future<List<BuyerRequest>> listMatchingRequests({
    int limit = 20,
    int offset = 0,
  }) {
    return _guard(() async {
      _requireUser();
      final raw = await _client.rpc(
        'list_matching_buyer_requests',
        params: {'p_limit': limit, 'p_offset': offset},
      );
      return _withRequestDetails([
        for (final row in findItRpcRows(raw)) BuyerRequest.fromMap(row),
      ]);
    });
  }

  @override
  Future<BuyerRequest> updateRequest(BuyerRequestUpdate update) {
    return _guard(() async {
      _validateRequest(
        title: update.title,
        description: update.description,
        expiresAt: update.expiresAt,
        budget: update.maxBudgetKwd,
        condition: update.condition,
        imageCount: 0,
      );
      _requireUser();
      final category = await _categoryIds(
        update.categorySlug,
        update.subcategorySlug,
      );
      final raw = await _client.rpc(
        'update_buyer_request',
        params: {
          'p_request_id': update.requestId,
          'p_title': update.title.trim(),
          'p_description': update.description.trim(),
          'p_category_id': category.categoryId,
          'p_expires_at': update.expiresAt.toUtc().toIso8601String(),
          'p_subcategory_id': category.subcategoryId,
          'p_max_budget_kwd': update.maxBudgetKwd,
          'p_condition': update.condition,
        },
      );
      final detailed = await _withRequestDetails([_request(raw)]);
      return detailed.first;
    });
  }

  @override
  Future<BuyerRequest> closeRequest(String requestId) {
    return _guard(() async {
      _requireUser();
      final raw = await _client.rpc(
        'close_buyer_request',
        params: {'p_request_id': requestId},
      );
      final detailed = await _withRequestDetails([_request(raw)]);
      return detailed.first;
    });
  }

  @override
  Future<BuyerRequestOffer> createOffer(BuyerOfferDraft draft) {
    return _guard(() async {
      _validateOffer(draft);
      final userId = _requireUser();
      final uploaded = <String>[];
      var committed = false;
      try {
        for (final image in draft.images) {
          final path = buyerRequestStoragePath(
            ownerId: userId,
            mimeType: image.mimeType,
          );
          await _upload(path, image);
          uploaded.add(path);
        }
        final raw = await _client.rpc(
          'create_buyer_request_offer',
          params: {
            'p_request_id': draft.requestId,
            'p_price_kwd': draft.priceKwd,
            'p_title': draft.title.trim(),
            'p_description': draft.description.trim(),
            'p_message': _blankToNull(draft.message),
            'p_listing_id': draft.listingId,
            'p_client_offer_id': draft.clientOfferId,
            if (uploaded.isNotEmpty) 'p_image_paths': uploaded,
          },
        );
        committed = true;
        final detailed = await _withOfferDetails([_offer(raw)]);
        final kept = {
          for (final image in detailed.first.images) image.storagePath,
        };
        await _discard([
          for (final path in uploaded)
            if (!kept.contains(path)) path,
        ]);
        return detailed.first;
      } catch (error) {
        if (!committed) await _discard(uploaded);
        throw findItFailureFrom(error);
      }
    });
  }

  @override
  Future<List<BuyerRequestOffer>> listOffers(String requestId) {
    return _guard(() async {
      _requireUser();
      final raw = await _client.rpc(
        'list_buyer_request_offers',
        params: {'p_request_id': requestId},
      );
      return _withOfferDetails([
        for (final row in findItRpcRows(raw)) BuyerRequestOffer.fromMap(row),
      ]);
    });
  }

  @override
  Future<BuyerRequestOffer> acceptOffer(String offerId) {
    return _status('accept_buyer_request_offer', offerId);
  }

  @override
  Future<BuyerRequestOffer> rejectOffer(String offerId) {
    return _status('reject_buyer_request_offer', offerId);
  }

  @override
  Future<BuyerRequestOffer> withdrawOffer(String offerId) {
    return _status('withdraw_buyer_request_offer', offerId);
  }

  @override
  Future<FindItImage> addRequestImage({
    required String requestId,
    required FindItImageUpload image,
    int sortOrder = 0,
  }) {
    return _addImage(
      function: 'add_buyer_request_image',
      parentKey: 'p_request_id',
      parentId: requestId,
      image: image,
      sortOrder: sortOrder,
    );
  }

  @override
  Future<void> removeRequestImage(String imageId) {
    return _removeImage('remove_buyer_request_image', imageId);
  }

  @override
  Future<FindItImage> addOfferImage({
    required String offerId,
    required FindItImageUpload image,
    int sortOrder = 0,
  }) {
    return _addImage(
      function: 'add_buyer_request_offer_image',
      parentKey: 'p_offer_id',
      parentId: offerId,
      image: image,
      sortOrder: sortOrder,
    );
  }

  @override
  Future<void> removeOfferImage(String imageId) {
    return _removeImage('remove_buyer_request_offer_image', imageId);
  }

  @override
  Stream<void> watchChanges() {
    final controller = StreamController<void>.broadcast();
    final channel = _client.channel('find-it-changes');
    for (final table in const ['buyer_requests', 'buyer_request_offers']) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) {
          if (!controller.isClosed) controller.add(null);
        },
      );
    }
    channel.subscribe();
    controller.onCancel = () {
      _client.removeChannel(channel);
    };
    return controller.stream;
  }

  Future<BuyerRequestOffer> _status(String function, String offerId) {
    return _guard(() async {
      _requireUser();
      final raw = await _client.rpc(function, params: {'p_offer_id': offerId});
      final detailed = await _withOfferDetails([_offer(raw)]);
      return detailed.first;
    });
  }

  Future<FindItImage> _addImage({
    required String function,
    required String parentKey,
    required String parentId,
    required FindItImageUpload image,
    required int sortOrder,
  }) {
    return _guard(() async {
      if (sortOrder < 0 || sortOrder > 100) {
        throw const FindItFailure(FindItFailureKind.imageRejected);
      }
      final userId = _requireUser();
      final path = buyerRequestStoragePath(
        ownerId: userId,
        mimeType: image.mimeType,
      );
      await _upload(path, image);
      try {
        final raw = await _client.rpc(
          function,
          params: {
            parentKey: parentId,
            'p_storage_path': path,
            'p_sort_order': sortOrder,
          },
        );
        final rows = findItRpcRows(raw);
        if (rows.isEmpty) {
          throw const FindItFailure(FindItFailureKind.unknown);
        }
        return FindItImage.fromMap(rows.first, url: _publicUrl(path));
      } catch (error) {
        await _discard([path]);
        throw findItFailureFrom(error);
      }
    });
  }

  Future<void> _removeImage(String function, String imageId) {
    return _guard(() async {
      _requireUser();
      await _client.rpc(function, params: {'p_image_id': imageId});
    });
  }

  Future<List<BuyerRequest>> _withRequestDetails(
    List<BuyerRequest> items,
  ) async {
    if (items.isEmpty) return items;
    final images = await _requestImages([for (final item in items) item.id]);
    final labels = await _categoryLabels([
      for (final item in items) ...[
        item.categoryId,
        if (item.subcategoryId != null) item.subcategoryId!,
      ],
    ]);
    return [
      for (final item in items)
        item.copyWith(
          images: images[item.id] ?? const [],
          categorySlug: labels[item.categoryId]?.slug,
          categoryNameEn: labels[item.categoryId]?.nameEn,
          categoryNameAr: labels[item.categoryId]?.nameAr,
          subcategorySlug: item.subcategoryId == null
              ? null
              : labels[item.subcategoryId]?.slug,
          subcategoryNameEn: item.subcategoryId == null
              ? null
              : labels[item.subcategoryId]?.nameEn,
          subcategoryNameAr: item.subcategoryId == null
              ? null
              : labels[item.subcategoryId]?.nameAr,
        ),
    ];
  }

  Future<List<BuyerRequestOffer>> _withOfferDetails(
    List<BuyerRequestOffer> items,
  ) async {
    if (items.isEmpty) return items;
    final images = await _offerImages([for (final item in items) item.id]);
    final names = await _sellerNames([for (final item in items) item.sellerId]);
    return [
      for (final item in items)
        item.copyWith(
          images: images[item.id] ?? const [],
          sellerName: names[item.sellerId],
        ),
    ];
  }

  Future<Map<String, List<FindItImage>>> _requestImages(List<String> ids) {
    return _images(
      table: 'buyer_request_images',
      parentColumn: 'request_id',
      ids: ids,
    );
  }

  Future<Map<String, List<FindItImage>>> _offerImages(List<String> ids) {
    return _images(
      table: 'buyer_request_offer_images',
      parentColumn: 'offer_id',
      ids: ids,
    );
  }

  Future<Map<String, List<FindItImage>>> _images({
    required String table,
    required String parentColumn,
    required List<String> ids,
  }) async {
    final unique = ids.where((id) => id.isNotEmpty).toSet().toList();
    if (unique.isEmpty) return const {};
    final raw = await _client
        .from(table)
        .select('id, $parentColumn, storage_path, sort_order, created_at')
        .inFilter(parentColumn, unique);
    final grouped = <String, List<FindItImage>>{};
    for (final row in findItRpcRows(raw)) {
      final image = FindItImage.fromMap(
        row,
        url: _publicUrl(_text(row['storage_path'])),
      );
      final parent = _text(row[parentColumn]);
      grouped.putIfAbsent(parent, () => []).add(image);
    }
    for (final images in grouped.values) {
      images.sort(compareFindItImages);
    }
    return grouped;
  }

  Future<Map<String, _CategoryLabel>> _categoryLabels(List<String> ids) async {
    final unique = ids.where((id) => id.isNotEmpty).toSet().toList();
    if (unique.isEmpty) return const {};
    final raw = await _client
        .from('categories')
        .select('id, slug, name_en, name_ar')
        .inFilter('id', unique);
    final labels = <String, _CategoryLabel>{};
    for (final row in findItRpcRows(raw)) {
      final id = _text(row['id']);
      if (id.isEmpty) continue;
      labels[id] = _CategoryLabel(
        slug: _text(row['slug']),
        nameEn: _text(row['name_en']),
        nameAr: _text(row['name_ar']),
      );
    }
    return labels;
  }

  Future<Map<String, String>> _sellerNames(List<String> ids) async {
    final unique = ids.where((id) => id.isNotEmpty).toSet().toList();
    if (unique.isEmpty) return const {};
    try {
      final raw = await _client
          .from('profiles')
          .select('id, display_name, username')
          .inFilter('id', unique);
      final names = <String, String>{};
      for (final row in findItRpcRows(raw)) {
        final id = _text(row['id']);
        final display = _text(row['display_name']);
        final username = _text(row['username']);
        final name = display.isNotEmpty ? display : username;
        if (id.isNotEmpty && name.isNotEmpty) names[id] = name;
      }
      return names;
    } catch (_) {
      return const {};
    }
  }

  Future<({String categoryId, String? subcategoryId})> _categoryIds(
    String categorySlug,
    String? subcategorySlug,
  ) async {
    final categoryId = await _idForSlug(categorySlug);
    final child = subcategorySlug?.trim() ?? '';
    if (child.isEmpty) return (categoryId: categoryId, subcategoryId: null);
    return (categoryId: categoryId, subcategoryId: await _idForSlug(child));
  }

  Future<String> _idForSlug(String slug) async {
    final trimmed = slug.trim();
    if (trimmed.isEmpty) {
      throw const FindItFailure(FindItFailureKind.invalidCategory);
    }
    final row = await _client
        .from('categories')
        .select('id')
        .eq('slug', trimmed)
        .eq('is_active', true)
        .maybeSingle();
    final id = row?['id'];
    if (id is! String || id.isEmpty) {
      throw const FindItFailure(FindItFailureKind.invalidCategory);
    }
    return id;
  }

  Future<void> _upload(String path, FindItImageUpload image) {
    return _client.storage
        .from(buyerRequestImageBucket)
        .uploadBinary(
          path,
          image.bytes,
          fileOptions: FileOptions(contentType: image.mimeType),
        );
  }

  Future<void> _discard(List<String> paths) async {
    if (paths.isEmpty) return;
    try {
      await _client.storage.from(buyerRequestImageBucket).remove(paths);
    } catch (_) {}
  }

  String _publicUrl(String path) {
    if (path.isEmpty) return '';
    return _client.storage.from(buyerRequestImageBucket).getPublicUrl(path);
  }

  BuyerRequest _request(Object? raw) {
    final rows = findItRpcRows(raw);
    if (rows.isEmpty) {
      throw const FindItFailure(FindItFailureKind.notFound);
    }
    return BuyerRequest.fromMap(rows.first);
  }

  BuyerRequestOffer _offer(Object? raw) {
    final rows = findItRpcRows(raw);
    if (rows.isEmpty) {
      throw const FindItFailure(FindItFailureKind.notFound);
    }
    return BuyerRequestOffer.fromMap(rows.first);
  }

  void _validateRequest({
    required String title,
    required String description,
    required DateTime expiresAt,
    required num? budget,
    required String? condition,
    required int imageCount,
  }) {
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    if (trimmedTitle.length < 3 ||
        trimmedTitle.length > 120 ||
        trimmedDescription.isEmpty ||
        trimmedDescription.length > 5000) {
      throw const FindItFailure(FindItFailureKind.invalidRequest);
    }
    if (!expiresAt.isAfter(DateTime.now())) {
      throw const FindItFailure(FindItFailureKind.invalidExpires);
    }
    _validateBudget(budget);
    _validateCondition(condition);
    if (imageCount > 10) {
      throw const FindItFailure(FindItFailureKind.imageLimit);
    }
  }

  void _validateOffer(BuyerOfferDraft draft) {
    final title = draft.title.trim();
    final description = draft.description.trim();
    final message = draft.message?.trim() ?? '';
    final listingId = draft.listingId?.trim() ?? '';
    if ((title.length < 3 || title.length > 120) && listingId.isEmpty) {
      throw const FindItFailure(FindItFailureKind.invalidRequest);
    }
    if (title.length > 120 ||
        description.length > 5000 ||
        message.length > 1000) {
      throw const FindItFailure(FindItFailureKind.invalidRequest);
    }
    if (draft.priceKwd < 0 || draft.priceKwd > 999999999.999) {
      throw const FindItFailure(FindItFailureKind.invalidPrice);
    }
    if (draft.images.length > 10) {
      throw const FindItFailure(FindItFailureKind.imageLimit);
    }
  }

  void _validateBudget(num? budget) {
    if (budget == null) return;
    if (budget < 0 || budget > 999999999.999) {
      throw const FindItFailure(FindItFailureKind.invalidBudget);
    }
  }

  void _validateCondition(String? condition) {
    if (condition == null || condition.isEmpty) return;
    if (!findItConditions.contains(condition)) {
      throw const FindItFailure(FindItFailureKind.invalidRequest);
    }
  }

  String _requireUser() {
    final id = _client.auth.currentUser?.id;
    if (id == null || id.isEmpty) {
      throw const FindItFailure(FindItFailureKind.notAuthenticated);
    }
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on FindItFailure {
      rethrow;
    } catch (error) {
      throw findItFailureFrom(error);
    }
  }
}

class _CategoryLabel {
  const _CategoryLabel({
    required this.slug,
    required this.nameEn,
    required this.nameAr,
  });

  final String slug;
  final String nameEn;
  final String nameAr;
}

FindItFailureKind _kindFor(String blob) {
  if (blob.contains('buyer_request_not_found') ||
      blob.contains('offer_not_found') ||
      blob.contains('image_not_found') ||
      blob.contains('pt404') ||
      blob.contains('pgrst116')) {
    return FindItFailureKind.notFound;
  }
  if (blob.contains('invalid_category')) {
    return FindItFailureKind.invalidCategory;
  }
  if (blob.contains('invalid_budget')) return FindItFailureKind.invalidBudget;
  if (blob.contains('invalid_price')) return FindItFailureKind.invalidPrice;
  if (blob.contains('invalid_expires_at')) {
    return FindItFailureKind.invalidExpires;
  }
  if (blob.contains('buyer_request_expired')) return FindItFailureKind.expired;
  if (blob.contains('buyer_request_closed') ||
      blob.contains('offer_not_open')) {
    return FindItFailureKind.closed;
  }
  if (blob.contains('cannot_offer_on_own_request')) {
    return FindItFailureKind.ownRequest;
  }
  if (blob.contains('seller_not_eligible')) {
    return FindItFailureKind.notEligible;
  }
  if (blob.contains('offer_already_pending')) {
    return FindItFailureKind.offerPending;
  }
  if (blob.contains('buyer_request_image_limit')) {
    return FindItFailureKind.imageLimit;
  }
  if (blob.contains('invalid_listing')) return FindItFailureKind.invalidListing;
  if (blob.contains('invalid_image_path') ||
      blob.contains('storage_object_missing')) {
    return FindItFailureKind.imageRejected;
  }
  if (blob.contains('invalid_buyer_request') ||
      blob.contains('invalid_offer') ||
      blob.contains('invalid_status') ||
      blob.contains('invalid_offer_status') ||
      blob.contains('buyer_request_locked') ||
      blob.contains('offer_locked')) {
    return FindItFailureKind.invalidRequest;
  }
  if (blob.contains('user_blocked')) return FindItFailureKind.blocked;
  if (blob.contains('rate_limit_exceeded')) {
    return FindItFailureKind.rateLimited;
  }
  if (blob.contains('account_restricted')) return FindItFailureKind.restricted;
  if (blob.contains('jwt') || blob.contains('not_authenticated')) {
    return FindItFailureKind.notAuthenticated;
  }
  if (blob.contains('socketexception') || blob.contains('failed host')) {
    return FindItFailureKind.network;
  }
  if (blob.contains('pgrst202') ||
      blob.contains('pgrst205') ||
      blob.contains('schema cache') ||
      blob.contains('could not find the function') ||
      blob.contains('could not find the table')) {
    return FindItFailureKind.serverMissing;
  }
  return FindItFailureKind.unknown;
}

String? _blankToNull(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}

String _text(Object? value) => value == null ? '' : '$value'.trim();

bool _imagePathOk(String owner, String path) {
  if (path.length > 300 || path.contains('..') || path.contains(r'\')) {
    return false;
  }
  final pattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
    r'(/[A-Za-z0-9._-]{1,80})+$',
  );
  if (!pattern.hasMatch(path)) return false;
  if (!RegExp(
    r'\.(jpg|jpeg|png|webp|heic)$',
    caseSensitive: false,
  ).hasMatch(path)) {
    return false;
  }
  return path.split('/').first == owner;
}
