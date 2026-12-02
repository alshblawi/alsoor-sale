import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/add_ad/data/device_image_picker.dart';
import 'package:foursale_pro/features/listings/domain/listing_input.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  test(
    'iOS picker errors keep permission denial distinct from a bad photo',
    () {
      expect(
        mediaSelectionIssue(
          PlatformException(
            code: 'invalid_image',
            message: 'Could not decode image data.',
          ),
        ),
        ListingFieldIssue.imageUnavailable,
      );
      expect(
        mediaSelectionIssue(
          PlatformException(
            code: 'photo_access_denied',
            message: 'The user did not allow photo access.',
          ),
        ),
        ListingFieldIssue.permissionDenied,
      );
      expect(
        mediaSelectionIssue(
          PlatformException(
            code: 'camera_access_restricted',
            message: 'The user is not allowed to use the camera.',
          ),
        ),
        ListingFieldIssue.permissionDenied,
      );
      expect(
        mediaSelectionIssue(
          PlatformException(
            code: 'multiple_request',
            message: 'Cancelled by a second request.',
          ),
        ),
        isNull,
      );
      expect(
        mediaSelectionIssue(StateError('unreadable')),
        ListingFieldIssue.imageUnavailable,
      );
      expect(
        mediaSelectionIssue(
          PlatformException(
            code: 'invalid_video',
            message: 'Cannot load representation of type public.movie',
          ),
          video: true,
        ),
        ListingFieldIssue.videoUnavailable,
      );
      expect(
        mediaSelectionIssue(
          PlatformException(
            code: 'microphone_access_denied',
            message: 'The user did not allow microphone access.',
          ),
          video: true,
        ),
        ListingFieldIssue.permissionDenied,
      );
    },
  );

  test('iOS gallery reads the codec path list', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(listingImageChannel, (call) async {
          expect(call.method, 'pickGallery');
          expect(call.arguments, {'limit': 2});
          return <Object?>['/tmp/photo.heic', ''];
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(listingImageChannel, null);
      debugDefaultTargetPlatformOverride = null;
    });

    final files = await pickListingGallery(picker: ImagePicker(), limit: 2);

    expect(files.map((file) => file.path), ['/tmp/photo.heic']);
  });

  test('a cancelled iOS gallery returns no photos', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(listingImageChannel, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(listingImageChannel, null);
      debugDefaultTargetPlatformOverride = null;
    });

    final files = await pickListingGallery(picker: ImagePicker(), limit: 10);

    expect(files, isEmpty);
  });

  test('iOS gallery keeps the selected photo order', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          listingImageChannel,
          (call) async => <Object?>[
            '/tmp/one.heic',
            '/tmp/two.jpg',
            '/tmp/three.png',
          ],
        );
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(listingImageChannel, null);
      debugDefaultTargetPlatformOverride = null;
    });

    final files = await pickListingGallery(picker: ImagePicker(), limit: 10);

    expect(files.map((file) => file.path), [
      '/tmp/one.heic',
      '/tmp/two.jpg',
      '/tmp/three.png',
    ]);
  });
}
