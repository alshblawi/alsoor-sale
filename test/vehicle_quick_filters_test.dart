import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/car_businesses/domain/car_business.dart';
import 'package:foursale_pro/features/listings/domain/attribute_choices.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';

void main() {
  test('manufacturing years run from 2027 through 1900', () {
    final years = vehicleQuickYears();
    expect(years.first, 2027);
    expect(years.last, 1900);
    expect(years.length, 2027 - 1900 + 1);
    expect(years, contains(1900));
    expect(years, contains(2027));
  });

  test('brand, model, and year filter together and year stays numeric', () {
    const selected = BrowseCriteria(
      equals: {'make': 'toyota', 'model': 'land-cruiser', 'year': '2020'},
      minimums: {'mileage_km': 1000},
    );
    expect(selected.containment(), {
      'make': 'toyota',
      'model': 'land-cruiser',
      'year': 2020,
    });
    final cleared = withoutVehicleQuickFilters(selected);
    expect(cleared.equals, isEmpty);
    expect(cleared.minimums, {'mileage_km': 1000});
  });

  test('changing brand drops a model that does not belong to it', () {
    const slug = 'vehicles-used-cars';
    final toyota = attributeChoices(
      categorySlug: slug,
      key: 'model',
      make: 'toyota',
    );
    final bmw = attributeChoices(
      categorySlug: slug,
      key: 'model',
      make: 'bmw',
    );
    final toyotaModel = toyota.firstWhere((choice) => choice.value != 'other');
    expect(bmw.any((choice) => choice.value == toyotaModel.value), isFalse);
    expect(showsVehicleQuickFilters(slug), isTrue);
    expect(showsVehicleQuickFilters('electronics-phones'), isFalse);
  });

  test('a user can own more than one car business', () {
    expect(blocksAnotherCarBusiness(ownedBusinessId: null), isFalse);
    expect(
      blocksAnotherCarBusiness(
        ownedBusinessId: 'dealership',
        editingBusinessId: 'dealership',
      ),
      isFalse,
    );
    expect(blocksAnotherCarBusiness(ownedBusinessId: 'dealership'), isFalse);
    expect(
      blocksAnotherCarBusiness(
        ownedBusinessId: 'dealership',
        editingBusinessId: 'agency',
      ),
      isFalse,
    );
    expect(
      carBusinessSaveError('duplicate key car_businesses_owner_id_key', 'ar'),
      'تعذر حفظ النشاط.',
    );
    expect(
      duplicateCarBusinessOwnerMessage('ar'),
      'هذا المستخدم لديه مكتب أو وكالة مسجلة بالفعل',
    );
    expect(
      createdCarBusinessMessage(CarBusinessKind.dealership, 'ar'),
      'تم إنشاء مكتب السيارات بنجاح',
    );
    expect(
      createdCarBusinessMessage(CarBusinessKind.rental, 'ar'),
      'تم إنشاء مكتب تأجير السيارات بنجاح',
    );
    expect(
      createdCarBusinessMessage(CarBusinessKind.agency, 'ar'),
      'تم إنشاء وكالة السيارات بنجاح',
    );
    expect(normalizeCarBusinessPhone('+965 5000 0000'), '+96550000000');
    expect(
      isDuplicateCarBusinessError('duplicate key car_businesses_owner_id_key'),
      isTrue,
    );
  });
}
