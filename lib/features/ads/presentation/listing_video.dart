import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';

/// One streaming controller shared by the slider and the fullscreen viewer.
///
/// The file is not downloaded before playback, and nothing is opened until
/// the seller or buyer presses play.
class ListingVideoSession extends ChangeNotifier {
  VideoPlayerController? controller;
  var busy = false;
  var failed = false;
  String? errorText;
  var muted = false;
  String? _url;
  var _ticket = 0;
  var _playRequested = false;

  bool get ready => controller?.value.isInitialized ?? false;

  Future<void> open(String url) async {
    final current = controller;
    if (current != null &&
        _url == url &&
        current.value.isInitialized &&
        !current.value.hasError) {
      _playRequested = true;
      if (!current.value.isPlaying) await current.play();
      notifyListeners();
      return;
    }
    if (busy && _url == url) {
      _playRequested = true;
      return;
    }
    final ticket = ++_ticket;
    _playRequested = true;
    _url = url;
    busy = true;
    failed = false;
    errorText = null;
    controller = null;
    notifyListeners();
    await current?.pause();
    await current?.dispose();
    if (ticket != _ticket) return;
    final created = VideoPlayerController.networkUrl(
      Uri.parse(url),
      formatHint: _formatHint(url),
      httpHeaders: const {'Accept': 'video/mp4,video/quicktime,*/*'},
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    try {
      await created.initialize();
      if (ticket != _ticket) {
        await created.dispose();
        return;
      }
      if (created.value.hasError) {
        throw StateError(created.value.errorDescription ?? 'video');
      }
      await created.setLooping(false);
      await created.setVolume(muted ? 0 : 1);
      controller = created;
      busy = false;
      notifyListeners();
      if (_playRequested && ticket == _ticket) await created.play();
    } catch (error) {
      if (kDebugMode) debugPrint('forsale video: $error');
      await created.dispose();
      if (ticket != _ticket) return;
      controller = null;
      busy = false;
      failed = true;
      errorText = error.toString();
      notifyListeners();
    }
  }

  /// Drops the decoded controller when the video page leaves the screen.
  Future<void> release() async {
    _ticket++;
    _playRequested = false;
    final current = controller;
    controller = null;
    _url = null;
    busy = false;
    if (current == null) return;
    await current.pause();
    await current.dispose();
    notifyListeners();
  }

  Future<void> pause() async {
    _playRequested = false;
    final current = controller;
    if (current == null || !current.value.isPlaying) return;
    await current.pause();
    notifyListeners();
  }

  Future<void> togglePlay(String url) async {
    final current = controller;
    if (current == null || !current.value.isInitialized || _url != url) {
      await open(url);
      return;
    }
    if (current.value.isPlaying) {
      await current.pause();
    } else {
      await current.play();
    }
    notifyListeners();
  }

  Future<void> toggleMute() async {
    final current = controller;
    if (current == null) return;
    muted = !muted;
    await current.setVolume(muted ? 0 : 1);
    notifyListeners();
  }

  /// Keeps the current mute choice after a new clip opens.
  Future<void> applyMute() async {
    final current = controller;
    if (current == null) return;
    await current.setVolume(muted ? 0 : 1);
  }

  Future<void> seek(Duration position) async {
    final current = controller;
    if (current == null) return;
    await current.seekTo(position);
  }

  @override
  void dispose() {
    _ticket++;
    _playRequested = false;
    final current = controller;
    controller = null;
    current?.dispose();
    super.dispose();
  }
}

/// Plays [url] through [session]. The widget does not own the controller.
class ListingVideoPlayer extends StatelessWidget {
  const ListingVideoPlayer({
    super.key,
    required this.url,
    required this.session,
    this.active = true,
    this.showSurface = true,
    this.allowFullscreen = true,
    this.fullscreen = false,
    this.onFullscreen,
  });

  final String url;
  final ListingVideoSession session;
  final bool active;
  final bool showSurface;
  final bool allowFullscreen;
  final bool fullscreen;
  final VoidCallback? onFullscreen;

  @override
  Widget build(BuildContext context) {
    return _VideoHost(
      url: url,
      session: session,
      active: active,
      showSurface: showSurface,
      allowFullscreen: allowFullscreen,
      fullscreen: fullscreen,
      onFullscreen: onFullscreen,
    );
  }
}

class _VideoHost extends StatefulWidget {
  const _VideoHost({
    required this.url,
    required this.session,
    required this.active,
    required this.showSurface,
    required this.allowFullscreen,
    required this.fullscreen,
    required this.onFullscreen,
  });

  final String url;
  final ListingVideoSession session;
  final bool active;
  final bool showSurface;
  final bool allowFullscreen;
  final bool fullscreen;
  final VoidCallback? onFullscreen;

  @override
  State<_VideoHost> createState() => _VideoHostState();
}

class _VideoHostState extends State<_VideoHost> {
  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSession);
  }

  @override
  void didUpdateWidget(_VideoHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_onSession);
      widget.session.addListener(_onSession);
    }
    if (oldWidget.active && !widget.active && widget.onFullscreen == null) {
      widget.session.pause();
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSession);
    super.dispose();
  }

  void _onSession() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = widget.session;
    final controller = session.controller;
    final ready = widget.showSurface && session.ready && controller != null;
    final frame = Stack(
      alignment: Alignment.center,
      fit: widget.fullscreen ? StackFit.expand : StackFit.loose,
      children: [
        if (ready)
          widget.fullscreen
              ? FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: controller.value.size.width == 0
                        ? 16
                        : controller.value.size.width,
                    height: controller.value.size.height == 0
                        ? 9
                        : controller.value.size.height,
                    child: VideoPlayer(controller),
                  ),
                )
              : VideoPlayer(controller),
        if (ready && widget.onFullscreen != null)
          Positioned.fill(
            child: GestureDetector(
              onTap: widget.onFullscreen,
              behavior: HitTestBehavior.opaque,
            ),
          ),
        if (session.busy) const CircularProgressIndicator(color: Colors.white),
        if (session.failed)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.addAdVideoUnavailable,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
                if (session.errorText != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    session.errorText!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
                TextButton(
                  onPressed: () => session.open(widget.url),
                  child: Text(l10n.listingVideoRetry),
                ),
              ],
            ),
          ),
        if (ready)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: _Controls(
                controller: controller,
                muted: session.muted,
                allowFullscreen: widget.allowFullscreen,
                onPlay: widget.fullscreen || widget.onFullscreen == null
                    ? () => session.togglePlay(widget.url)
                    : widget.onFullscreen!,
                onMute: session.toggleMute,
                onFullscreen: widget.onFullscreen,
              ),
            ),
          )
        else if (!session.busy && !session.failed)
          IconButton(
            tooltip: l10n.listingPlayVideo,
            onPressed: widget.onFullscreen ?? () => session.open(widget.url),
            icon: const Icon(
              Icons.play_circle_fill_rounded,
              color: Colors.white,
              size: 64,
            ),
          ),
      ],
    );
    final sized = widget.fullscreen
        ? SizedBox.expand(child: frame)
        : AspectRatio(
            aspectRatio: ready && controller.value.aspectRatio > 0
                ? controller.value.aspectRatio
                : 16 / 9,
            child: frame,
          );
    return ClipRRect(
      borderRadius: widget.fullscreen ? BorderRadius.zero : AppRadii.lgAll,
      child: ColoredBox(color: Colors.black, child: sized),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.controller,
    required this.muted,
    required this.allowFullscreen,
    required this.onPlay,
    required this.onMute,
    required this.onFullscreen,
  });

  final VideoPlayerController controller;
  final bool muted;
  final bool allowFullscreen;
  final VoidCallback onPlay;
  final VoidCallback onMute;
  final VoidCallback? onFullscreen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final duration = value.duration;
        final position = value.position > duration ? duration : value.position;
        final total = duration.inMilliseconds;
        final progress = total == 0 ? 0.0 : position.inMilliseconds / total;
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Color(0xCC000000), Color(0x00000000)],
            ),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: value.isPlaying
                    ? l10n.listingPauseVideo
                    : l10n.listingPlayVideo,
                onPressed: onPlay,
                icon: Icon(
                  value.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: Colors.white,
                ),
              ),
              Expanded(
                child: Slider(
                  value: progress.clamp(0, 1).toDouble(),
                  onChanged: total == 0
                      ? null
                      : (next) {
                          controller.seekTo(
                            Duration(milliseconds: (next * total).round()),
                          );
                        },
                ),
              ),
              IconButton(
                tooltip: muted ? l10n.listingUnmute : l10n.listingMute,
                onPressed: onMute,
                icon: Icon(
                  muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  color: Colors.white,
                ),
              ),
              if (allowFullscreen && onFullscreen != null)
                IconButton(
                  tooltip: l10n.listingFullscreen,
                  onPressed: onFullscreen,
                  icon: const Icon(
                    Icons.fullscreen_rounded,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

VideoFormat? _formatHint(String url) {
  final path = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
  if (path.endsWith('.m3u8')) return VideoFormat.hls;
  if (path.endsWith('.mpd')) return VideoFormat.dash;
  return null;
}
