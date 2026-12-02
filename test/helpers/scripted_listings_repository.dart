import 'dart:typed_data';

import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';

/// Location data for the form. [publish] records the attempt and refuses,
/// so a test cannot treat a local double as a published ad.
class ScriptedListingsRepository implements ListingsRepository {
  ScriptedListingsRepository({
    this.categories = const [],
    this.districts = const [],
  });

  var publishCount = 0;
  final List<ListingCategoryChoice> categories;
  final List<ListingDistrict> districts;

  @override
  Future<List<ListingCountry>> fetchCountries() async {
    return const [
      ListingCountry(id: 'kw', code: 'KW', nameEn: 'Kuwait', nameAr: 'الكويت'),
    ];
  }

  @override
  Future<List<ListingCity>> fetchCities(String countryId) async {
    if (countryId != 'kw') return const [];
    return const [
      ListingCity(
        id: 'capital',
        countryId: 'kw',
        nameEn: 'Capital',
        nameAr: 'العاصمة',
      ),
    ];
  }

  @override
  Future<List<ListingDistrict>> fetchDistricts(String cityId) async {
    return [
      for (final district in districts)
        if (district.cityId == cityId) district,
    ];
  }

  @override
  Future<List<ListingCategoryChoice>> fetchSearchCategories() async =>
      categories;

  @override
  Future<List<ListingAttribute>> fetchRequiredAttributes(
    String categorySlug,
  ) async {
    return const [];
  }

  @override
  Future<void> publish(
    ListingDraft draft, {
    void Function(int completed, int total)? onProgress,
  }) {
    publishCount += 1;
    final total = draft.images.length + (draft.video == null ? 0 : 1);
    onProgress?.call(0, total);
    return Future<void>.error(StateError('Publishing is not simulated.'));
  }

  @override
  Future<String> saveDraft(
    ListingDraft draft, {
    void Function(int completed, int total)? onProgress,
  }) {
    return Future<String>.error(StateError('Drafts are not simulated.'));
  }

  @override
  Future<void> updateContact({
    required String listingId,
    required String contactPhone,
  }) {
    return Future<void>.error(StateError('Contact updates are not simulated.'));
  }

  @override
  Future<EditableListing> fetchEditable(String id) {
    return Future<EditableListing>.error(
      StateError('Listing edits are not simulated.'),
    );
  }

  @override
  Future<void> save(ListingUpdate update) {
    return Future<void>.error(StateError('Listing edits are not simulated.'));
  }

  @override
  Future<void> publishExisting(String id) {
    return Future<void>.error(StateError('Publishing is not simulated.'));
  }

  @override
  Future<void> renew(String id) {
    return Future<void>.error(StateError('Renewal is not simulated.'));
  }

  @override
  Future<void> markSold(String id) {
    return Future<void>.error(StateError('Sold status is not simulated.'));
  }

  @override
  Future<void> markAvailable(String id) {
    return Future<void>.error(StateError('Available status is not simulated.'));
  }

  @override
  Future<void> remove(String id) {
    return Future<void>.error(StateError('Removal is not simulated.'));
  }

  @override
  Future<Uri?> inspectionUrl(String path) async => null;

  @override
  Future<Uint8List?> plateOriginal(String mediaId) async => null;

  @override
  Future<void> deleteDraft(String id) {
    return Future<void>.error(StateError('Removal is not simulated.'));
  }
}
