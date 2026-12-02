import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/cache/recent_value.dart';
import 'package:foursale_pro/features/ads/data/banner_repository.dart';
import 'package:foursale_pro/features/splash/application/app_preload.dart';
import 'package:foursale_pro/features/splash/application/startup_progress.dart';

void main() {
  test('startup percent is the weighted sum of finished stages', () {
    final progress = StartupProgress();
    expect(progress.value, 0);

    progress.mark(StartupProgress.services, 0.5);
    expect(progress.value, closeTo(0.06, 0.0001));

    for (final stage in StartupProgress.weights.keys) {
      progress.mark(stage);
    }
    expect(progress.value, 1);
    expect(progress.isComplete, isTrue);

    progress.mark(StartupProgress.images, 0.2);
    expect(progress.value, 1);
  });

  test('a shared startup read is not requested twice', () async {
    final recent = RecentValue<int>();
    var calls = 0;
    Future<int> load() async {
      calls += 1;
      await Future<void>.delayed(const Duration(milliseconds: 10));
      return 7;
    }

    final first = recent.remember(load);
    final second = recent.remember(load);
    expect(await Future.wait([first, second]), [7, 7]);
    expect(calls, 1);
    expect(await recent.remember(load), 7);
    expect(calls, 1);

    recent.forget();
    expect(await recent.remember(load), 7);
    expect(calls, 2);
  });

  testWidgets('preload finishes without a network connection', (tester) async {
    final progress = StartupProgress()
      ..mark(StartupProgress.services)
      ..mark(StartupProgress.session);
    await tester.runAsync(
      () => AppPreload.start(
        progress: progress,
        languageCode: 'ar',
        countryId: null,
        ads: null,
        banners: const EmptyBannerRepository(),
        categories: null,
        listings: null,
        account: null,
        chats: null,
        signedIn: false,
      ),
    );
    expect(progress.isComplete, isTrue);
    expect(progress.value, 1);
  });
}
