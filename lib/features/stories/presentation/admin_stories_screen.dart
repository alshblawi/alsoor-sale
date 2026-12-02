import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/presentation/menu_page.dart';
import '../../add_ad/presentation/video_duration.dart';
import '../../add_ad/presentation/video_limit_alert.dart';
import '../data/official_story_repository.dart';
import 'story_design.dart';

/// Administrators publish and remove official ALSOOR stories here.
class AdminStoriesScreen extends StatefulWidget {
  const AdminStoriesScreen({super.key});

  @override
  State<AdminStoriesScreen> createState() => _AdminStoriesScreenState();
}

class _AdminStoriesScreenState extends State<AdminStoriesScreen> {
  final _text = TextEditingController();
  final _picker = ImagePicker();
  List<OfficialStory> _stories = const [];
  XFile? _file;
  var _design = StoryDesign.standard;
  var _video = false;
  var _loading = true;
  var _busy = false;
  StoryProblem? _problem;

  @override
  void initState() {
    super.initState();
    _text.addListener(() {
      if (mounted) setState(() {});
    });
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final stories = await OfficialStoryRepository.active();
    if (!mounted) return;
    setState(() {
      _stories = stories;
      _loading = false;
    });
  }

  Future<void> _pick(bool video) async {
    final file = video
        ? await _picker.pickVideo(
            source: ImageSource.gallery,
            maxDuration: OfficialStoryRepository.maxVideo,
          )
        : await _picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
            maxWidth: 1440,
          );
    if (!mounted || file == null) return;
    if (video) {
      final duration = await videoDurationSeconds(file.path);
      if (!mounted) return;
      if (duration == null ||
          duration <= 0 ||
          duration > OfficialStoryRepository.maxVideo.inSeconds) {
        setState(() {
          _file = null;
          _video = false;
          _problem = duration == null
              ? StoryProblem.unavailable
              : StoryProblem.tooLong;
        });
        if (duration != null) await showVideoTooLongAlert(context);
        return;
      }
    }
    setState(() {
      _file = file;
      _video = video;
      _problem = null;
    });
  }

  Future<void> _publish() async {
    if (_busy) return;
    final file = _file;
    final kind = file == null ? 'text' : (_video ? 'video' : 'image');
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await OfficialStoryRepository.publish(
        kind: kind,
        body: _design.pack(_text.text),
        filePath: file?.path,
        mime: file == null ? null : _mime(file, video: _video),
      );
      if (!mounted) return;
      _text.clear();
      setState(() {
        _file = null;
        _video = false;
        _design = StoryDesign.standard;
      });
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.storySaved)));
    } on StoryProblemException catch (error) {
      if (!mounted) return;
      setState(() {
        _problem = error.problem;
        if (error.problem == StoryProblem.tooLong) {
          _file = null;
          _video = false;
        }
      });
      if (error.problem == StoryProblem.tooLong) {
        await showVideoTooLongAlert(context);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(OfficialStory story) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.storyDelete),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.authCancel),
          ),
          TextButton(
            key: const Key('confirm-delete-story'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.storyDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await OfficialStoryRepository.delete(story.id);
      await _load();
    } on StoryProblemException catch (error) {
      if (mounted) setState(() => _problem = error.problem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final file = _file;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xxl,
      ),
      children: [
        TextField(
          key: const Key('story-text'),
          controller: _text,
          minLines: 2,
          maxLines: 5,
          maxLength: 500,
          decoration: InputDecoration(hintText: l10n.storyTextHint),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            OutlinedButton.icon(
              key: const Key('story-pick-photo'),
              onPressed: _busy ? null : () => _pick(false),
              icon: const Icon(Icons.photo_outlined),
              label: Text(l10n.storyPhoto),
            ),
            const SizedBox(width: AppSpacing.sm),
            OutlinedButton.icon(
              key: const Key('story-pick-video'),
              onPressed: _busy ? null : () => _pick(true),
              icon: const Icon(Icons.videocam_outlined),
              label: Text(l10n.storyVideo),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _DesignBar(
          design: _design,
          onChanged: (design) => setState(() => _design = design),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          key: const Key('story-preview'),
          height: 280,
          child: ClipRRect(
            borderRadius: AppRadii.mdAll,
            child: StoryCanvas(
              design: _design,
              text: _text.text.trim().isEmpty ? ' ' : _text.text.trim(),
              media: file != null && !_video
                  ? Image.file(File(file.path), fit: BoxFit.contain)
                  : null,
              onMove: (offset) => setState(
                () => _design = StoryDesign(
                  typeface: _design.typeface,
                  size: _design.size,
                  bold: _design.bold,
                  align: _design.align,
                  text: _design.text,
                  background: _design.background,
                  gradient: _design.gradient,
                  highlight: _design.highlight,
                  dx: offset.dx,
                  dy: offset.dy,
                ),
              ),
            ),
          ),
        ),
        if (file != null) ...[
          const SizedBox(height: AppSpacing.sm),
          if (_video)
            ListTile(
              key: const Key('story-video-file'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.play_circle_outline),
              title: Text(
                file.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: IconButton(
                onPressed: () => setState(() => _file = null),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
        ],
        if (_problem != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _message(l10n, _problem!),
            key: const Key('story-error'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm),
            child: LinearProgressIndicator(key: Key('story-upload-progress')),
          ),
        FilledButton(
          key: const Key('story-publish'),
          onPressed: _busy ? null : _publish,
          child: Text(l10n.storyPublish),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_stories.isEmpty)
          Text(l10n.storyEmpty)
        else
          for (final story in _stories)
            ListTile(
              key: Key('official-story-${story.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                StoryDesign.unpack(story.body).text.isEmpty
                    ? _kindLabel(l10n, story.kind)
                    : StoryDesign.unpack(story.body).text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: _ViewerLine(storyId: story.id),
              trailing: IconButton(
                key: Key('delete-story-${story.id}'),
                tooltip: l10n.storyDelete,
                onPressed: () => _delete(story),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
      ],
    );
  }

  String _kindLabel(AppLocalizations l10n, String kind) {
    return switch (kind) {
      'image' => l10n.storyPhoto,
      'video' => l10n.storyVideo,
      _ => l10n.storyTextHint,
    };
  }

  String _message(AppLocalizations l10n, StoryProblem problem) {
    return switch (problem) {
      StoryProblem.tooLarge => l10n.storyTooLarge,
      StoryProblem.tooLong => l10n.storyTooLong,
      StoryProblem.unavailable => l10n.storyUnavailable,
      StoryProblem.unsupported => l10n.storyUnsupported,
      StoryProblem.failed => l10n.storyFailed,
    };
  }

  String _mime(XFile file, {required bool video}) {
    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.mov')) return 'video/quicktime';
    if (name.endsWith('.mp4')) return 'video/mp4';
    return video ? 'video/mp4' : 'image/jpeg';
  }
}

/// Home `+` opens the existing official-story composer. The server still
/// rejects a publish from anyone who is not an administrator.
class StoryComposerPage extends StatefulWidget {
  const StoryComposerPage({super.key});

  @override
  State<StoryComposerPage> createState() => _StoryComposerPageState();
}

class _StoryComposerPageState extends State<StoryComposerPage> {
  Future<bool?>? _role;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _role ??= AppScope.of(context).adminRepository.adminRole();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder<bool?>(
      future: _role,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return MenuPage(
            title: l10n.adminStories,
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data != true) {
          return MenuPage(
            title: l10n.adminStories,
            body: Center(child: Text(l10n.adminDenied)),
          );
        }
        return MenuPage(
          title: l10n.adminStories,
          body: const AdminStoriesScreen(),
        );
      },
    );
  }
}

class _DesignBar extends StatelessWidget {
  const _DesignBar({required this.design, required this.onChanged});

  final StoryDesign design;
  final ValueChanged<StoryDesign> onChanged;

  StoryDesign _next({
    StoryTypeface? typeface,
    double? size,
    bool? bold,
    TextAlign? align,
    Color? text,
    Color? background,
    List<Color>? gradient,
    bool clearGradient = false,
    Color? highlight,
    bool clearHighlight = false,
  }) {
    return StoryDesign(
      typeface: typeface ?? design.typeface,
      size: size ?? design.size,
      bold: bold ?? design.bold,
      align: align ?? design.align,
      text: text ?? design.text,
      background: background ?? design.background,
      gradient: clearGradient ? null : gradient ?? design.gradient,
      highlight: clearHighlight ? null : highlight ?? design.highlight,
      dx: design.dx,
      dy: design.dy,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final face in StoryTypeface.values)
              ChoiceChip(
                key: Key('story-font-${face.name}'),
                label: Text(
                  face.name,
                  style: TextStyle(
                    fontFamily: StoryDesign(typeface: face).family,
                    fontFamilyFallback: const ['Tajawal'],
                  ),
                ),
                selected: design.typeface == face,
                onSelected: (_) => onChanged(_next(typeface: face)),
              ),
          ],
        ),
        Row(
          children: [
            FilterChip(
              key: const Key('story-bold'),
              label: const Text('Bold'),
              selected: design.bold,
              onSelected: (value) => onChanged(_next(bold: value)),
            ),
            const SizedBox(width: 8),
            for (final align in [
              TextAlign.right,
              TextAlign.center,
              TextAlign.left,
            ])
              IconButton(
                key: Key('story-align-${align.name}'),
                onPressed: () => onChanged(_next(align: align)),
                icon: Icon(
                  switch (align) {
                    TextAlign.right => Icons.format_align_right,
                    TextAlign.left => Icons.format_align_left,
                    _ => Icons.format_align_center,
                  },
                  color: design.align == align
                      ? AppColors.controlActive
                      : AppColors.controlInactive,
                ),
              ),
          ],
        ),
        Slider(
          key: const Key('story-size'),
          min: 18,
          max: 64,
          value: design.size,
          onChanged: (value) => onChanged(_next(size: value)),
        ),
        _Swatches(
          prefix: 'background',
          colors: storyPalettes,
          selected: design.background,
          onPick: (color) =>
              onChanged(_next(background: color, clearGradient: true)),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < storyGradients.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    key: Key('story-gradient-$i'),
                    onTap: () => onChanged(_next(gradient: storyGradients[i])),
                    child: Container(
                      width: 42,
                      height: 28,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: LinearGradient(colors: storyGradients[i]),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _Swatches(
          prefix: 'text',
          colors: storyPalettes,
          selected: design.text,
          onPick: (color) => onChanged(_next(text: color)),
        ),
        FilterChip(
          key: const Key('story-highlight'),
          label: const Text('Highlight'),
          selected: design.highlight != null,
          onSelected: (value) => onChanged(
            value
                ? _next(highlight: const Color(0x66000000))
                : _next(clearHighlight: true),
          ),
        ),
      ],
    );
  }
}

class _Swatches extends StatelessWidget {
  const _Swatches({
    required this.prefix,
    required this.colors,
    required this.selected,
    required this.onPick,
  });

  final String prefix;
  final List<Color> colors;
  final Color selected;
  final ValueChanged<Color> onPick;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final color in colors)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                key: Key(
                  'story-swatch-$prefix-${color.toARGB32().toRadixString(16)}',
                ),
                onTap: () => onPick(color),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: selected.toARGB32() == color.toARGB32() ? 3 : 1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ViewerLine extends StatefulWidget {
  const _ViewerLine({required this.storyId});

  final String storyId;

  @override
  State<_ViewerLine> createState() => _ViewerLineState();
}

class _ViewerLineState extends State<_ViewerLine> {
  late final Future<int?> _count = OfficialStoryRepository.viewerCount(
    widget.storyId,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int?>(
      future: _count,
      builder: (context, snapshot) {
        final count = snapshot.data;
        if (count == null) return const SizedBox.shrink();
        return Text(
          '${context.l10n.storyViewers} $count',
          key: Key('story-viewers-${widget.storyId}'),
        );
      },
    );
  }
}
