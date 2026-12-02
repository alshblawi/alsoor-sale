import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/add_ad/presentation/required_fields.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/category_groups.dart';
import 'package:foursale_pro/features/listings/domain/listing_input.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/listings/domain/listing_write.dart';

void main() {
  test('an empty mobile number is stored as unpublished', () {
    final row = listingInsertRow(
      categoryId: 'category',
      countryId: 'country',
      cityId: 'city',
      title: 'Phone listing',
      description: 'No number',
      priceKwd: 10,
      attributes: const {},
      contactPhone: '',
    );
    expect(row['contact_phone'], isNull);
    expect(row['contact_phone_published'], isFalse);

    final kept = listingInsertRow(
      categoryId: 'category',
      countryId: 'country',
      cityId: 'city',
      title: 'Phone listing',
      description: 'With number',
      priceKwd: 10,
      attributes: const {},
      contactPhone: '+96551234567',
    );
    expect(kept['contact_phone'], '+96551234567');
    expect(kept['contact_phone_published'], isTrue);
  });

  test('a video over 30 seconds is rejected by duration', () {
    expect(
      ListingInput.videoIssue(
        byteLength: 1000,
        mimeType: 'video/mp4',
        durationSeconds: 31,
      ),
      ListingFieldIssue.videoTooLong,
    );
    expect(
      ListingInput.videoIssue(
        byteLength: ListingVideo.maxBytes + 1,
        mimeType: 'video/mp4',
        durationSeconds: 20,
      ),
      ListingFieldIssue.videoTooLarge,
    );
    expect(
      ListingInput.videoIssue(
        byteLength: 1000,
        mimeType: 'video/mp4',
        durationSeconds: 30,
      ),
      isNull,
    );
  });

  test('only an empty required field is highlighted', () {
    expect(
      requiredFieldError(empty: true, listed: true, invalidMessage: 'invalid'),
      fieldHighlight,
    );
    expect(
      requiredFieldError(
        empty: false,
        listed: false,
        invalidMessage: 'invalid',
      ),
      'invalid',
    );
    expect(
      requiredFieldError(empty: true, listed: false, invalidMessage: null),
      isNull,
    );
  });

  test('legacy electronics categories stay reachable from the hub', () {
    final slugs = [
      for (final section in electronicsHubSections)
        for (final tile in section.tiles) tile.slug,
    ];
    expect(slugs, contains('electronics-phones'));
    expect(slugs, contains('electronics-computers'));
    expect(slugs, contains('electronics-cameras'));
    expect(slugs, contains('electronics-gaming'));
    expect(slugs, contains('electronics-tvs'));
    expect(slugs, contains('electronics-iphone'));
    expect(slugs, isNot(contains('electronics-pc-ram')));
    expect(AdCategory.electronics.slug, 'electronics');
  });
}
