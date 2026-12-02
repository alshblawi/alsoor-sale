import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/listings/domain/listing_input.dart';
import 'package:foursale_pro/features/listings/domain/listing_media.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a supported photo keeps its bytes when the extension is wrong',
    () async {
      final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
      final prepared = await prepareListingImage(jpeg, name: 'photo.gif');

      expect(prepared.issue, isNull);
      expect(prepared.image?.mimeType, 'image/jpeg');
      expect(prepared.image?.bytes, jpeg);
    },
  );

  test(
    'a GIF is converted to PNG and a fake mp4 name is not a video',
    () async {
      final gif = Uint8List.fromList([
        0x47,
        0x49,
        0x46,
        0x38,
        0x39,
        0x61,
        0x01,
        0x00,
        0x01,
        0x00,
        0x80,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0xFF,
        0xFF,
        0xFF,
        0x2C,
        0x00,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x01,
        0x00,
        0x00,
        0x02,
        0x02,
        0x44,
        0x01,
        0x00,
        0x3B,
      ]);
      final prepared = await prepareListingImage(gif, name: 'photo.jpg');

      expect(prepared.issue, isNull);
      expect(prepared.image?.mimeType, 'image/png');
      expect(prepared.image!.bytes.length, greaterThan(8));
      expect(prepared.image!.bytes[0], 0x89);

      final threeGp = Uint8List(12);
      threeGp.setRange(4, 12, 'ftyp3gp4'.codeUnits);
      expect(videoMime(threeGp, name: 'clip.mp4'), isNull);

      final mp4 = Uint8List(12);
      mp4.setRange(4, 12, 'ftypiso6'.codeUnits);
      expect(videoMime(mp4, name: 'clip.avi'), 'video/mp4');
      expect(videoMime(Uint8List(0), name: 'clip.mp4'), 'video/mp4');
    },
  );

  test('an undecodable file is rejected without using its extension', () async {
    final prepared = await prepareListingImage(
      Uint8List.fromList([1, 2, 3, 4]),
      name: 'photo.png',
      reported: 'image/png',
    );
    expect(prepared.image, isNull);
    expect(prepared.issue, ListingFieldIssue.imageType);
  });
}
