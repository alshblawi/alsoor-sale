import 'dart:typed_data';

import '../domain/listing_failure.dart';
import '../domain/listing_models.dart';

/// Reads public location and category data, and publishes one listing.
abstract interface class ListingsRepository {
  Future<List<ListingCountry>> fetchCountries();

  Future<List<ListingCity>> fetchCities(String countryId);

  Future<List<ListingDistrict>> fetchDistricts(String cityId);

  /// Active categories, including subcategories. No rows are created.
  Future<List<ListingCategoryChoice>> fetchSearchCategories();

  /// Required attributes for [categorySlug]. Publishing without them is
  /// rejected by the database for vehicles and real estate.
  Future<List<ListingAttribute>> fetchRequiredAttributes(String categorySlug);

  /// Creates a draft, uploads its photos and optional video, then publishes.
  ///
  /// [onProgress] reports how many files have finished uploading.
  /// Throws [ListingFailure] when Supabase refuses the write. A thrown error
  /// means the ad was not published.
  Future<void> publish(
    ListingDraft draft, {
    void Function(int completed, int total)? onProgress,
  });

  /// Stores one unpublished listing. A failed payment keeps this row.
  /// Calling it again for a new attempt must not insert a second row; the
  /// caller reuses the returned id.
  Future<String> saveDraft(
    ListingDraft draft, {
    void Function(int completed, int total)? onProgress,
  });

  /// Replaces the published contact number on a listing the caller owns.
  Future<void> updateContact({
    required String listingId,
    required String contactPhone,
  });

  /// One listing the signed-in seller is allowed to manage.
  Future<EditableListing> fetchEditable(String id);

  /// Saves text, location, contact, and media. Existing media is removed only
  /// inside the database function, after the new files are in Storage.
  Future<void> save(ListingUpdate update);

  /// Publishes a draft the seller already created. Does not insert a new row.
  Future<void> publishExisting(String id);

  /// Extends an expired listing through `renew_listing`.
  Future<void> renew(String id);

  /// Marks a listing the caller owns as sold through `set_listing_status`.
  Future<void> markSold(String id);

  /// Returns a sold listing the caller owns to active, when it has not expired.
  Future<void> markAvailable(String id);

  /// Deletes a listing the caller owns through `remove_listing`.
  Future<void> remove(String id);

  /// Hard-deletes a draft. RLS rejects every other status.
  Future<void> deleteDraft(String id);

  /// Short-lived URL for a private inspection file. Null when the path is empty.
  Future<Uri?> inspectionUrl(String path);

  /// Private uncovered bytes for one listing photo. Null when none was stored.
  /// A missing original does not reconstruct a covered public file.
  Future<Uint8List?> plateOriginal(String mediaId);
}

/// Used when the app has no Supabase credentials. Publishing always fails.
class UnavailableListingsRepository implements ListingsRepository {
  const UnavailableListingsRepository();

  @override
  Future<List<ListingCountry>> fetchCountries() => _refuse();

  @override
  Future<List<ListingCity>> fetchCities(String countryId) => _refuse();

  @override
  Future<List<ListingDistrict>> fetchDistricts(String cityId) => _refuse();

  @override
  Future<List<ListingCategoryChoice>> fetchSearchCategories() => _refuse();

  @override
  Future<List<ListingAttribute>> fetchRequiredAttributes(String categorySlug) =>
      _refuse();

  @override
  Future<void> publish(
    ListingDraft draft, {
    void Function(int completed, int total)? onProgress,
  }) => _refuse();

  @override
  Future<String> saveDraft(
    ListingDraft draft, {
    void Function(int completed, int total)? onProgress,
  }) => _refuse();

  @override
  Future<void> updateContact({
    required String listingId,
    required String contactPhone,
  }) => _refuse();

  @override
  Future<EditableListing> fetchEditable(String id) => _refuse();

  @override
  Future<void> save(ListingUpdate update) => _refuse();

  @override
  Future<void> publishExisting(String id) => _refuse();

  @override
  Future<void> renew(String id) => _refuse();

  @override
  Future<void> markSold(String id) => _refuse();

  @override
  Future<void> markAvailable(String id) => _refuse();

  @override
  Future<void> remove(String id) => _refuse();

  @override
  Future<void> deleteDraft(String id) => _refuse();

  @override
  Future<Uri?> inspectionUrl(String path) => _refuse();

  @override
  Future<Uint8List?> plateOriginal(String mediaId) => _refuse();

  Future<T> _refuse<T>() async {
    throw const ListingFailure(ListingFailureKind.notConfigured);
  }
}
