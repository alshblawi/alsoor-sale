import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/listings/domain/listing_failure.dart';
import 'package:foursale_pro/features/listings/domain/listing_input.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('title, description, and price follow the listing constraints', () {
    expect(ListingInput.titleIssue('ab'), ListingFieldIssue.titleInvalid);
    expect(ListingInput.titleIssue('abc'), isNull);
    expect(ListingInput.titleIssue(' ${'a' * 120} '), isNull);
    expect(ListingInput.titleIssue('a' * 121), ListingFieldIssue.titleInvalid);

    expect(ListingInput.descriptionIssue('  '), isNull);
    expect(ListingInput.descriptionIssue('Ready to view'), isNull);

    expect(ListingInput.priceIssue(''), ListingFieldIssue.priceInvalid);
    expect(ListingInput.priceIssue('-1'), ListingFieldIssue.priceInvalid);
    expect(ListingInput.priceIssue('1.2345'), ListingFieldIssue.priceInvalid);
    expect(
      ListingInput.priceIssue('1000000000'),
      ListingFieldIssue.priceInvalid,
    );
    expect(ListingInput.priceIssue('0'), isNull);
    expect(ListingInput.priceIssue('10.500'), isNull);
    expect(ListingInput.priceIssue('999999999.999'), isNull);
    expect(ListingInput.parsePrice('10.500'), 10.5);
  });

  test('photos must match the listing-images bucket', () {
    expect(
      ListingInput.imageIssue(byteLength: null, mimeType: null),
      ListingFieldIssue.imageRequired,
    );
    expect(
      ListingInput.imageIssue(byteLength: 10, mimeType: 'image/gif'),
      ListingFieldIssue.imageType,
    );
    expect(
      ListingInput.imageIssue(
        byteLength: ListingImage.maxBytes + 1,
        mimeType: 'image/jpeg',
      ),
      ListingFieldIssue.imageTooLarge,
    );
    expect(
      ListingInput.imageIssue(
        byteLength: ListingImage.maxBytes,
        mimeType: 'image/jpeg',
      ),
      isNull,
    );
    expect(mimeTypeForName('photo.JPG'), 'image/jpeg');
    expect(mimeTypeForName('photo.bin', reported: 'image/jpg'), 'image/jpeg');
    expect(mimeTypeForName('photo.gif', reported: 'image/gif'), isNull);
    expect(mimeTypeForBytes([0xFF, 0xD8, 0xFF, 0xD9]), 'image/jpeg');
    expect(
      mimeTypeForBytes([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
      'image/png',
    );
    final heic = Uint8List(12);
    heic.setRange(4, 12, 'ftypheic'.codeUnits);
    expect(mimeTypeForBytes(heic), 'image/heic');
    expect(imageMime(heic, name: 'image_picker_123.jpg'), 'image/heic');
    expect(
      imageMime(
        Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]),
        name: 'photo.heic',
      ),
      'image/jpeg',
    );
    expect(imageMime(Uint8List(0), name: 'photo.png'), 'image/png');
    final mov = Uint8List(12);
    mov.setRange(4, 12, 'ftypqt  '.codeUnits);
    final mp4 = Uint8List(12);
    mp4.setRange(4, 12, 'ftypisom'.codeUnits);
    expect(mimeTypeForVideoBytes(mov), 'video/quicktime');
    expect(videoMime(mov, name: 'clip.mp4'), 'video/quicktime');
    expect(videoMime(mp4, name: 'clip.mov'), 'video/mp4');
    expect(videoMime(heic, name: 'clip.mp4'), isNull);
    expect(
      ListingInput.imageIssue(
        byteLength: heic.length,
        mimeType: mimeTypeForBytes(heic),
      ),
      isNull,
    );

    final photo = ListingImage(bytes: Uint8List(8), mimeType: 'image/jpeg');
    expect(ListingInput.photosIssue(const []), ListingFieldIssue.imageRequired);
    expect(ListingInput.photosIssue([photo]), isNull);
    expect(
      ListingInput.photosIssue(List.filled(ListingImage.maxCount, photo)),
      isNull,
    );
    expect(
      ListingInput.photosIssue(List.filled(ListingImage.maxCount + 1, photo)),
      ListingFieldIssue.tooManyPhotos,
    );
    expect(
      ListingInput.addedPhotosIssue(existingCount: 4, addedCount: 1),
      isNull,
    );
    expect(
      ListingInput.addedPhotosIssue(existingCount: 5, addedCount: 0),
      isNull,
    );
    expect(
      ListingInput.addedPhotosIssue(existingCount: 8, addedCount: 0),
      isNull,
    );
    expect(
      ListingInput.addedPhotosIssue(existingCount: 4, addedCount: 2),
      ListingFieldIssue.tooManyPhotos,
    );
    expect(
      ListingInput.addedPhotosIssue(existingCount: 5, addedCount: 1),
      ListingFieldIssue.tooManyPhotos,
    );
    expect(ListingInput.videoIssue(byteLength: null, mimeType: null), isNull);
    expect(
      ListingInput.videoIssue(
        byteLength: ListingVideo.maxBytes,
        mimeType: 'video/mp4',
        durationSeconds: 30,
      ),
      isNull,
    );
    expect(
      ListingInput.videoIssue(
        byteLength: 10,
        mimeType: 'video/mp4',
        durationSeconds: 30.01,
      ),
      ListingFieldIssue.videoTooLong,
    );
    expect(
      ListingInput.videoIssue(byteLength: 10, mimeType: 'video/mp4'),
      ListingFieldIssue.videoTooLong,
    );
    expect(
      ListingInput.videoIssue(
        byteLength: ListingVideo.maxBytes + 1,
        mimeType: 'video/mp4',
      ),
      ListingFieldIssue.videoTooLarge,
    );
    expect(
      ListingInput.videoIssue(
        byteLength: 10,
        mimeType: 'video/mp4',
        durationSeconds: 31,
      ),
      ListingFieldIssue.videoTooLong,
    );
    expect(mimeTypeForVideo('clip.MOV'), 'video/quicktime');
    expect(mimeTypeForVideo('clip.bin', reported: 'video/mp4'), 'video/mp4');
  });

  test('required category attributes encode to the database types', () {
    const year = ListingAttribute(
      key: 'year',
      labelEn: 'Year',
      labelAr: 'سنة الصنع',
      type: ListingAttributeType.integer,
      min: 1950,
      max: 2100,
    );
    const purpose = ListingAttribute(
      key: 'listing_purpose',
      labelEn: 'Purpose',
      labelAr: 'الغرض',
      type: ListingAttributeType.select,
      options: [
        ListingAttributeOption(
          value: 'sale',
          labelEn: 'For sale',
          labelAr: 'للبيع',
        ),
      ],
    );

    expect(
      ListingInput.attributeIssue(year, '1949'),
      ListingFieldIssue.attributeInvalid,
    );
    expect(ListingInput.encodeAttribute(year, '2020'), 2020);
    expect(ListingInput.encodeAttribute(purpose, 'sale'), 'sale');
    expect(ListingInput.encodeAttribute(purpose, 'lease'), isNull);
  });

  test('database errors stay failures and never look like success', () {
    expect(
      ListingFailure.from(
        const PostgrestException(message: 'duplicate_listing', code: '23505'),
      ).kind,
      ListingFailureKind.duplicate,
    );
    expect(
      ListingFailure.from(
        const PostgrestException(
          message: 'active_listing_limit_reached',
          code: '23514',
        ),
      ).kind,
      ListingFailureKind.limitReached,
    );
    expect(
      ListingFailure.from(
        const StorageException('mime type not supported', statusCode: '415'),
      ).kind,
      ListingFailureKind.imageRejected,
    );
    expect(
      ListingFailure.from(
        const PostgrestException(
          message: 'listing_video_limit_reached',
          code: '23514',
        ),
      ).kind,
      ListingFailureKind.mediaRejected,
    );
    expect(
      ListingFailure.from(
        const PostgrestException(
          message: 'listing_contact_required',
          code: '23514',
        ),
      ).kind,
      ListingFailureKind.contactRequired,
    );
    expect(
      ListingFailure.from(
        const PostgrestException(
          message: 'listing_not_renewable',
          code: '23514',
        ),
      ).kind,
      ListingFailureKind.notRenewable,
    );
    expect(
      ListingFailure.from(
        const PostgrestException(
          message: 'listing_core_fields_locked',
          code: '23514',
        ),
      ).kind,
      ListingFailureKind.coreLocked,
    );
  });

  test('gcc mobile numbers require a known country code and length', () {
    expect(GccPhone.nationalIssue('+965', '51234567'), isNull);
    expect(GccPhone.e164('+965', '5123 4567'), '+96551234567');
    expect(
      GccPhone.nationalIssue('+965', '5123456'),
      ListingFieldIssue.phoneInvalid,
    );
    expect(GccPhone.nationalIssue('+966', '512345678'), isNull);
    expect(GccPhone.nationalIssue('+971', '501234567'), isNull);
    expect(GccPhone.nationalIssue('+974', '33123456'), isNull);
    expect(GccPhone.nationalIssue('+973', '36001234'), isNull);
    expect(GccPhone.nationalIssue('+968', '91234567'), isNull);
    expect(
      GccPhone.nationalIssue('+1', '2025550100'),
      ListingFieldIssue.phoneInvalid,
    );
    expect(GccPhone.consentIssue(false), ListingFieldIssue.phoneConsent);
    expect(GccPhone.consentIssue(true), isNull);
    expect(GccPhone.isE164('+96551234567'), isTrue);
    expect(GccPhone.isE164('+9655123456'), isFalse);
    expect(GccPhone.split('+966512345678')?.national, '512345678');
  });
}
