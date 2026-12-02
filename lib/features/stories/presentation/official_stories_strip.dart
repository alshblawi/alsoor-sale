import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../ads/data/public_image_store.dart';
import '../../auth/application/auth_controller.dart';
import '../data/official_story_repository.dart';

/// The official ALSOOR story circle. It is hidden when nothing is active.
class OfficialStoriesStrip extends StatefulWidget {
  const OfficialStoriesStrip({super.key, this.embedded = false});

  /// Sits in the fortress gap, with no extra space under the circles.
  final bool embedded;

  @override
  State<OfficialStoriesStrip> createState() => _OfficialStoriesStripState();
}

class _OfficialStoriesStripState extends State<OfficialStoriesStrip>
    with WidgetsBindingObserver {
  List<OfficialStory> _stories = const [];
  AuthController? _auth;
  String? _roleUser;
  var _admin = false;
  var _request = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    StoryRefresh.instance.addListener(_load);
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AppScope.of(context).authController;
    if (!identical(_auth, auth)) {
      _auth?.removeListener(_syncRole);
      _auth = auth..addListener(_syncRole);
      _roleUser = null;
    }
    _syncRole();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _auth?.removeListener(_syncRole);
    StoryRefresh.instance.removeListener(_load);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) StoryRefresh.instance.ping();
  }

  Future<void> _syncRole() async {
    final auth = _auth;
    final id = auth != null && auth.isSignedIn ? auth.account?.id : null;
    if (id == _roleUser && (id != null || !_admin)) return;
    _roleUser = id;
    if (id == null) {
      if (mounted && _admin) setState(() => _admin = false);
      return;
    }
    final role = await AppScope.of(context).adminRepository.adminRole();
    if (!mounted || _auth?.account?.id != id) return;
    final admin = role == true;
    if (admin != _admin) setState(() => _admin = admin);
  }

  Future<void> _load() async {
    final request = ++_request;
    final stories = await OfficialStoryRepository.active();
    if (!mounted || request != _request) return;
    await _thumbs(stories, request);
    if (!mounted || request != _request) return;
    setState(() => _stories = stories);
  }

  /// Fetches missing stills together before the circles are painted.
  /// Stories already on screen stay put. Full-size decode waits for the viewer.
  Future<void> _thumbs(List<OfficialStory> stories, int request) async {
    await Future.wait([
      for (final story in stories) _thumb(story, request),
    ]);
  }

  Future<void> _thumb(OfficialStory story, int request) async {
    final path = story.mediaPath;
    if (!story.isImage || path == null || path.isEmpty) return;
    if (PublicImageStore.peekStory(story.id) != null) return;
    final signed = await OfficialStoryRepository.signedMedia(path);
    if (!mounted || request != _request || signed == null) return;
    await PublicImageStore.ensureStory(story.id, signed);
  }

  void _openComposer() => context.push(AppRoutes.storyComposer);

  @override
  Widget build(BuildContext context) {
    final stories = _stories;
    final canCompose = _admin;
    final gap = widget.embedded ? 0.0 : AppSpacing.sm;
    if (stories.isEmpty && !canCompose) return const SizedBox.shrink();
    if (stories.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(bottom: gap),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: _OfficialStoryThumb(
              ringKey: const Key('official-story-ring'),
              showAdd: true,
              onOpen: _openComposer,
              onAdd: _openComposer,
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          height: _OfficialStoryThumb.rowHeight,
          child: SingleChildScrollView(
            key: const Key('official-stories-row'),
            scrollDirection: Axis.horizontal,
            primary: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (canCompose) ...[
                  _OfficialStoryThumb(
                    ringKey: const Key('official-story-add'),
                    onOpen: _openComposer,
                    icon: Icons.add,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                for (var index = 0; index < stories.length; index++) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.sm),
                  _OfficialStoryThumb(
                    key: Key('official-story-${stories[index].id}'),
                    ringKey: index == 0
                        ? const Key('official-story-ring')
                        : null,
                    story: stories[index],
                    file: stories[index].isImage
                        ? PublicImageStore.peekStory(stories[index].id)
                        : null,
                    onOpen: () => context.push(
                      AppRoutes.officialStoryPath(stories[index].id),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One compact official-story circle. The label is always the word Story.
class _OfficialStoryThumb extends StatelessWidget {
  const _OfficialStoryThumb({
    super.key,
    required this.onOpen,
    this.story,
    this.file,
    this.ringKey,
    this.showAdd = false,
    this.onAdd,
    this.icon = Icons.auto_stories_rounded,
  });

  static const diameter = 64.0;
  static const labelGap = 4.0;
  static const labelSize = 12.0;
  static const rowHeight = diameter + labelGap + 18;

  final OfficialStory? story;
  final File? file;
  final Key? ringKey;
  final bool showAdd;
  final VoidCallback onOpen;
  final VoidCallback? onAdd;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unseen = story != null && !story!.seen;
    final labeled = story != null;
    return SizedBox(
      width: diameter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: diameter,
            height: diameter,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: InkWell(
                    key: ringKey ?? Key('official-story-circle-${story!.id}'),
                    customBorder: const CircleBorder(),
                    onTap: onOpen,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: unseen
                            ? const LinearGradient(
                                colors: [AppColors.accent, Color(0xFFC6A15B)],
                              )
                            : null,
                        border: unseen
                            ? null
                            : Border.all(
                                color: theme.colorScheme.outlineVariant,
                              ),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.surface,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: ClipOval(
                            child: file == null
                                ? ColoredBox(
                                    color: AppColors.accent,
                                    child: Icon(
                                      icon,
                                      color: theme.colorScheme.onPrimary,
                                    ),
                                  )
                                : Image.file(
                                    file!,
                                    fit: BoxFit.cover,
                                    cacheWidth:
                                        (diameter *
                                                MediaQuery.devicePixelRatioOf(
                                                  context,
                                                ))
                                            .round(),
                                    filterQuality: FilterQuality.low,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (showAdd)
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: Material(
                      color: theme.colorScheme.primary,
                      shape: const CircleBorder(),
                      elevation: 1,
                      child: InkWell(
                        key: const Key('official-story-add'),
                        customBorder: const CircleBorder(),
                        onTap: onAdd,
                        child: const SizedBox(
                          width: 22,
                          height: 22,
                          child: Icon(Icons.add, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (labeled) ...[
            const SizedBox(height: labelGap),
            SizedBox(
              width: diameter,
              height: 18,
              child: Text(
                'Story',
                textAlign: TextAlign.center,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontSize: labelSize,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
