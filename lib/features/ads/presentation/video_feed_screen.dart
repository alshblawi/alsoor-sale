import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../data/supabase_ads_repository.dart';
import '../domain/ad.dart';
import 'listing_contact_section.dart';
import 'listing_photo_viewer.dart';
import 'listing_price_label.dart';
import 'listing_video.dart';

/// Vertical feed of listing videos. One controller plays the visible clip.
class VideoFeedScreen extends StatefulWidget {
  const VideoFeedScreen({super.key});

  @override
  State<VideoFeedScreen> createState() => _VideoFeedScreenState();
}

class _VideoFeedScreenState extends State<VideoFeedScreen> {
  final _session = ListingVideoSession();
  final _ads = <Ad>[];
  var _index = 0;
  var _loading = false;
  DateTime? _nextBefore;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    final repository = AppScope.of(context).adsRepository;
    if (repository is! SupabaseAdsRepository) return;
    _loading = true;
    try {
      final page = await repository.fetchVideoFeed(before: _nextBefore);
      if (!mounted) return;
      setState(() {
        _ads.addAll(page.ads);
        _nextBefore = page.nextBefore;
      });
      if (_ads.isNotEmpty && _session.controller == null) {
        await _play(_ads.first);
      }
    } finally {
      _loading = false;
    }
  }

  Future<void> _play(Ad ad) async {
    final url = ad.videoUrl;
    if (url == null) return;
    await _session.open(url);
    await _session.applyMute();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(l10n.videoFeed, textAlign: TextAlign.center),
      ),
      body: _ads.isEmpty
          ? Center(
              child: EmptyState(
                icon: Icons.play_circle_outline,
                title: l10n.videoFeed,
                message: l10n.videoEmpty,
              ),
            )
          : PageView.builder(
              scrollDirection: Axis.vertical,
              itemCount: _ads.length,
              onPageChanged: (index) async {
                final previous = _index;
                _index = index;
                if (previous != index) {
                  await _session.release();
                  await _play(_ads[index]);
                }
                if (index >= _ads.length - 2) _load();
              },
              itemBuilder: (context, index) {
                final ad = _ads[index];
                final active = index == _index;
                return _Clip(ad: ad, session: _session, active: active);
              },
            ),
    );
  }
}

class _Clip extends StatelessWidget {
  const _Clip({required this.ad, required this.session, required this.active});

  final Ad ad;
  final ListingVideoSession session;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final price = listingPriceLabel(l10n, ad);
    final seller = ad.companyNameFor(language).isNotEmpty
        ? ad.companyNameFor(language)
        : ad.sellerName;
    final url = ad.videoUrl;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (url != null && active)
          ListenableBuilder(
            listenable: session,
            builder: (context, _) {
              final controller = session.controller;
              if (controller == null || !session.ready) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                );
              }
              final size = controller.value.size;
              return FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: size.width == 0 ? 9 : size.width,
                  height: size.height == 0 ? 16 : size.height,
                  child: VideoPlayer(controller),
                ),
              );
            },
          )
        else if (ad.imageUrl != null)
          NetworkListingImage(
            url: ad.imageUrl!,
            fit: BoxFit.cover,
            deferFallback: true,
            fallback: ColoredBox(
              color: Colors.black,
              child: Center(
                child: Text(
                  ad.category.emoji,
                  style: const TextStyle(fontSize: 48),
                ),
              ),
            ),
          )
        else
          ColoredBox(
            color: Colors.black,
            child: Center(
              child: Text(
                ad.category.emoji,
                style: const TextStyle(fontSize: 48),
              ),
            ),
          ),
        Positioned(
          left: AppSpacing.md,
          right: AppSpacing.md,
          bottom: AppSpacing.lg,
          child: Material(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    ad.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(price, style: const TextStyle(color: Colors.white)),
                  if (seller.isNotEmpty)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            seller,
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      TextButton(
                        onPressed: () =>
                            context.push(AppRoutes.listingPath(ad.id)),
                        child: Text(l10n.videoDetails),
                      ),
                      if (active)
                        TextButton(
                          onPressed: () => session.togglePlay(url ?? ''),
                          child: Text(l10n.videoPlay),
                        ),
                      if (active)
                        TextButton(
                          onPressed: session.toggleMute,
                          child: Text(l10n.videoMute),
                        ),
                    ],
                  ),
                  ListingContactSection(ad: ad),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
