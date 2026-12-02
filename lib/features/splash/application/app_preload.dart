import 'dart:async';

import '../../account/data/supabase_account_repository.dart';
import '../../ads/data/banner_repository.dart';
import '../../ads/data/public_image_store.dart';
import '../../ads/data/supabase_ads_repository.dart';
import '../../categories/data/category_image_catalog.dart';
import '../../categories/domain/ad_category.dart';
import '../../categories/presentation/category_photos.dart';
import '../../chats/data/supabase_chat_repository.dart';
import '../../home/application/recommended_rotation.dart';
import '../../home/data/home_snapshot.dart';
import '../../listings/data/supabase_listings_repository.dart';
import '../../stories/data/official_story_repository.dart';
import '../../stories/presentation/story_session.dart';
import '../presentation/splash_view.dart';
import 'startup_progress.dart';

/// Starts the home, category, story, and navigation reads while the splash
/// is still on screen. A failed image or optional request never blocks entry.
class AppPreload {
  AppPreload._();

  static const _wait = Duration(seconds: 8);
  static const _imageLimit = 8;

  static Future<void> start({
    required StartupProgress progress,
    required String languageCode,
    required String? countryId,
    required SupabaseAdsRepository? ads,
    required BannerRepository banners,
    required CategoryImageCatalog? categories,
    required SupabaseListingsRepository? listings,
    required SupabaseAccountRepository? account,
    required SupabaseChatRepository? chats,
    required bool signedIn,
  }) async {
    final home = _stage(progress, StartupProgress.home, () async {
      await Future.wait<void>([
        if (ads != null)
          RecommendedRotation.load(
            repository: ads,
            now: DateTime.now(),
            countryId: countryId,
          ).then((_) {}),
        if (banners is SupabaseBannerRepository)
          banners
              .fetchHome(languageCode: languageCode, countryId: countryId)
              .then(HomeSnapshot.rememberBanners),
      ]);
    });
    final categoryStage = _stage(
      progress,
      StartupProgress.categories,
      () async {
        final assets = <String>[
          for (final category in AdCategory.values)
            ?categoryPhotoAsset(category.slug),
        ];
        unawaited(
          Future<void>.delayed(
            const Duration(seconds: 2),
            () => warmAssets(assets),
          ),
        );
        await (categories?.refresh() ?? Future<void>.value());
      },
    );
    final stories = _stage(progress, StartupProgress.stories, _stories);
    final navigation = _stage(progress, StartupProgress.navigation, () async {
      await Future.wait([
        if (listings != null) listings.fetchSearchCategories(),
        if (signedIn && account != null) account.fetchFavorites(),
        if (signedIn && chats != null) chats.listConversations(),
      ]);
    });
    await Future.wait([home, categoryStage, stories, navigation]);
    await _stage(progress, StartupProgress.images, () => _images(progress));
  }

  static Future<void> _stories() async {
    final stories = await OfficialStoryRepository.active();
    StorySession.remember(stories);
    final images = stories.where((story) => story.isImage).take(4);
    await Future.wait([
      for (final story in images)
        () async {
          final url = await OfficialStoryRepository.signedMedia(
            story.mediaPath,
          );
          if (url == null) return;
          await PublicImageStore.ensureStory(story.id, url);
        }(),
    ]);
    final video = stories.indexWhere((story) => story.isVideo);
    if (video >= 0) unawaited(StorySession.prepareVideo(stories[video]));
  }

  static Future<void> _images(StartupProgress progress) async {
    final urls = HomeSnapshot.imageUrls.take(_imageLimit).toList();
    if (urls.isEmpty) return;
    var done = 0;
    await Future.wait([
      for (final url in urls)
        PublicImageStore.ensure(url).whenComplete(() {
          done += 1;
          progress.mark(StartupProgress.images, done / urls.length);
        }),
    ]);
  }

  static Future<void> _stage(
    StartupProgress progress,
    String stage,
    Future<void> Function() work,
  ) async {
    try {
      await work().timeout(_wait);
    } catch (_) {}
    progress.mark(stage);
  }
}
