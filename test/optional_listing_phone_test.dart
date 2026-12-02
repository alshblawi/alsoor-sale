import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/listings/domain/listing_failure.dart';
import 'package:foursale_pro/features/listings/domain/listing_input.dart';
import 'package:foursale_pro/features/listings/domain/listing_write.dart';

void main() {
  test('publishing and editing accept a blank mobile number', () {
    expect(
      GccPhone.phoneFormIssue(dialCode: '+965', national: '', consent: false),
      isNull,
    );
    expect(
      GccPhone.phoneFormIssue(
        dialCode: '+965',
        national: '   ',
        consent: false,
      ),
      isNull,
    );
    expect(
      GccPhone.listingContactPhone(
        dialCode: '+965',
        national: '  ',
        consent: false,
      ),
      isEmpty,
    );
    expect(listingPhoneOrReject(''), isNull);
    expect(listingPhoneOrReject('   '), isNull);

    for (final phone in ['', '   ']) {
      final inserted = listingInsertRow(
        categoryId: 'category',
        countryId: 'country',
        cityId: 'city',
        title: 'Desk',
        description: 'Wooden desk',
        priceKwd: 15,
        attributes: const {},
        contactPhone: phone,
      );
      expect(inserted['contact_phone'], isNull);
      expect(inserted['contact_phone_published'], isFalse);

      final edited = listingUpdateRow(
        title: 'Desk',
        description: 'Wooden desk',
        priceKwd: 15,
        cityId: 'city',
        contactPhone: phone,
        latitude: null,
        longitude: null,
      );
      expect(edited['contact_phone'], isNull);
      expect(edited['contact_phone_published'], isFalse);
    }
  });

  test('a valid mobile number is kept and an invalid one is rejected', () {
    expect(
      GccPhone.phoneFormIssue(
        dialCode: '+965',
        national: '51234567',
        consent: true,
      ),
      isNull,
    );
    expect(
      GccPhone.listingContactPhone(
        dialCode: '+965',
        national: '51234567',
        consent: true,
      ),
      '+96551234567',
    );
    final inserted = listingInsertRow(
      categoryId: 'category',
      countryId: 'country',
      cityId: 'city',
      title: 'Desk',
      description: 'Wooden desk',
      priceKwd: 15,
      attributes: const {},
      contactPhone: '+96551234567',
    );
    expect(inserted['contact_phone'], '+96551234567');
    expect(inserted['contact_phone_published'], isTrue);
    expect(listingPhoneOrReject('+96551234567'), '+96551234567');

    expect(
      GccPhone.phoneFormIssue(dialCode: '+965', national: '123', consent: true),
      ListingFieldIssue.phoneInvalid,
    );
    expect(
      GccPhone.phoneFormIssue(
        dialCode: '+965',
        national: '51234567',
        consent: false,
      ),
      ListingFieldIssue.phoneConsent,
    );
    expect(
      () => listingPhoneOrReject('12345'),
      throwsA(
        isA<ListingFailure>().having(
          (failure) => failure.kind,
          'kind',
          ListingFailureKind.contactRequired,
        ),
      ),
    );
    expect(
      () => listingUpdateRow(
        title: 'Desk',
        description: 'Wooden desk',
        priceKwd: 15,
        cityId: 'city',
        contactPhone: '+999',
        latitude: null,
        longitude: null,
      ),
      throwsA(isA<ListingFailure>()),
    );
  });

  test('title and photos stay required and description may be empty', () {
    expect(ListingInput.titleIssue(''), ListingFieldIssue.titleInvalid);
    expect(ListingInput.titleIssue('Ab'), ListingFieldIssue.titleInvalid);
    expect(ListingInput.descriptionIssue(''), isNull);
    expect(ListingInput.priceIssue(''), ListingFieldIssue.priceInvalid);
    expect(ListingInput.photosIssue(const []), ListingFieldIssue.imageRequired);
    expect(ListingInput.titleIssue('Wooden desk'), isNull);
  });
}
