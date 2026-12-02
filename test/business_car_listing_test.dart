import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/car_businesses/domain/business_car_listing.dart';
import 'package:foursale_pro/features/car_businesses/domain/car_business.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';

void main() {
  test('every combination of the three fields can be published', () {
    for (final price in ['', '1500', '0']) {
      for (final description in ['', 'سيارة نظيفة']) {
        for (final photos in [0, 1]) {
          expect(
            businessCarDraftIssue(
              price: price,
              description: description,
              existingPhotoCount: 0,
              addedPhotoCount: photos,
            ),
            isNull,
            reason: '$price / $description / $photos',
          );
        }
      }
    }
  });

  test('a business car is assigned without invented specifications', () {
    final dealership = businessCarInsert(
      ownerId: 'owner-1',
      businessId: 'business-1',
      kind: CarBusinessKind.dealership,
      categoryId: 'category-used',
      description: '',
      price: '',
      contactPhone: null,
    );
    expect(dealership['title'], 'سيارة للبيع');
    expect(dealership.containsKey('owner_id'), isFalse);
    expect(dealership['car_business_id'], 'business-1');
    expect(dealership['description'], '');
    expect(dealership['price_kwd'], isNull);
    expect(dealership['attributes'], isEmpty);
    expect(dealership.containsKey('contact_phone'), isFalse);
    expect(dealership.containsKey('condition'), isFalse);
    expect(businessCarCategorySlug(CarBusinessKind.dealership), 'vehicles-used-cars');

    final agency = businessCarInsert(
      ownerId: 'owner-1',
      businessId: 'business-2',
      kind: CarBusinessKind.agency,
      categoryId: 'category-new',
      description: 'الوصف',
      price: '2500.5',
      contactPhone: '+96512345678',
    );
    expect(agency['title'], 'سيارة للبيع');
    expect(agency['price_kwd'], 2500.5);
    expect(agency['contact_phone'], '+96512345678');
    expect(agency['contact_phone_published'], isTrue);
    expect(businessCarCategorySlug(CarBusinessKind.agency), 'vehicles-new-cars');

    expect(businessCarTitle(CarBusinessKind.rental), 'سيارة للإيجار');
    expect(businessCarCategorySlug(CarBusinessKind.rental), 'vehicles-rentals');
    expect(businessCarContact('12345678'), isNull);
  });

  test('editing changes only price and description and keeps other photos', () {
    final update = businessCarUpdate(description: '  بعد التعديل  ', price: '');
    expect(update.keys, ['description', 'price_kwd']);
    expect(update['description'], 'بعد التعديل');
    expect(update['price_kwd'], isNull);
    expect(
      keptBusinessCarPhotoIds(
        existingIds: ['photo-1', 'photo-2'],
        removedIds: ['photo-2'],
      ),
      ['photo-1'],
    );
  });

  test('invalid price, a long description, and a sixth photo are rejected', () {
    expect(
      businessCarDraftIssue(
        price: '-1',
        description: '',
        existingPhotoCount: 0,
        addedPhotoCount: 0,
      ),
      'price_invalid',
    );
    expect(
      businessCarDraftIssue(
        price: '',
        description: 'ا' * 5001,
        existingPhotoCount: 0,
        addedPhotoCount: 0,
      ),
      'description_invalid',
    );
    expect(
      businessCarDraftIssue(
        price: '',
        description: '',
        existingPhotoCount: 4,
        addedPhotoCount: 2,
      ),
      'too_many_photos',
    );
    expect(
      businessCarDraftIssue(
        price: '',
        description: '',
        existingPhotoCount: 0,
        addedPhotoCount: 1,
        addedPhotos: [
          ListingImage(bytes: Uint8List(0), mimeType: 'image/jpeg'),
        ],
      ),
      'image_invalid',
    );
  });

  test('a denied owner column is reported instead of a generic failure', () {
    expect(
      businessCarFailureCode(
        StateError('permission denied for column owner_id'),
      ),
      'diagnostic:Bad state: permission denied for column owner_id',
    );
    expect(
      () => businessCarInsert(
        ownerId: '',
        businessId: 'business-1',
        kind: CarBusinessKind.dealership,
        categoryId: 'category-used',
        description: '',
        price: '',
        contactPhone: null,
      ),
      throwsA(isA<StateError>().having((error) => error.message, 'message', 'sign_in_required')),
    );
  });
}
