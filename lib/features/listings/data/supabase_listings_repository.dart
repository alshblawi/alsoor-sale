import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/cache/recent_value.dart';

import '../domain/listing_failure.dart';
import '../domain/listing_input.dart';
import '../domain/listing_models.dart';
import '../domain/listing_write.dart';
import '../domain/vehicle_listing.dart';
import 'listings_repository.dart';

/// Writes listings through the existing grants and RLS policies.
///
/// The client never sends `owner_id` or `status`. Media can be attached
/// only after the draft exists, because storage and `listing_media` both
/// require the listing id. `publish_listing` is what makes the ad public.
class SupabaseListingsRepository implements ListingsRepository {
  SupabaseListingsRepository(this._client);

  final SupabaseClient _client;
  final RecentValue<List<ListingCategoryChoice>> _searchCategories =
      RecentValue();
  static const String _imageBucket = 'listing-images';
  static const String _videoBucket = 'listing-videos';
  static const String _originalBucket = 'listing-originals';

  @override
  Future<List<ListingCountry>> fetchCountries() {
    return _guard(() async {
      final rows = await _client
          .from('countries')
          .select('id, code, name_en, name_ar')
          .eq('is_active', true)
          .order('sort_order');
      return [
        for (final row in rows)
          if (row['id'] is String)
            ListingCountry(
              id: row['id'] as String,
              code: _text(row['code']),
              nameEn: _text(row['name_en']),
              nameAr: _text(row['name_ar']),
            ),
      ];
    });
  }

  @override
  Future<List<ListingCity>> fetchCities(String countryId) {
    return _guard(() async {
      final rows = await _client
          .from('cities')
          .select('id, country_id, name_en, name_ar')
          .eq('country_id', countryId)
          .eq('is_active', true)
          .order('sort_order');
      return [
        for (final row in rows)
          if (row['id'] is String && row['country_id'] is String)
            ListingCity(
              id: row['id'] as String,
              countryId: row['country_id'] as String,
              nameEn: _text(row['name_en']),
              nameAr: _text(row['name_ar']),
            ),
      ];
    });
  }

  @override
  Future<List<ListingDistrict>> fetchDistricts(String cityId) {
    return _guard(() async {
      final rows = await _client
          .from('districts')
          .select('id, city_id, name_en, name_ar')
          .eq('city_id', cityId)
          .eq('is_active', true)
          .order('sort_order');
      return [
        for (final row in rows)
          if (row['id'] is String && row['city_id'] is String)
            ListingDistrict(
              id: row['id'] as String,
              cityId: row['city_id'] as String,
              nameEn: _text(row['name_en']),
              nameAr: _text(row['name_ar']),
            ),
      ];
    });
  }

  @override
  Future<List<ListingCategoryChoice>> fetchSearchCategories() {
    return _searchCategories.remember(
      () => _guard(() async {
        final rows = await _client
            .from('categories')
            .select('id, slug, name_en, name_ar, parent_id')
            .eq('is_active', true)
            .order('sort_order');
        return [
          for (final row in rows)
            if (row['id'] is String)
              ListingCategoryChoice(
                id: row['id'] as String,
                slug: _text(row['slug']),
                nameEn: _text(row['name_en']),
                nameAr: _text(row['name_ar']),
                parentId: row['parent_id'] is String
                    ? row['parent_id'] as String
                    : null,
              ),
        ];
      }),
    );
  }

  @override
  Future<List<ListingAttribute>> fetchRequiredAttributes(String categorySlug) {
    return _guard(() async {
      final categoryId = await _categoryId(categorySlug);
      final rows = await _client
          .from('category_attributes')
          .select(
            'key, label_en, label_ar, data_type, options, min_value, max_value, is_required',
          )
          .eq('category_id', categoryId)
          .eq('is_active', true)
          .order('sort_order');
      return [
        for (final row in rows)
          if (row['key'] is String)
            ListingAttribute(
              key: row['key'] as String,
              labelEn: _text(row['label_en']),
              labelAr: _text(row['label_ar']),
              type: _attributeType(row['data_type']),
              options: _options(row['options']),
              min: _number(row['min_value']),
              max: _number(row['max_value']),
              isRequired: row['is_required'] == true,
            ),
      ];
    });
  }

  @override
  Future<void> publish(
    ListingDraft draft, {
    void Function(int completed, int total)? onProgress,
  }) async {
    await _store(draft, publishNow: true, onProgress: onProgress);
  }

  @override
  Future<String> saveDraft(
    ListingDraft draft, {
    void Function(int completed, int total)? onProgress,
  }) {
    return _store(draft, publishNow: false, onProgress: onProgress);
  }

  Future<String> _store(
    ListingDraft draft, {
    required bool publishNow,
    void Function(int completed, int total)? onProgress,
  }) async {
    if (_client.auth.currentUser == null) {
      throw const ListingFailure(ListingFailureKind.notAuthenticated);
    }
    if (!draft.allowEmptyPhotos &&
        ListingInput.photosIssue(draft.images) != null) {
      throw const ListingFailure(ListingFailureKind.imageRejected);
    }
    final video = draft.video;
    if (video != null &&
        ListingInput.videoIssue(
              byteLength: video.bytes.length,
              mimeType: video.mimeType,
              durationSeconds: video.durationSeconds,
            ) !=
            null) {
      throw const ListingFailure(ListingFailureKind.mediaRejected);
    }
    final phone = listingPhoneOrReject(draft.contactPhone) ?? '';
    if (draft.onBid && draft.offerKwd != null && draft.offerKwd! < 0) {
      throw const ListingFailure(ListingFailureKind.missingAttribute);
    }
    final latitude = draft.latitude;
    final longitude = draft.longitude;
    if ((latitude == null) != (longitude == null) ||
        (latitude != null &&
            (latitude < -90 ||
                latitude > 90 ||
                longitude! < -180 ||
                longitude > 180))) {
      throw const ListingFailure(ListingFailureKind.locationMismatch);
    }

    String? listingId;
    final uploaded = <(String, String)>[];
    final total = draft.images.length + (video == null ? 0 : 1);
    var completed = 0;
    onProgress?.call(completed, total);
    try {
      final categoryId = await _categoryId(draft.categorySlug);
      final inserted = await _client
          .from('listings')
          .insert(
            listingInsertRow(
              categoryId: categoryId,
              countryId: draft.countryId,
              cityId: draft.cityId,
              title: draft.title,
              description: draft.description,
              priceKwd: draft.priceKwd,
              attributes: Map<String, dynamic>.from(draft.attributes),
              latitude: latitude,
              longitude: longitude,
              contactPhone: phone,
              condition: draft.condition,
              onBid: draft.onBid,
              offerKwd: draft.offerKwd,
              districtId: draft.districtId,
            ),
          )
          .select('id')
          .single();
      final id = inserted['id'];
      if (id is! String || id.isEmpty) {
        throw const ListingFailure(ListingFailureKind.unknown);
      }
      listingId = id;
      final business = await _ownedCarBusiness(draft.categorySlug);
      if (business != null && !business.ambiguous && business.id != null) {
        await _assignCarBusiness(id, business.id!);
      }
      for (var index = 0; index < draft.images.length; index++) {
        final image = draft.images[index];
        final path = '$id/${_objectName(image.mimeType)}';
        await _upload(
          bucket: _imageBucket,
          path: path,
          bytes: image.bytes,
          mimeType: image.mimeType,
        );
        uploaded.add((_imageBucket, path));
        completed += 1;
        onProgress?.call(completed, total);
        final media = await _client
            .from('listing_media')
            .insert({
              'listing_id': id,
              'media_type': 'image',
              'storage_path': path,
              'position': index,
              'size_bytes': image.bytes.length,
              'mime_type': image.mimeType,
            })
            .select('id')
            .single();
        final mediaId = media['id'];
        final original = index < draft.plateOriginals.length
            ? draft.plateOriginals[index]
            : null;
        if (original != null && mediaId is String) {
          await _storePlateOriginal(
            listingId: id,
            mediaId: mediaId,
            image: original,
            uploaded: uploaded,
          );
        }
      }
      if (video != null) {
        _requireVideoDuration(video);
        final path = '$id/${_objectName(video.mimeType)}';
        await _upload(
          bucket: _videoBucket,
          path: path,
          bytes: video.bytes,
          mimeType: video.mimeType,
        );
        uploaded.add((_videoBucket, path));
        completed += 1;
        onProgress?.call(completed, total);
        await _client.from('listing_media').insert({
          'listing_id': id,
          'media_type': 'video',
          'storage_path': path,
          'size_bytes': video.bytes.length,
          'mime_type': video.mimeType,
          if (video.durationSeconds != null)
            'duration_seconds': _duration(video.durationSeconds!),
        });
      }
      final inspection = draft.inspection;
      if (inspection != null) {
        await _storeInspection(id, inspection, uploaded);
      }
      if (publishNow) {
        await _client.rpc('publish_listing', params: {'p_listing_id': id});
      }
      return id;
    } catch (error) {
      await _discard(listingId, uploaded);
      throw ListingFailure.from(error);
    }
  }

  Future<void> _upload({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String mimeType,
  }) {
    return _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType),
        );
  }

  Future<String> _categoryId(
    String slug, {
    bool includeInactive = false,
  }) async {
    var query = _client.from('categories').select('id').eq('slug', slug);
    if (!includeInactive) query = query.eq('is_active', true);
    final row = await query.maybeSingle();
    final id = row?['id'];
    if (id is! String || id.isEmpty) {
      throw const ListingFailure(ListingFailureKind.categoryUnavailable);
    }
    return id;
  }

  /// Links a car listing only when the owner has exactly one matching
  /// business. Several businesses stay untouched so an ordinary ad is not
  /// attached to the wrong one.
  Future<({String? id, String kind, bool ambiguous})?> _ownedCarBusiness(
    String categorySlug,
  ) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;
    try {
      final rows = await _client
          .from('car_businesses')
          .select('id, kind')
          .eq('owner_id', userId);
      final matches = <({String id, String kind})>[];
      for (final row in rows) {
        final id = row['id'];
        final kind = row['kind'];
        if (id is String &&
            id.isNotEmpty &&
            kind is String &&
            listingMatchesBusiness(categorySlug, kind)) {
          matches.add((id: id, kind: kind));
        }
      }
      if (matches.length == 1) {
        return (
          id: matches.first.id,
          kind: matches.first.kind,
          ambiguous: false,
        );
      }
      if (matches.isEmpty) {
        return (id: null, kind: '', ambiguous: false);
      }
      return (id: null, kind: '', ambiguous: true);
    } on PostgrestException catch (error) {
      if (_carBusinessSchemaMissing(error)) return null;
      rethrow;
    }
  }

  Future<void> _assignCarBusiness(String listingId, String? businessId) async {
    try {
      await _client
          .from('listings')
          .update({'car_business_id': businessId})
          .eq('id', listingId);
    } on PostgrestException catch (error) {
      if (_carBusinessSchemaMissing(error)) return;
      rethrow;
    }
  }

  bool _carBusinessSchemaMissing(PostgrestException error) {
    final blob = '${error.code} ${error.message}'.toLowerCase();
    return error.code == 'PGRST204' ||
        error.code == 'PGRST205' ||
        error.code == '42P01' ||
        error.code == '42703' ||
        blob.contains('car_business');
  }

  Future<void> _discard(
    String? listingId,
    List<(String, String)> uploaded,
  ) async {
    final pathsByBucket = <String, List<String>>{};
    for (final (bucket, path) in uploaded) {
      pathsByBucket.putIfAbsent(bucket, () => []).add(path);
    }
    for (final entry in pathsByBucket.entries) {
      try {
        await _client.storage.from(entry.key).remove(entry.value);
      } catch (_) {}
    }
    if (listingId != null) {
      try {
        await _client.from('listings').delete().eq('id', listingId);
      } catch (_) {}
    }
  }

  static const String _editColumns = '''
id, title, description, price_kwd, pricing_mode, offer_kwd, status, category_id, country_id, city_id, condition,
latitude, longitude, contact_phone, attributes,
categories(slug),
listing_media(id, media_type, storage_path, position)
''';

  @override
  Future<EditableListing> fetchEditable(String id) {
    return _guard(() async {
      if (_client.auth.currentUser == null) {
        throw const ListingFailure(ListingFailureKind.notAuthenticated);
      }
      final row = await _client
          .from('listings')
          .select(_editColumns)
          .eq('id', id)
          .maybeSingle();
      final listing = row == null
          ? null
          : _editable(
              row,
              inspectionName: await _inspectionName(id),
              plateOriginalMediaIds: await _plateOriginalIds(id),
            );
      if (listing == null) {
        throw const ListingFailure(ListingFailureKind.unknown);
      }
      return listing;
    });
  }

  @override
  Future<void> save(ListingUpdate update) async {
    if (_client.auth.currentUser == null) {
      throw const ListingFailure(ListingFailureKind.notAuthenticated);
    }
    final phone = listingPhoneOrReject(update.contactPhone) ?? '';
    if (update.onBid && update.offerKwd != null && update.offerKwd! < 0) {
      throw const ListingFailure(ListingFailureKind.missingAttribute);
    }
    final existingPhotos = update.photos
        .where((photo) => photo.existingId != null)
        .length;
    final freshPhotos = update.photos.length - existingPhotos;
    if (update.photos.isEmpty ||
        update.photos.length > ListingImage.storedCount ||
        ListingInput.addedPhotosIssue(
              existingCount: existingPhotos,
              addedCount: freshPhotos,
            ) !=
            null ||
        (update.video.action == 'set' && update.video.video == null)) {
      throw const ListingFailure(ListingFailureKind.invalidMedia);
    }
    final replacementVideo = update.video.video;
    if (update.video.action == 'set' &&
        replacementVideo != null &&
        ListingInput.videoIssue(
              byteLength: replacementVideo.bytes.length,
              mimeType: replacementVideo.mimeType,
              durationSeconds: replacementVideo.durationSeconds,
            ) !=
            null) {
      throw const ListingFailure(ListingFailureKind.mediaRejected);
    }
    final latitude = update.latitude;
    final longitude = update.longitude;
    if ((latitude == null) != (longitude == null)) {
      throw const ListingFailure(ListingFailureKind.locationMismatch);
    }
    final uploaded = <(String, String)>[];
    try {
      final category = update.categorySlug;
      final ownedBusiness = category == null
          ? null
          : await _ownedCarBusiness(category);
      final attributes = update.attributes;
      final payload = listingUpdateRow(
        title: update.title,
        description: update.description,
        priceKwd: update.priceKwd,
        cityId: update.cityId,
        contactPhone: phone,
        onBid: update.onBid,
        offerKwd: update.offerKwd,
        latitude: latitude,
        longitude: longitude,
        categoryId: category == null
            ? null
            : await _categoryId(category, includeInactive: true),
        countryId: update.countryId,
        attributes: attributes == null
            ? null
            : Map<String, dynamic>.from(attributes),
        condition: update.condition,
      );
      await _client.from('listings').update(payload).eq('id', update.id);
      if (category != null && ownedBusiness?.ambiguous != true) {
        await _assignCarBusiness(
          update.id,
          ownedBusiness != null &&
                  ownedBusiness.id != null &&
                  listingMatchesBusiness(category, ownedBusiness.kind)
              ? ownedBusiness.id
              : null,
        );
      }
      if (update.removeInspection) {
        await _removeInspection(update.id);
      }
      final replacement = update.inspection;
      if (replacement != null) {
        await _storeInspection(update.id, replacement, uploaded);
      }

      final images = <Map<String, dynamic>>[];
      final pendingOriginals = <(String, ListingImage)>[];
      for (var index = 0; index < update.photos.length; index++) {
        final photo = update.photos[index];
        final existingId = photo.existingId;
        if (existingId != null) {
          images.add({'id': existingId});
          continue;
        }
        final file = photo.image;
        if (file == null) {
          throw const ListingFailure(ListingFailureKind.invalidMedia);
        }
        final path = '${update.id}/${_objectName(file.mimeType)}';
        await _upload(
          bucket: _imageBucket,
          path: path,
          bytes: file.bytes,
          mimeType: file.mimeType,
        );
        uploaded.add((_imageBucket, path));
        final original = index < update.plateOriginals.length
            ? update.plateOriginals[index]
            : null;
        if (original != null) pendingOriginals.add((path, original));
        images.add({
          'storage_path': path,
          'mime_type': file.mimeType,
          'size_bytes': file.bytes.length,
        });
      }

      final videoBody = <String, dynamic>{'action': update.video.action};
      final video = update.video.video;
      if (update.video.action == 'set' && video != null) {
        _requireVideoDuration(video);
        final path = '${update.id}/${_objectName(video.mimeType)}';
        await _upload(
          bucket: _videoBucket,
          path: path,
          bytes: video.bytes,
          mimeType: video.mimeType,
        );
        uploaded.add((_videoBucket, path));
        videoBody.addAll({
          'storage_path': path,
          'mime_type': video.mimeType,
          'size_bytes': video.bytes.length,
          if (video.durationSeconds != null)
            'duration_seconds': _duration(video.durationSeconds!),
        });
      }
      await _client.rpc(
        'apply_listing_media',
        params: {
          'p_listing_id': update.id,
          'p_images': images,
          'p_video': videoBody,
        },
      );
      await _attachOriginals(update.id, pendingOriginals, uploaded);
    } catch (error) {
      await _discard(null, uploaded);
      throw ListingFailure.from(error);
    }
  }

  @override
  Future<void> publishExisting(String id) {
    return _guard(() async {
      await _client.rpc('publish_listing', params: {'p_listing_id': id});
    });
  }

  @override
  Future<void> renew(String id) {
    return _guard(() async {
      await _client.rpc('renew_listing', params: {'p_listing_id': id});
    });
  }

  @override
  Future<void> markSold(String id) {
    return _guard(() async {
      await _client.rpc(
        'set_listing_status',
        params: {'p_listing_id': id, 'p_status': 'sold'},
      );
    });
  }

  @override
  Future<void> markAvailable(String id) {
    return _guard(() async {
      await _client.rpc(
        'set_listing_status',
        params: {'p_listing_id': id, 'p_status': 'active'},
      );
    });
  }

  @override
  Future<void> remove(String id) {
    return _guard(() async {
      await _client.rpc('remove_listing', params: {'p_listing_id': id});
    });
  }

  @override
  Future<void> deleteDraft(String id) {
    return _guard(() async {
      await _client
          .from('listings')
          .delete()
          .eq('id', id)
          .eq('status', 'draft');
    });
  }

  EditableListing? _editable(
    Map<String, dynamic> row, {
    String? inspectionName,
    Set<String> plateOriginalMediaIds = const {},
  }) {
    final id = _text(row['id']);
    final title = _text(row['title']);
    final categoryId = _text(row['category_id']);
    final countryId = _text(row['country_id']);
    final cityId = _text(row['city_id']);
    if (id.isEmpty || title.isEmpty || categoryId.isEmpty) return null;
    final category = row['categories'];
    final slug = category is Map ? _text(category['slug']) : '';
    final images = <StoredListingImage>[];
    StoredListingVideo? video;
    final media = row['listing_media'];
    if (media is List) {
      for (final item in media) {
        if (item is! Map) continue;
        final mediaId = _text(item['id']);
        final path = _text(item['storage_path']);
        if (mediaId.isEmpty || path.isEmpty) continue;
        if (item['media_type'] == 'video') {
          video ??= StoredListingVideo(
            id: mediaId,
            url: _client.storage.from(_videoBucket).getPublicUrl(path),
          );
          continue;
        }
        final position = item['position'];
        images.add(
          StoredListingImage(
            id: mediaId,
            url: _client.storage.from(_imageBucket).getPublicUrl(path),
            position: position is num ? position.toInt() : images.length,
          ),
        );
      }
    }
    images.sort((a, b) => a.position.compareTo(b.position));
    final latitude = _number(row['latitude'])?.toDouble();
    final longitude = _number(row['longitude'])?.toDouble();
    final phone = _text(row['contact_phone']);
    return EditableListing(
      id: id,
      title: title,
      description: _text(row['description']),
      priceKwd: _number(row['price_kwd']),
      onBid: row['pricing_mode'] == 'bid',
      offerKwd: row['pricing_mode'] == 'bid' ? _number(row['offer_kwd']) : null,
      status: _text(row['status']),
      categoryId: categoryId,
      categorySlug: slug,
      countryId: countryId.isEmpty ? null : countryId,
      cityId: cityId.isEmpty ? null : cityId,
      attributes: _attributeMap(row['attributes']),
      images: images,
      video: video,
      latitude: latitude != null && longitude != null ? latitude : null,
      longitude: latitude != null && longitude != null ? longitude : null,
      contactPhone: GccPhone.isE164(phone) ? phone : null,
      condition: _text(row['condition']).isEmpty
          ? null
          : _text(row['condition']),
      inspectionName: inspectionName,
      plateOriginalMediaIds: plateOriginalMediaIds,
    );
  }

  Future<Set<String>> _plateOriginalIds(String listingId) async {
    try {
      final rows = await _client
          .from('listing_image_originals')
          .select('listing_media_id')
          .eq('listing_id', listingId);
      return {
        for (final row in rows)
          if (row['listing_media_id'] is String)
            row['listing_media_id'] as String,
      };
    } catch (_) {
      return {};
    }
  }

  @override
  Future<Uint8List?> plateOriginal(String mediaId) async {
    try {
      final row = await _client
          .from('listing_image_originals')
          .select('storage_path')
          .eq('listing_media_id', mediaId)
          .maybeSingle();
      final path = row?['storage_path'];
      if (path is! String || path.isEmpty) return null;
      return await _client.storage.from(_originalBucket).download(path);
    } catch (_) {
      return null;
    }
  }

  Future<void> _storePlateOriginal({
    required String listingId,
    required String mediaId,
    required ListingImage image,
    required List<(String, String)> uploaded,
  }) async {
    final path = '$listingId/${_objectName(image.mimeType)}';
    await _upload(
      bucket: _originalBucket,
      path: path,
      bytes: image.bytes,
      mimeType: image.mimeType,
    );
    uploaded.add((_originalBucket, path));
    await _client.from('listing_image_originals').insert({
      'listing_media_id': mediaId,
      'listing_id': listingId,
      'storage_path': path,
    });
  }

  Future<void> _attachOriginals(
    String listingId,
    List<(String, ListingImage)> pending,
    List<(String, String)> uploaded,
  ) async {
    if (pending.isEmpty) return;
    final rows = await _client
        .from('listing_media')
        .select('id, storage_path')
        .eq('listing_id', listingId);
    final ids = <String, String>{
      for (final row in rows)
        if (row['storage_path'] is String && row['id'] is String)
          row['storage_path'] as String: row['id'] as String,
    };
    for (final (path, image) in pending) {
      final mediaId = ids[path];
      if (mediaId == null) {
        throw const ListingFailure(ListingFailureKind.invalidMedia);
      }
      await _storePlateOriginal(
        listingId: listingId,
        mediaId: mediaId,
        image: image,
        uploaded: uploaded,
      );
    }
  }

  Future<String?> _inspectionName(String listingId) async {
    try {
      final row = await _client
          .from('listing_inspections')
          .select('original_name')
          .eq('listing_id', listingId)
          .maybeSingle();
      final name = row?['original_name'];
      return name is String && name.trim().isNotEmpty ? name.trim() : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _storeInspection(
    String listingId,
    ListingInspectionUpload file,
    List<(String, String)> uploaded,
  ) async {
    final issue = inspectionIssue(
      InspectionFile(
        bytesLength: file.bytes.length,
        mimeType: file.mimeType,
        fileName: file.fileName,
      ),
    );
    final mime = normalizeInspectionMime(file.mimeType, file.fileName);
    if (issue != null || mime == null) {
      throw const ListingFailure(ListingFailureKind.mediaRejected);
    }
    final path = '$listingId/${_objectName(mime)}';
    await _upload(
      bucket: inspectionBucket,
      path: path,
      bytes: file.bytes,
      mimeType: mime,
    );
    uploaded.add((inspectionBucket, path));
    final name = file.fileName.trim();
    await _client.from('listing_inspections').upsert({
      'listing_id': listingId,
      'storage_path': path,
      'mime_type': mime,
      'size_bytes': file.bytes.length,
      'original_name': name.isEmpty
          ? 'inspection'
          : (name.length > 180 ? name.substring(0, 180) : name),
    });
  }

  Future<void> _removeInspection(String listingId) async {
    final row = await _client
        .from('listing_inspections')
        .select('storage_path')
        .eq('listing_id', listingId)
        .maybeSingle();
    await _client
        .from('listing_inspections')
        .delete()
        .eq('listing_id', listingId);
    final path = row?['storage_path'];
    if (path is String && path.isNotEmpty) {
      await _client.storage.from(inspectionBucket).remove([path]);
    }
  }

  @override
  Future<Uri?> inspectionUrl(String path) async {
    final clean = path.trim();
    if (clean.isEmpty || clean.contains('..')) return null;
    final signed = await _client.storage
        .from(inspectionBucket)
        .createSignedUrl(clean, 120);
    return Uri.tryParse(signed);
  }

  static Map<String, Object> _attributeMap(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        if (entry.value != null) entry.key.toString(): entry.value as Object,
    };
  }

  @override
  Future<void> updateContact({
    required String listingId,
    required String contactPhone,
  }) {
    return _guard(() async {
      if (_client.auth.currentUser == null) {
        throw const ListingFailure(ListingFailureKind.notAuthenticated);
      }
      if (!GccPhone.isE164(contactPhone)) {
        throw const ListingFailure(ListingFailureKind.contactRequired);
      }
      await _client
          .from('listings')
          .update({
            'contact_phone': contactPhone,
            'contact_phone_published': true,
          })
          .eq('id', listingId);
    });
  }

  static void _requireVideoDuration(ListingVideo video) {
    final seconds = video.durationSeconds;
    if (seconds == null ||
        seconds <= 0 ||
        seconds > ListingVideo.maxDurationSeconds) {
      throw const ListingFailure(ListingFailureKind.invalidMedia);
    }
  }

  static double _duration(double seconds) {
    final rounded = (seconds * 100).round() / 100;
    if (rounded <= 0 || rounded > ListingVideo.maxDurationSeconds) {
      throw const ListingFailure(ListingFailureKind.invalidMedia);
    }
    return rounded;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw ListingFailure.from(error);
    }
  }

  static String _text(Object? value) => value is String ? value : '';

  static num? _number(Object? value) {
    if (value is num) return value;
    if (value is String) return num.tryParse(value);
    return null;
  }

  static ListingAttributeType _attributeType(Object? value) {
    return switch (value) {
      'integer' => ListingAttributeType.integer,
      'number' => ListingAttributeType.number,
      'boolean' => ListingAttributeType.boolean,
      'select' => ListingAttributeType.select,
      'multi_select' => ListingAttributeType.multiSelect,
      'date' => ListingAttributeType.date,
      _ => ListingAttributeType.text,
    };
  }

  static List<ListingAttributeOption> _options(Object? raw) {
    var decoded = raw;
    if (raw is String && raw.isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } catch (_) {
        return const [];
      }
    }
    if (decoded is! List) return const [];
    return [
      for (final item in decoded)
        if (item is Map && item['value'] is String && item['value'] != '')
          ListingAttributeOption(
            value: item['value'] as String,
            labelEn: _text(item['label_en']).isEmpty
                ? item['value'] as String
                : _text(item['label_en']),
            labelAr: _text(item['label_ar']).isEmpty
                ? _text(item['label_en'])
                : _text(item['label_ar']),
          ),
    ];
  }

  static String _objectName(String mimeType) {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    final id =
        '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
    final extension = switch (mimeType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      'image/heic' => 'heic',
      'video/mp4' => 'mp4',
      'video/quicktime' => 'mov',
      'application/pdf' => 'pdf',
      _ => 'jpg',
    };
    return '$id.$extension';
  }
}
