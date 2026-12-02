import '../../listings/domain/listing_input.dart';
import '../../listings/domain/listing_models.dart';
import 'car_business.dart';

/// Neutral title stored when the database requires one.
const businessCarSaleTitle = 'سيارة للبيع';

/// Neutral title for a rental-office car.
const businessCarRentalTitle = 'سيارة للإيجار';

/// The existing public category for a business car.
///
/// A rental office uses car rentals. An official agency uses new cars.
/// A dealership uses used cars. No brand, year, mileage, or condition is
/// written with that placement.
String businessCarCategorySlug(CarBusinessKind kind) {
  return switch (kind) {
    CarBusinessKind.rental => 'vehicles-rentals',
    CarBusinessKind.agency => 'vehicles-new-cars',
    CarBusinessKind.dealership => 'vehicles-used-cars',
  };
}

String businessCarTitle(CarBusinessKind kind) {
  return kind == CarBusinessKind.rental
      ? businessCarRentalTitle
      : businessCarSaleTitle;
}

/// Empty price stays empty. A typed price, including zero, is a real price.
num? businessCarPrice(String price) {
  final text = price.trim();
  if (text.isEmpty) return null;
  return ListingInput.parsePrice(text);
}

/// Uses the business phone when it is already a valid international number.
String? businessCarContact(String? phone) {
  final value = phone?.trim() ?? '';
  if (!GccPhone.isE164(value)) return null;
  return value;
}

/// Photos, price, and description may all be empty.
///
/// A typed price or description must still fit the existing listing checks.
/// New photos share the existing five-photo limit with photos already stored.
String? businessCarDraftIssue({
  required String price,
  required String description,
  required int existingPhotoCount,
  required int addedPhotoCount,
  List<ListingImage> addedPhotos = const [],
}) {
  if (price.trim().isNotEmpty && ListingInput.priceIssue(price) != null) {
    return 'price_invalid';
  }
  if (ListingInput.descriptionIssue(description) != null) {
    return 'description_invalid';
  }
  if (ListingInput.addedPhotosIssue(
        existingCount: existingPhotoCount,
        addedCount: addedPhotoCount,
      ) !=
      null) {
    return 'too_many_photos';
  }
  for (final photo in addedPhotos) {
    final issue = ListingInput.imageIssue(
      byteLength: photo.bytes.length,
      mimeType: photo.mimeType,
    );
    if (issue == ListingFieldIssue.imageTooLarge) return 'image_too_large';
    if (issue != null) return 'image_invalid';
  }
  return null;
}

/// Columns written when a business car is created.
///
/// `owner_id` is omitted on purpose. Authenticated users are not granted
/// INSERT on that column, and `listings_client_guard` assigns `auth.uid()`
/// before the row is checked. Sending it is rejected as
/// `permission denied for column owner_id`.
///
/// Title, business, and category are assigned. Specifications, location,
/// and a missing phone are left unset.
Map<String, dynamic> businessCarInsert({
  required String ownerId,
  required String businessId,
  required CarBusinessKind kind,
  required String categoryId,
  required String description,
  required String price,
  required String? contactPhone,
}) {
  if (ownerId.isEmpty) throw StateError('sign_in_required');
  final phone = businessCarContact(contactPhone);
  return {
    'car_business_id': businessId,
    'category_id': categoryId,
    'title': businessCarTitle(kind),
    'description': description.trim(),
    'price_kwd': businessCarPrice(price),
    'attributes': <String, Object>{},
    'contact_phone': ?phone,
    if (phone != null) 'contact_phone_published': true,
  };
}

/// An edit writes the price and description only.
Map<String, dynamic> businessCarUpdate({
  required String description,
  required String price,
}) {
  return {
    'description': description.trim(),
    'price_kwd': businessCarPrice(price),
  };
}

/// Photos the owner did not choose to remove stay on the advertisement.
List<String> keptBusinessCarPhotoIds({
  required List<String> existingIds,
  required List<String> removedIds,
}) {
  final removed = removedIds.toSet();
  return [
    for (final id in existingIds)
      if (!removed.contains(id)) id,
  ];
}

/// One photo already stored on a business car.
class BusinessCarPhoto {
  const BusinessCarPhoto({required this.id, required this.url});

  final String id;
  final String url;
}

/// The three fields the owner can edit, plus the photos already stored.
class BusinessCarRecord {
  const BusinessCarRecord({
    required this.id,
    required this.description,
    required this.priceText,
    required this.photos,
  });

  final String id;
  final String description;
  final String priceText;
  final List<BusinessCarPhoto> photos;
}

String businessCarFailureCode(Object error) {
  if (error is StateError && error.message.isNotEmpty) {
    const known = {
      'sign_in_required',
      'price_invalid',
      'description_invalid',
      'too_many_photos',
      'image_too_large',
      'image_invalid',
      'forbidden',
      'duplicate_listing',
      'image_required',
      'category_unavailable',
      'save_failed',
    };
    if (known.contains(error.message) ||
        error.message.startsWith('diagnostic:')) {
      return error.message;
    }
  }
  final text = '$error';
  if (text.contains('duplicate_listing')) return 'duplicate_listing';
  if (text.contains('listing_image_required')) return 'image_required';
  if (text.contains('listing_image_limit')) return 'too_many_photos';
  if (text.contains('car_business_forbidden')) return 'forbidden';
  if (text.contains('car_business_category') ||
      text.contains('category_not_available')) {
    return 'category_unavailable';
  }
  final detail = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (detail.isEmpty) return 'save_failed';
  final clipped = detail.length > 180 ? detail.substring(0, 180) : detail;
  return 'diagnostic:$clipped';
}
