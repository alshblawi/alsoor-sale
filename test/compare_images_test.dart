import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/application/compare_tray.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('comparison shows each listing photo or a placeholder', (
    tester,
  ) async {
    final tray = CompareTray()
      ..toggle(_ad('a', image: 'https://cdn.test/a.jpg'))
      ..toggle(_ad('b'));
    await pumpApp(
      tester,
      compareTray: tray,
      initialLocation: AppRoutes.compare,
      preferences: const {'app.locale': 'en'},
    );

    final photo = tester.widget<Image>(find.byKey(const Key('compare-photo-a')));
    final provider = photo.image;
    final network = provider is ResizeImage ? provider.imageProvider : provider;
    expect(network, isA<NetworkImage>());
    expect((network as NetworkImage).url, 'https://cdn.test/a.jpg');
    expect(find.byKey(const Key('compare-image-missing-b')), findsOneWidget);
    expect(find.text('Lamp A'), findsOneWidget);
    expect(find.text('Lamp B'), findsOneWidget);
    expect(find.text('Kuwait'), findsWidgets);
  });
}

Ad _ad(String id, {String? image}) {
  return Ad(
    id: id,
    title: id == 'a' ? 'Lamp A' : 'Lamp B',
    price: 10,
    currency: 'KWD',
    cityEn: 'Kuwait',
    cityAr: 'الكويت',
    category: AdCategory.furniture,
    createdAt: DateTime.utc(2026),
    imageUrls: [?image],
  );
}
