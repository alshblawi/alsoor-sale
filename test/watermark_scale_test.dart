import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/application/watermark_scale.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WatermarkScale.instance.debugReset();
  });

  test('the watermark size survives a new preferences load', () async {
    final first = await SharedPreferences.getInstance();
    await WatermarkScale.instance.choose(
      WatermarkScale.large,
      preferences: first,
    );
    expect(WatermarkScale.instance.scale, WatermarkScale.large);

    WatermarkScale.instance.debugReset();
    final second = await SharedPreferences.getInstance();
    await WatermarkScale.instance.restore(second);
    expect(WatermarkScale.instance.scale, WatermarkScale.large);
    expect(second.getDouble(WatermarkScale.preferenceKey), WatermarkScale.large);
  });
}
