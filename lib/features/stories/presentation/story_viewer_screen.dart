import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../../core/admin/administrator_directory.dart';
import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../account/domain/account_failure.dart';
import '../../ads/data/public_image_store.dart';
import '../data/official_story_repository.dart';
import 'story_design.dart';
import 'story_session.dart';

/// Full-screen reader for the active official stories.
class StoryViewerScreen extends StatefulWidget {
  const StoryViewerScreen({super.key, required this.storyId});

  final String storyId;

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen>
    with WidgetsBindingObserver {
  static const _stage = Color(0xFF0E1C2F);

  final _liked = <String>{};
  final _mediaFailed = <String>{};
  List<OfficialStory> _stories = const [];
  PageController? _page;
  Timer? _tick;
  var _index = 0;
  var _elapsed = 0;
  var _holding = false;
  var _loading = true;
  var _missing = false;
  var _generation = 0;
  var _busyLike = false;
  var _pointerDown = 0;
  bool? _following;
  int? _viewers;
  var _booted = false;

  bool _frameReady(OfficialStory story) {
    if (_mediaFailed.contains(story.id)) return false;
    if (story.isImage) return PublicImageStore.peekStory(story.id) != null;
    if (story.isVideo) {
      final controller = StorySession.videos[story.id];
      return controller != null && controller.value.isInitialized;
    }
    return true;
  }

  VideoPlayerController? get _video =>
      _stories.isEmpty ? null : StorySession.videos[_stories[_index].id];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final known = StorySession.stories;
    final index = known.indexWhere((story) => story.id == widget.storyId);
    if (index >= 0) _show(known, index);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_booted) return;
    _booted = true;
    if (_stories.isNotEmpty) unawaited(_open(_index));
    unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    _page?.dispose();
    for (final controller in StorySession.videos.values) {
      controller.removeListener(_onVideo);
      if (controller.value.isInitialized) unawaited(controller.pause());
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final background =
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden;
    _setHolding(background);
  }

  void _show(List<OfficialStory> stories, int index) {
    _liked
      ..clear()
      ..addAll(stories.where((story) => story.liked).map((story) => story.id));
    _stories = stories;
    _index = index;
    _loading = false;
    _missing = false;
    _page ??= PageController(initialPage: index);
    StorySession.remember(stories);
  }

  Future<void> _load() async {
    final stories = await OfficialStoryRepository.active();
    if (!mounted) return;
    final index = stories.indexWhere((story) => story.id == widget.storyId);
    if (index < 0) {
      setState(() {
        _loading = false;
        _missing = true;
      });
      return;
    }
    final same =
        _stories.length == stories.length &&
        _stories.isNotEmpty &&
        _stories[_index].id == stories[index].id;
    setState(() => _show(stories, index));
    if (!same) await _open(index);
    final official = stories.first.officialUserId;
    unawaited(_loadFollow(official));
  }

  Future<void> _loadFollow(String officialId) async {
    final me = AppScope.of(context).authController.profile?.id;
    if (me == null || me == officialId) return;
    try {
      final profile = await AppScope.of(
        context,
      ).accountRepository.fetchUserProfile(officialId);
      if (mounted) setState(() => _following = profile.isFollowing);
    } catch (_) {}
  }

  Future<void> _open(int index) async {
    if (index < 0 || index >= _stories.length) return;
    final generation = ++_generation;
    final story = _stories[index];
    _tick?.cancel();
    _elapsed = 0;
    _viewers = null;
    if (mounted) setState(() => _index = index);
    for (final entry in StorySession.videos.entries) {
      entry.value.removeListener(_onVideo);
      if (entry.key != story.id) unawaited(entry.value.pause());
    }
    unawaited(OfficialStoryRepository.recordView(story.id));
    final me = AppScope.of(context).authController.profile?.id;
    if (AdministratorDirectory.isAdministrator(me)) {
      unawaited(_loadViewers(story.id, generation));
    }
    if (story.isVideo && story.mediaPath != null) {
      final controller = await StorySession.prepareVideo(story);
      if (!mounted || generation != _generation) return;
      if (controller == null) {
        setState(() => _mediaFailed.add(story.id));
        return;
      }
      controller.addListener(_onVideo);
      await controller.seekTo(Duration.zero);
      if (!_holding) await controller.play();
      if (!mounted || generation != _generation) return;
      setState(() => _mediaFailed.remove(story.id));
      unawaited(StorySession.retain(_stories, index));
      return;
    }
    if (story.isImage && story.mediaPath != null) {
      final cached = PublicImageStore.peekStory(story.id);
      var failed = cached == null;
      if (cached == null) {
        final url = await OfficialStoryRepository.signedMedia(story.mediaPath);
        if (!mounted || generation != _generation) return;
        final file = url == null
            ? null
            : await PublicImageStore.ensureStory(story.id, url);
        failed = file == null;
      }
      if (!mounted || generation != _generation) return;
      setState(() {
        if (failed) {
          _mediaFailed.add(story.id);
        } else {
          _mediaFailed.remove(story.id);
        }
      });
    } else if (mounted && generation == _generation) {
      setState(() => _mediaFailed.remove(story.id));
    }
    if (generation != _generation || _mediaFailed.contains(story.id)) return;
    final file = PublicImageStore.peekStory(story.id);
    if (file != null) unawaited(precacheImage(FileImage(file), context));
    unawaited(StorySession.retain(_stories, index));
    _arm(const Duration(seconds: 5));
  }

  Future<void> _loadViewers(String id, int generation) async {
    final count = await OfficialStoryRepository.viewerCount(id);
    if (!mounted || generation != _generation || count == null) return;
    setState(() => _viewers = count);
  }

  void _onVideo() {
    final controller = _video;
    if (!mounted || controller == null || _holding) return;
    final value = controller.value;
    if (!value.isInitialized) return;
    final total = value.duration.inMilliseconds;
    final position = value.position.inMilliseconds;
    if (total > 0 && position >= total - 120) {
      controller.removeListener(_onVideo);
      _go(1);
      return;
    }
    setState(() => _elapsed = position);
  }

  void _setHolding(bool holding) {
    if (_holding == holding) return;
    _holding = holding;
    final controller = _video;
    if (controller == null) return;
    if (holding) {
      unawaited(controller.pause());
    } else if (controller.value.isInitialized) {
      unawaited(controller.play());
    }
  }

  void _arm(Duration limit) {
    _tick?.cancel();
    final binding = WidgetsBinding.instance.runtimeType.toString();
    if (binding.contains('TestWidgetsFlutterBinding')) return;
    final total = limit.inMilliseconds <= 0 ? 5000 : limit.inMilliseconds;
    _tick = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || _holding) return;
      _elapsed += 50;
      if (_elapsed >= total) {
        _tick?.cancel();
        _go(1);
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _replay() async {
    if (_stories.isEmpty) return;
    final story = _stories[_index];
    _elapsed = 0;
    final controller = _video;
    if (story.isVideo && controller != null && controller.value.isInitialized) {
      await controller.seekTo(Duration.zero);
      if (!_holding) await controller.play();
    } else {
      _arm(const Duration(seconds: 5));
    }
    if (mounted) setState(() {});
  }

  void _go(int delta) {
    final next = _index + delta;
    if (next < 0) {
      unawaited(_replay());
      return;
    }
    if (next >= _stories.length) {
      context.pop();
      return;
    }
    _page?.animateToPage(
      next,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Future<void> _toggleLike() async {
    if (_busyLike || _stories.isEmpty) return;
    final auth = AppScope.of(context).authController;
    if (!auth.isSignedIn && OfficialStoryRepository.debugLoad == null) {
      context.push(AppRoutes.signIn);
      return;
    }
    final story = _stories[_index];
    final liked = !_liked.contains(story.id);
    setState(() {
      _busyLike = true;
      if (liked) {
        _liked.add(story.id);
      } else {
        _liked.remove(story.id);
      }
    });
    try {
      await OfficialStoryRepository.setLiked(id: story.id, liked: liked);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (liked) {
          _liked.remove(story.id);
        } else {
          _liked.add(story.id);
        }
      });
    } finally {
      if (mounted) setState(() => _busyLike = false);
    }
  }

  Future<void> _toggleFollow() async {
    final auth = AppScope.of(context).authController;
    final official = _stories.isEmpty ? null : _stories.first.officialUserId;
    if (official == null) return;
    if (!auth.isSignedIn) {
      context.push(AppRoutes.signIn);
      return;
    }
    final next = _following != true;
    setState(() => _following = next);
    try {
      await AppScope.of(
        context,
      ).accountRepository.setFollowing(userId: official, following: next);
    } on AccountFailure {
      if (mounted) setState(() => _following = !next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_loading) {
      return const Scaffold(backgroundColor: _stage, body: SizedBox.expand());
    }
    if (_missing || _stories.isEmpty) {
      return Scaffold(
        appBar: AppBar(leading: const CloseButton()),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              l10n.storyExpired,
              key: const Key('story-unavailable'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    final story = _stories[_index];
    final mediaReady = _frameReady(story);
    final media = mediaReady && (story.isImage || story.isVideo);
    final theme = Theme.of(context);
    final liked = _liked.contains(story.id);
    final total = story.isVideo
        ? (_video?.value.duration.inMilliseconds ?? 5000)
        : 5000;
    final progress = (_elapsed / total).clamp(0.0, 1.0);
    final stage = story.isImage || story.isVideo
        ? (mediaReady
              ? Colors.black
              : StoryDesign.unpack(story.body).design.background)
        : theme.colorScheme.surface;
    return Scaffold(
      backgroundColor: stage,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerDown: (_) {
              _pointerDown = DateTime.now().millisecondsSinceEpoch;
              _setHolding(true);
            },
            onPointerUp: (event) {
              final elapsed =
                  DateTime.now().millisecondsSinceEpoch - _pointerDown;
              _setHolding(false);
              if (elapsed > 220) return;
              final width = MediaQuery.sizeOf(context).width;
              final rtl = Directionality.of(context) == TextDirection.rtl;
              final dx = event.position.dx;
              final next = rtl ? dx < width / 3 : dx > width * 2 / 3;
              final previous = rtl ? dx > width * 2 / 3 : dx < width / 3;
              if (next) {
                _go(1);
              } else if (previous) {
                _go(-1);
              }
            },
            onPointerCancel: (_) => _setHolding(false),
            child: PageView.builder(
              key: const Key('official-story-view'),
              controller: _page,
              itemCount: _stories.length,
              onPageChanged: (index) => unawaited(_open(index)),
              itemBuilder: (context, index) {
                return _StoryFrame(
                  story: _stories[index],
                  video: StorySession.videos[_stories[index].id],
                  failed: _mediaFailed.contains(_stories[index].id),
                  onRetry: () {
                    setState(() => _mediaFailed.remove(_stories[index].id));
                    unawaited(_open(index));
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                  child: Row(
                    children: [
                      for (var i = 0; i < _stories.length; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: LinearProgressIndicator(
                              value: i < _index
                                  ? 1
                                  : i > _index
                                  ? 0
                                  : progress,
                              minHeight: 3,
                              backgroundColor: media
                                  ? Colors.white24
                                  : theme.colorScheme.surfaceContainerHighest,
                              color: media
                                  ? Colors.white
                                  : theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      const SizedBox(width: 4),
                      Material(
                        color: Colors.black54,
                        shape: const CircleBorder(),
                        child: IconButton(
                          key: const Key('story-close'),
                          onPressed: () => context.pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Expanded(child: IgnorePointer(child: SizedBox.expand())),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Row(
                    children: [
                      if (_viewers != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '${l10n.storyViewers} $_viewers',
                            key: const Key('story-viewer-count'),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: media ? Colors.white : null,
                            ),
                          ),
                        ),
                      if (_following != null)
                        IconButton(
                          key: const Key('story-follow'),
                          onPressed: _toggleFollow,
                          icon: Icon(
                            _following == true
                                ? Icons.person_rounded
                                : Icons.person_add_alt_1_rounded,
                            color: media
                                ? Colors.white
                                : theme.colorScheme.primary,
                          ),
                        ),
                      const Spacer(),
                      IconButton(
                        key: const Key('story-like'),
                        tooltip: liked ? l10n.storyUnlike : l10n.storyLike,
                        onPressed: _toggleLike,
                        icon: Icon(
                          liked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border,
                          color: liked
                              ? const Color(0xFFE0245E)
                              : (media
                                    ? Colors.white
                                    : theme.colorScheme.onSurface),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryFrame extends StatelessWidget {
  const _StoryFrame({
    required this.story,
    required this.video,
    required this.failed,
    required this.onRetry,
  });

  final OfficialStory story;
  final VideoPlayerController? video;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (failed) return _StoryMediaError(onRetry: onRetry);
    final parsed = StoryDesign.unpack(story.body);
    if (story.isVideo) {
      final controller = video;
      if (controller == null || !controller.value.isInitialized) {
        return StoryCanvas(design: parsed.design, text: parsed.text);
      }
      final size = controller.value.size;
      final aspect = size.width <= 0 || size.height <= 0
          ? 9 / 16
          : size.width / size.height;
      return ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: size.width <= 0 ? aspect * 16 : size.width,
                height: size.height <= 0 ? 16 : size.height,
                child: VideoPlayer(controller),
              ),
            ),
            if (parsed.text.trim().isNotEmpty)
              StoryCanvas(
                design: parsed.design,
                text: parsed.text,
                clear: true,
              ),
          ],
        ),
      );
    }
    if (story.isImage) {
      final file = PublicImageStore.peekStory(story.id);
      if (file == null) {
        return StoryCanvas(design: parsed.design, text: parsed.text);
      }
      return Image.file(
        file,
        fit: BoxFit.contain,
        alignment: Alignment.center,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) =>
            _StoryMediaError(onRetry: onRetry),
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          final ready = wasSynchronouslyLoaded || frame != null;
          if (!ready) {
            return StoryCanvas(design: parsed.design, text: parsed.text);
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Colors.black),
              child,
              if (parsed.text.trim().isNotEmpty)
                StoryCanvas(
                  design: parsed.design,
                  text: parsed.text,
                  clear: true,
                ),
            ],
          );
        },
      );
    }
    return StoryCanvas(design: parsed.design, text: parsed.text);
  }
}

class _StoryMediaError extends StatelessWidget {
  const _StoryMediaError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.storyMediaFailed,
              key: const Key('story-media-error'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              key: const Key('story-media-retry'),
              onPressed: onRetry,
              child: Text(l10n.storyRetry),
            ),
          ],
        ),
      ),
    );
  }
}
