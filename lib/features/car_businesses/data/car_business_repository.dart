import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/admin/administrator_directory.dart';
import '../../listings/domain/listing_input.dart';
import '../../listings/domain/listing_models.dart';
import '../domain/business_car_listing.dart';
import '../domain/business_car_display.dart';
import '../domain/car_business.dart';

/// Keeps an open account list current. Repositories without a live
/// connection do not emit.
StreamSubscription<void> listenOwnedCarBusinesses(
  CarBusinessRepository repository,
  void Function() onChanged,
) {
  if (repository is! SupabaseCarBusinessRepository) {
    return const Stream<void>.empty().listen((_) {});
  }
  return repository.ownedUpdates().listen((_) => onChanged());
}

typedef CarBusinessOwnerMatch = ({
  String id,
  String name,
  int? number,
  bool ownsBusiness,
});

const _columns =
    'id, owner_id, kind, slug, name, description, logo_path, phone, location, status, approval_status';

abstract class CarBusinessRepository {
  const CarBusinessRepository();

  Future<List<CarBusiness>> list({
    required CarBusinessKind kind,
    String query = '',
  });

  Future<CarBusiness?> bySlug(String slug);

  Future<CarBusiness?> mine();

  Future<List<CarBusiness>> owned();

  Future<CarBusinessOwnerMatch?> lookupOwner(
    String query, {
    String? exceptBusinessId,
  });

  Future<List<CarBusinessListing>> cars(
    String businessId, {
    bool owner = false,
  });

  Future<CarBusiness> save({
    required CarBusinessKind kind,
    required String name,
    required String description,
    String? phone,
    String? ownerQuery,
    String? id,
    bool create = false,
    String? location,
    Uint8List? logoBytes,
    String? logoMimeType,
    CarBusinessEditPatch? patch,
    bool removeLogo = false,
  });

  Future<void> deleteCar(String listingId);

  /// The owner's car, limited to the price, description, and stored photos.
  Future<BusinessCarRecord?> loadCar(String listingId);

  /// Publishes one car for a business the signed-in owner already has.
  ///
  /// Returns the new listing id. A failed publish removes that draft.
  Future<String> publishCar({
    required String businessId,
    required String price,
    required String description,
    required List<ListingImage> photos,
  });

  /// Updates the price, description, and only the photos the owner removed
  /// or added. Other listing columns stay as they are.
  Future<void> saveCar({
    required String listingId,
    required String price,
    required String description,
    required List<ListingImage> addedPhotos,
    required List<String> removedPhotoIds,
  });

  Future<List<CarBusiness>> pendingAgencies();

  Future<List<CarBusiness>> adminDirectory();

  Future<void> review({required String id, required String decision});

  /// Hides a business from directories. Listings, media, and the account stay.
  Future<void> deleteBusiness(String id);

  /// Clears a previous removal on the same row. It does not insert a business.
  Future<void> restoreBusiness(String id);
}

class UnavailableCarBusinessRepository implements CarBusinessRepository {
  const UnavailableCarBusinessRepository();

  @override
  Future<List<CarBusiness>> list({
    required CarBusinessKind kind,
    String query = '',
  }) async => const [];

  @override
  Future<CarBusiness?> bySlug(String slug) async => null;

  @override
  Future<CarBusiness?> mine() async => null;

  @override
  Future<List<CarBusiness>> owned() async => const [];

  @override
  Future<CarBusinessOwnerMatch?> lookupOwner(
    String query, {
    String? exceptBusinessId,
  }) async => null;

  @override
  Future<List<CarBusinessListing>> cars(
    String businessId, {
    bool owner = false,
  }) async => const [];

  @override
  Future<CarBusiness> save({
    required CarBusinessKind kind,
    required String name,
    required String description,
    String? phone,
    String? ownerQuery,
    String? id,
    bool create = false,
    String? location,
    Uint8List? logoBytes,
    String? logoMimeType,
    CarBusinessEditPatch? patch,
    bool removeLogo = false,
  }) {
    throw StateError('car_business_unavailable');
  }

  @override
  Future<void> deleteCar(String listingId) {
    throw StateError('car_business_unavailable');
  }

  @override
  Future<BusinessCarRecord?> loadCar(String listingId) {
    throw StateError('car_business_unavailable');
  }

  @override
  Future<String> publishCar({
    required String businessId,
    required String price,
    required String description,
    required List<ListingImage> photos,
  }) {
    throw StateError('car_business_unavailable');
  }

  @override
  Future<void> saveCar({
    required String listingId,
    required String price,
    required String description,
    required List<ListingImage> addedPhotos,
    required List<String> removedPhotoIds,
  }) {
    throw StateError('car_business_unavailable');
  }

  @override
  Future<List<CarBusiness>> pendingAgencies() async => const [];

  @override
  Future<List<CarBusiness>> adminDirectory() async => const [];

  @override
  Future<void> review({required String id, required String decision}) {
    throw StateError('car_business_unavailable');
  }

  @override
  Future<void> deleteBusiness(String id) {
    throw StateError('car_business_unavailable');
  }

  @override
  Future<void> restoreBusiness(String id) {
    throw StateError('car_business_unavailable');
  }
}

class SupabaseCarBusinessRepository implements CarBusinessRepository {
  SupabaseCarBusinessRepository(this._client);

  final SupabaseClient _client;

  /// Reloads the owner's list when one of that person's businesses changes.
  Stream<void> ownedUpdates() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) return const Stream.empty();
    final controller = StreamController<void>();
    final channel = _client.channel('owned-car-businesses:$userId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'car_businesses',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'owner_id',
            value: userId,
          ),
          callback: (_) {
            if (!controller.isClosed) controller.add(null);
          },
        )
        .subscribe();
    controller.onCancel = () {
      _client.removeChannel(channel);
    };
    return controller.stream;
  }

  @override
  Future<List<CarBusiness>> list({
    required CarBusinessKind kind,
    String query = '',
  }) async {
    var request = _client
        .from('car_businesses')
        .select(_columns)
        .eq('kind', CarBusiness.kindValue(kind))
        .eq('status', 'active');
    if (kind == CarBusinessKind.agency) {
      request = request.eq('approval_status', 'approved');
    }
    final rows = await request.order('name');
    return [
          for (final row in rows)
            if (row is Map<String, dynamic> || row is Map)
              _business(Map<String, dynamic>.from(row)),
        ]
        .where((business) => business.isPublic && business.matchesQuery(query))
        .toList();
  }

  @override
  Future<CarBusiness?> bySlug(String slug) async {
    final row = await _client
        .from('car_businesses')
        .select(_columns)
        .eq('slug', slug.trim())
        .maybeSingle();
    if (row == null) return null;
    return _business(Map<String, dynamic>.from(row));
  }

  @override
  Future<CarBusiness?> mine() async {
    final rows = await owned();
    return rows.length == 1 ? rows.first : null;
  }

  @override
  Future<List<CarBusiness>> owned() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const [];
    try {
      return await _ownedRows(userId, '$_columns, deleted_at');
    } catch (error) {
      if ('$error'.contains('deleted_at')) return _ownedRows(userId, _columns);
      rethrow;
    }
  }

  Future<List<CarBusiness>> _ownedRows(String userId, String columns) async {
    final rows = await _client
        .from('car_businesses')
        .select(columns)
        .eq('owner_id', userId)
        .order('name');
    return [
      for (final row in rows)
        _business(Map<String, dynamic>.from(row)),
    ].where((business) => business.deletedAt == null).toList();
  }

  @override
  Future<CarBusinessOwnerMatch?> lookupOwner(
    String query, {
    String? exceptBusinessId,
  }) async {
    final trimmed = query.trim();
    if (!RegExp(r'^\d+$').hasMatch(trimmed)) return null;
    final remote = await _client.rpc(
      'admin_lookup_user_by_number',
      params: {'p_query': trimmed},
    );
    if (remote is! Map) return null;
    final id = remote['id'];
    final status = remote['status'];
    if (id is! String || id.isEmpty || status != 'active') return null;
    final name = remote['display_name'];
    return (
      id: id,
      name: name is String && name.isNotEmpty ? name : trimmed,
      number: remote['user_number'] is num
          ? (remote['user_number'] as num).toInt()
          : int.tryParse(trimmed),
      ownsBusiness: false,
    );
  }

  @override
  Future<List<CarBusinessListing>> cars(
    String businessId, {
    bool owner = false,
  }) async {
    final business = await _client
        .from('car_businesses')
        .select('kind')
        .eq('id', businessId)
        .maybeSingle();
    final kind = business?['kind'];
    var request = _client
        .from('listings')
        .select(
          kind == 'rental'
              ? 'id, title, description, price_kwd, status, categories!inner(slug), listing_media(storage_path, media_type, position, mime_type)'
              : 'id, title, description, price_kwd, status, listing_media(storage_path, media_type, position, mime_type)',
        )
        .eq('car_business_id', businessId);
    if (kind == 'rental') {
      request = request.eq('categories.slug', 'vehicles-rentals');
    }
    if (!owner) {
      final soldAfter = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 30))
          .toIso8601String();
      request = request.or(
        'status.eq.active,status.eq.reserved,and(status.eq.sold,sold_at.gt."$soldAfter")',
      );
    }
    final rows = await request.order('created_at', ascending: false);
    return [
      for (final row in rows)
        if (row is Map) _listing(Map<String, dynamic>.from(row)),
    ];
  }

  @override
  Future<CarBusiness> save({
    required CarBusinessKind kind,
    required String name,
    required String description,
    String? phone,
    String? ownerQuery,
    String? id,
    bool create = false,
    String? location,
    Uint8List? logoBytes,
    String? logoMimeType,
    CarBusinessEditPatch? patch,
    bool removeLogo = false,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('sign_in_required');
    final admin = AdministratorDirectory.isAdministrator(userId);
    final trimmed = name.trim();
    if (trimmed.length < 2 || trimmed.length > 80) {
      throw StateError('name_invalid');
    }
    if (trimmed == CarBusiness.unfinishedName && id != null) {
      throw StateError('name_invalid');
    }
    final about = description.trim();
    if (about.length > 2000) throw StateError('description_invalid');
    final place = location?.trim();
    final existing = id == null && !create ? await mine() : null;
    final priorPhone = id != null ? await _storedPhone(id) : existing?.phone;
    String? storedPhone() =>
        normalizeCarBusinessPhone(phone, existing: priorPhone);
    String savedId;
    if (id != null) {
      savedId = id;
      final changes = <String, Object?>{};
      if (patch != null) {
        if (patch.name != null) changes['name'] = patch.name;
        if (patch.description != null) {
          changes['description'] = patch.description;
        }
        if (patch.clearDescription) changes['description'] = '';
        if (patch.phone != null) {
          changes['phone'] = normalizeCarBusinessPhone(
            patch.phone,
            existing: priorPhone,
          );
        }
        if (patch.clearPhone) changes['phone'] = null;
        if (patch.location != null) changes['location'] = patch.location;
        if (patch.clearLocation) changes['location'] = null;
      } else {
        changes.addAll({
          'name': trimmed,
          'description': about,
          'phone': storedPhone(),
          'location': place == null || place.isEmpty ? null : place,
        });
      }
      final requestedOwner = ownerQuery?.trim() ?? '';
      if (admin && requestedOwner.isNotEmpty) {
        final nextOwner = await _profileId(requestedOwner);
        changes['owner_id'] = nextOwner;
        if (admin) changes['kind'] = CarBusiness.kindValue(kind);
      }
      if (changes.isNotEmpty) {
        await _writeBusiness(
          id: savedId,
          userId: userId,
          admin: admin,
          changes: changes,
        );
      }
    } else if (existing == null || create) {
      if (!admin) throw StateError('admin_required');
      final ownerId = await _profileId(ownerQuery);
      try {
        final inserted = await _client
            .from('car_businesses')
            .insert({
              'owner_id': ownerId,
              'kind': CarBusiness.kindValue(kind),
              'slug': 'cb-pending-slug',
              'name': trimmed,
              'description': about,
              'phone': storedPhone(),
              if (place != null && place.isNotEmpty) 'location': place,
            })
            .select(_columns)
            .single();
        final insertedId = inserted['id'];
        if (insertedId is! String || insertedId.isEmpty) {
          throw StateError('save_failed');
        }
        savedId = insertedId;
        if (kind == CarBusinessKind.agency) {
          try {
            await _client.rpc(
              'admin_review_car_business',
              params: {'p_id': savedId, 'p_decision': 'approved'},
            );
          } catch (_) {
            throw StateError('agency_pending');
          }
        }
      } catch (error) {
        if (error is StateError && '$error'.contains('agency_pending')) {
          rethrow;
        }
        rethrow;
      }
    } else {
      savedId = existing.id;
      final changes = <String, Object?>{};
      if (patch != null) {
        if (patch.name != null) changes['name'] = patch.name;
        if (patch.description != null) {
          changes['description'] = patch.description;
        }
        if (patch.clearDescription) changes['description'] = '';
        if (patch.phone != null) {
          changes['phone'] = normalizeCarBusinessPhone(
            patch.phone,
            existing: priorPhone,
          );
        }
        if (patch.clearPhone) changes['phone'] = null;
        if (patch.location != null) changes['location'] = patch.location;
        if (patch.clearLocation) changes['location'] = null;
      } else {
        changes.addAll({
          'name': trimmed,
          'description': about,
          'phone': storedPhone(),
          'location': place == null || place.isEmpty ? null : place,
        });
      }
      final requestedOwner = ownerQuery?.trim() ?? '';
      if (admin && requestedOwner.isNotEmpty) {
        final nextOwner = await _profileId(requestedOwner);
        changes['owner_id'] = nextOwner;
      }
      if (changes.isNotEmpty) {
        await _writeBusiness(
          id: savedId,
          userId: userId,
          admin: admin,
          changes: changes,
        );
      }
    }
    final uploadedLogo = logoBytes;
    final replacingLogo = uploadedLogo != null && uploadedLogo.isNotEmpty;
    final droppingLogo = removeLogo && !replacingLogo;
    final previousLogo = replacingLogo || droppingLogo
        ? await _storedLogo(savedId)
        : null;
    if (uploadedLogo != null && uploadedLogo.isNotEmpty) {
      try {
        final detected = imageMime(
          uploadedLogo,
          name: 'logo',
          reported: logoMimeType,
        );
        if (detected != 'image/jpeg' &&
            detected != 'image/png' &&
            detected != 'image/webp') {
          throw StateError('logo_type');
        }
        if (uploadedLogo.length > 8388608) throw StateError('logo_too_large');
        final mime = detected;
        final extension = mime == 'image/png'
            ? 'png'
            : mime == 'image/webp'
            ? 'webp'
            : 'jpg';
        final path =
            'car-businesses/$savedId/logo-${DateTime.now().microsecondsSinceEpoch}.$extension';
        await _client.storage
            .from('store-images')
            .uploadBinary(
              path,
              uploadedLogo,
              fileOptions: FileOptions(contentType: mime, upsert: false),
            );
        await _client
            .from('car_businesses')
            .update({'logo_path': path})
            .eq('id', savedId);
        if (previousLogo != null && previousLogo != path) {
          await _deleteLogoIfUnused(previousLogo);
        }
      } catch (error) {
        final saved = await _client
            .from('car_businesses')
            .select(_columns)
            .eq('id', savedId)
            .maybeSingle();
        if (saved != null) {
          throw CarBusinessLogoException(
            _business(Map<String, dynamic>.from(saved)),
            error,
          );
        }
        rethrow;
      }
    } else if (droppingLogo) {
      await _client
          .from('car_businesses')
          .update({'logo_path': null})
          .eq('id', savedId);
      if (previousLogo != null) await _deleteLogoIfUnused(previousLogo);
    }
    final saved = await _client
        .from('car_businesses')
        .select(_columns)
        .eq('id', savedId)
        .maybeSingle();
    if (saved == null) throw StateError('save_rejected');
    final business = _business(Map<String, dynamic>.from(saved));
    if (business.id.isEmpty) throw StateError('save_failed');
    return business;
  }

  @override
  Future<void> deleteCar(String listingId) async {
    await _client.rpc(
      'delete_advertisement',
      params: {'p_listing_id': listingId},
    );
  }

  @override
  Future<BusinessCarRecord?> loadCar(String listingId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('sign_in_required');
    final row = await _client
        .from('listings')
        .select('id, description, price_kwd, owner_id, car_business_id')
        .eq('id', listingId)
        .eq('owner_id', userId)
        .maybeSingle();
    final businessId = row?['car_business_id'];
    if (row == null || businessId is! String || businessId.isEmpty) {
      return null;
    }
    final media = await _client
        .from('listing_media')
        .select('id, storage_path, position')
        .eq('listing_id', listingId)
        .eq('media_type', 'image')
        .order('position');
    return BusinessCarRecord(
      id: listingId,
      description: row['description'] is String ? row['description'] as String : '',
      priceText: _priceText(row['price_kwd']),
      photos: [
        for (final item in media)
          if (item['id'] is String && item['storage_path'] is String)
            BusinessCarPhoto(
              id: item['id'] as String,
              url: _client.storage
                  .from('listing-images')
                  .getPublicUrl(item['storage_path'] as String),
            ),
      ],
    );
  }

  @override
  Future<String> publishCar({
    required String businessId,
    required String price,
    required String description,
    required List<ListingImage> photos,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('sign_in_required');
    final issue = businessCarDraftIssue(
      price: price,
      description: description,
      existingPhotoCount: 0,
      addedPhotoCount: photos.length,
      addedPhotos: photos,
    );
    if (issue != null) throw StateError(issue);
    final business = await _ownedBusiness(businessId, userId);
    final slug = businessCarCategorySlug(business.kind);
    final category = await _client
        .from('categories')
        .select('id')
        .eq('slug', slug)
        .eq('is_active', true)
        .maybeSingle();
    final categoryId = category?['id'];
    if (categoryId is! String || categoryId.isEmpty) {
      throw StateError('save_failed');
    }
    final inserted = await _client
        .from('listings')
        .insert(
          businessCarInsert(
            ownerId: userId,
            businessId: business.id,
            kind: business.kind,
            categoryId: categoryId,
            description: description,
            price: price,
            contactPhone: business.phone,
          ),
        )
        .select('id')
        .single();
    final id = inserted['id'];
    if (id is! String || id.isEmpty) throw StateError('save_failed');
    final uploaded = <String>[];
    var published = false;
    try {
      await _addCarPhotos(id, photos, uploaded, 0);
      await _client.rpc('publish_listing', params: {'p_listing_id': id});
      published = true;
    } catch (error) {
      if (!published) {
        try {
          await _client.from('listings').delete().eq('id', id);
        } catch (_) {}
        if (uploaded.isNotEmpty) {
          try {
            await _client.storage.from('listing-images').remove(uploaded);
          } catch (_) {}
        }
      }
      throw StateError(businessCarFailureCode(error));
    }
    return id;
  }

  @override
  Future<void> saveCar({
    required String listingId,
    required String price,
    required String description,
    required List<ListingImage> addedPhotos,
    required List<String> removedPhotoIds,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('sign_in_required');
    final row = await _client
        .from('listings')
        .select('id, owner_id, car_business_id')
        .eq('id', listingId)
        .maybeSingle();
    final businessId = row?['car_business_id'];
    if (row == null ||
        row['owner_id'] != userId ||
        businessId is! String ||
        businessId.isEmpty) {
      throw StateError('forbidden');
    }
    final media = await _client
        .from('listing_media')
        .select('id, storage_path, position, media_type')
        .eq('listing_id', listingId);
    final images = [
      for (final item in media)
        if (item['media_type'] == 'image' && item['id'] is String) item,
    ];
    final removed = removedPhotoIds.toSet();
    final removing = [
      for (final item in images)
        if (removed.contains(item['id'])) item,
    ];
    final issue = businessCarDraftIssue(
      price: price,
      description: description,
      existingPhotoCount: images.length - removing.length,
      addedPhotoCount: addedPhotos.length,
      addedPhotos: addedPhotos,
    );
    if (issue != null) throw StateError(issue);
    await _client
        .from('listings')
        .update(businessCarUpdate(description: description, price: price))
        .eq('id', listingId)
        .eq('owner_id', userId)
        .eq('car_business_id', businessId);
    if (removing.isNotEmpty) {
      final ids = [for (final item in removing) item['id'] as String];
      await _client
          .from('listing_media')
          .delete()
          .eq('listing_id', listingId)
          .inFilter('id', ids);
      final paths = [
        for (final item in removing)
          if (item['storage_path'] is String) item['storage_path'] as String,
      ];
      if (paths.isNotEmpty) {
        try {
          await _client.storage.from('listing-images').remove(paths);
        } catch (_) {}
      }
    }
    var nextPosition = 0;
    for (final item in images) {
      if (removed.contains(item['id'])) continue;
      final position = item['position'];
      if (position is num && position >= nextPosition) {
        nextPosition = position.toInt() + 1;
      }
    }
    final uploaded = <String>[];
    try {
      await _addCarPhotos(listingId, addedPhotos, uploaded, nextPosition);
    } catch (error) {
      if (uploaded.isNotEmpty) {
        try {
          await _client
              .from('listing_media')
              .delete()
              .eq('listing_id', listingId)
              .inFilter('storage_path', uploaded);
          await _client.storage.from('listing-images').remove(uploaded);
        } catch (_) {}
      }
      throw StateError(businessCarFailureCode(error));
    }
  }

  Future<CarBusiness> _ownedBusiness(String businessId, String userId) async {
    final row = await _client
        .from('car_businesses')
        .select(_columns)
        .eq('id', businessId)
        .eq('owner_id', userId)
        .maybeSingle();
    if (row == null) throw StateError('forbidden');
    return _business(Map<String, dynamic>.from(row));
  }

  Future<void> _addCarPhotos(
    String listingId,
    List<ListingImage> photos,
    List<String> uploaded,
    int firstPosition,
  ) async {
    for (var index = 0; index < photos.length; index += 1) {
      final photo = photos[index];
      final path = '$listingId/${_carPhotoName(photo.mimeType)}';
      await _client.storage.from('listing-images').uploadBinary(
            path,
            photo.bytes,
            fileOptions: FileOptions(contentType: photo.mimeType),
          );
      uploaded.add(path);
      await _client.from('listing_media').insert({
        'listing_id': listingId,
        'media_type': 'image',
        'storage_path': path,
        'position': firstPosition + index,
        'size_bytes': photo.bytes.length,
        'mime_type': photo.mimeType,
      });
    }
  }

  String _priceText(Object? value) {
    if (value is! num) return '';
    final text = value.toString();
    if (text.endsWith('.0')) return text.substring(0, text.length - 2);
    return text;
  }

  String _carPhotoName(String mimeType) {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    final extension = switch (mimeType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      'image/heic' => 'heic',
      _ => 'jpg',
    };
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}.$extension';
  }

  @override
  Future<List<CarBusiness>> adminDirectory() async {
    const owner = ', profiles!car_businesses_owner_id_fkey(user_number)';
    try {
      return await _adminRows('$_columns$owner, deleted_at');
    } catch (error) {
      final text = '$error';
      if (text.contains('deleted_at') || text.contains('profiles')) {
        try {
          return await _adminRows('$_columns, deleted_at');
        } catch (again) {
          if ('$again'.contains('deleted_at')) return _adminRows(_columns);
          rethrow;
        }
      }
      rethrow;
    }
  }

  Future<List<CarBusiness>> _adminRows(String columns) async {
    final rows = await _client
        .from('car_businesses')
        .select(columns)
        .order('created_at', ascending: false);
    return [
      for (final row in rows)
        if (row is Map) _business(Map<String, dynamic>.from(row)),
    ];
  }

  @override
  Future<List<CarBusiness>> pendingAgencies() async {
    final rows = await _client
        .from('car_businesses')
        .select(_columns)
        .eq('kind', 'agency')
        .eq('approval_status', 'pending')
        .order('created_at');
    return [
      for (final row in rows)
        if (row is Map) _business(Map<String, dynamic>.from(row)),
    ];
  }

  @override
  Future<void> review({required String id, required String decision}) async {
    await _client.rpc(
      'admin_review_car_business',
      params: {'p_id': id, 'p_decision': decision},
    );
  }

  @override
  Future<void> deleteBusiness(String id) async {
    final row = await _client.rpc(
      'admin_delete_car_business',
      params: {'p_id': id},
    );
    if (row == null) throw StateError('delete_failed');
  }

  @override
  Future<void> restoreBusiness(String id) async {
    final row = await _client.rpc(
      'admin_restore_car_business',
      params: {'p_id': id},
    );
    if (row == null) throw StateError('restore_failed');
  }

  int? _ownerNumber(Object? value) {
    final profile = value is List && value.isNotEmpty ? value.first : value;
    if (profile is! Map) return null;
    final number = profile['user_number'];
    if (number is int) return number;
    if (number is num) return number.toInt();
    return null;
  }

  CarBusiness _business(Map<String, dynamic> row) {
    final path = row['logo_path'];
    return CarBusiness(
      id: row['id'] as String,
      ownerId: row['owner_id'] as String? ?? '',
      kind:
          CarBusiness.kindFrom(row['kind'] as String?) ??
          CarBusinessKind.dealership,
      slug: row['slug'] as String? ?? '',
      name: row['name'] as String? ?? '',
      description: row['description'] as String? ?? '',
      status: row['status'] as String? ?? 'active',
      ownerNumber: _ownerNumber(row['profiles']),
      approval: switch (row['approval_status']) {
        'pending' => CarBusinessApproval.pending,
        'approved' => CarBusinessApproval.approved,
        'rejected' => CarBusinessApproval.rejected,
        _ => CarBusinessApproval.notRequired,
      },
      phone: row['phone'] as String?,
      location: row['location'] as String?,
      logoPath: path is String && path.isNotEmpty ? path : null,
      logoUrl: path is String && path.isNotEmpty
          ? _client.storage.from('store-images').getPublicUrl(path)
          : null,
      deletedAt: DateTime.tryParse('${row['deleted_at'] ?? ''}'),
    );
  }

  CarBusinessListing _listing(Map<String, dynamic> row) {
    final path = firstBusinessCarPhotoPath(row['listing_media']);
    return CarBusinessListing(
      id: row['id'] as String,
      title: publicBusinessCarText(row['title'] as String?),
      description: publicBusinessCarText(
        row['description'] is String ? row['description'] as String : '',
      ),
      status: row['status'] as String? ?? '',
      priceKwd: businessCarStoredPrice(row['price_kwd']),
      imageUrl: path == null
          ? null
          : _client.storage.from('listing-images').getPublicUrl(path),
    );
  }

  Future<void> _writeBusiness({
    required String id,
    required String userId,
    required bool admin,
    required Map<String, Object?> changes,
  }) async {
    try {
      var request = _client.from('car_businesses').update(changes).eq('id', id);
      if (!admin) request = request.eq('owner_id', userId);
      final updated = await request.select('id').maybeSingle();
      if (updated == null || updated['id'] != id) {
        throw StateError('save_rejected');
      }
    } catch (error) {
      if (error is StateError) rethrow;
      final text = '$error';
      if (text.contains('42501') ||
          text.contains('row-level security') ||
          text.contains('permission denied')) {
        throw StateError('save_rejected');
      }
      rethrow;
    }
  }

  Future<String?> _storedLogo(String id) async {
    final row = await _client
        .from('car_businesses')
        .select('logo_path')
        .eq('id', id)
        .maybeSingle();
    final path = row?['logo_path'];
    return path is String && path.isNotEmpty ? path : null;
  }

  Future<void> _deleteLogoIfUnused(String path) async {
    try {
      final refs = await _client
          .from('car_businesses')
          .select('id')
          .eq('logo_path', path)
          .limit(1);
      if (refs.isNotEmpty) return;
      await _client.storage.from('store-images').remove([path]);
    } catch (_) {
      // The saved record already points at the replacement. An unused file
      // can remain if storage deletion is refused.
    }
  }

  Future<String?> _storedPhone(String id) async {
    final row = await _client
        .from('car_businesses')
        .select('phone')
        .eq('id', id)
        .maybeSingle();
    final phone = row?['phone'];
    return phone is String ? phone : null;
  }

  Future<String> _profileId(String? query) async {
    final trimmed = query?.trim() ?? '';
    if (trimmed.isEmpty) throw StateError('owner_required');
    final uuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    Map<String, dynamic>? row;
    if (uuid.hasMatch(trimmed)) {
      row = await _client
          .from('profiles')
          .select('id, status')
          .eq('id', trimmed)
          .maybeSingle();
    } else {
      row = await _client
          .from('profiles')
          .select('id, status')
          .eq('username', trimmed.toLowerCase())
          .maybeSingle();
      final number = int.tryParse(trimmed);
      if (row == null && number != null) {
        row = await _client
            .from('profiles')
            .select('id, status')
            .eq('user_number', number)
            .maybeSingle();
      }
    }
    final id = row?['id'];
    if (id is! String || id.isEmpty || row?['status'] != 'active') {
      throw StateError('owner_not_found');
    }
    return id;
  }
}
