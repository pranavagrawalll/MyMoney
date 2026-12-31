import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// Callback used to lazily construct a [VideoPlayerController] only when the
/// user explicitly taps to open/play an explainer video.
typedef ExplainerVideoControllerFactory =
    VideoPlayerController Function(Uri url);

/// Click-to-open, lazy-loaded 9:16 explainer video block for Suggestions
/// asset-education cards.
///
/// No [VideoPlayerController] is created, initialized, or streamed until the
/// user taps the card to open the player dialog.
class AssetExplainerVideoBlock extends StatelessWidget {
  final String title;
  final String videoUrl;
  final String disclaimer;
  final Color accentColor;
  final ExplainerVideoControllerFactory? controllerFactory;

  const AssetExplainerVideoBlock({
    super.key,
    required this.title,
    required this.videoUrl,
    required this.disclaimer,
    required this.accentColor,
    this.controllerFactory,
  });

  void _openPlayer(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.82),
      builder: (_) => _ExplainerVideoPlayerDialog(
        title: title,
        videoUrl: videoUrl,
        disclaimer: disclaimer,
        accentColor: accentColor,
        controllerFactory: controllerFactory,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.28),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openPlayer(context),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Compact 9:16 poster badge (no video initialized/loaded)
                    Container(
                      width: 45,
                      height: 80,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            accentColor.withValues(alpha: 0.90),
                            accentColor.withValues(alpha: 0.55),
                          ],
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.42),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                                width: 1.2,
                              ),
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          Positioned(
                            bottom: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                '9:16',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Watch $title Explainer',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Quick 9:16 video · Streams on demand when you tap play',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          FilledButton.tonalIcon(
                            onPressed: () => _openPlayer(context),
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              backgroundColor: accentColor.withValues(
                                alpha: 0.14,
                              ),
                              foregroundColor: accentColor,
                            ),
                            icon: const Icon(
                              Icons.play_circle_outline_rounded,
                              size: 17,
                            ),
                            label: const Text('Play video'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  disclaimer,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExplainerVideoPlayerDialog extends StatefulWidget {
  final String title;
  final String videoUrl;
  final String disclaimer;
  final Color accentColor;
  final ExplainerVideoControllerFactory? controllerFactory;

  const _ExplainerVideoPlayerDialog({
    required this.title,
    required this.videoUrl,
    required this.disclaimer,
    required this.accentColor,
    this.controllerFactory,
  });

  @override
  State<_ExplainerVideoPlayerDialog> createState() =>
      _ExplainerVideoPlayerDialogState();
}

class _ExplainerVideoPlayerDialogState
    extends State<_ExplainerVideoPlayerDialog> {
  VideoPlayerController? _controller;
  bool _initializing = true;
  bool _hasError = false;
  String? _errorMessage;
  bool _fullscreen = false;
  double _lastNonZeroVolume = 1.0;
  bool _showVolumeSlider = false;

  bool get _isUnsupportedDesktopPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
  }

  @override
  void initState() {
    super.initState();
    _initController();
  }

  Future<void> _initController() async {
    final uri = Uri.tryParse(widget.videoUrl);
    if (uri == null) {
      setState(() {
        _initializing = false;
        _hasError = true;
        _errorMessage = 'Invalid video URL.';
      });
      return;
    }

    if (widget.controllerFactory == null && _isUnsupportedDesktopPlatform) {
      setState(() {
        _initializing = false;
        _hasError = true;
        _errorMessage =
            'In-app video playback is not available on this desktop platform yet.';
      });
      return;
    }

    setState(() {
      _initializing = true;
      _hasError = false;
      _errorMessage = null;
    });

    final old = _controller;
    _controller = null;
    await old?.dispose();

    VideoPlayerController? controller;
    try {
      controller =
          widget.controllerFactory?.call(uri) ??
          VideoPlayerController.networkUrl(uri);
      _controller = controller;
      controller.addListener(_onControllerUpdate);
      await controller.initialize();
      if (!mounted) {
        controller.removeListener(_onControllerUpdate);
        await controller.dispose();
        return;
      }
      await controller.setLooping(false);
      await controller.play();
      setState(() => _initializing = false);
    } catch (e) {
      controller?.removeListener(_onControllerUpdate);
      await controller?.dispose();
      if (_controller == controller) {
        _controller = null;
      }
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _hasError = true;
        _errorMessage =
            'Unable to play this video here. Check your internet connection and tap Retry.';
      });
    }
  }

  void _onControllerUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      controller.removeListener(_onControllerUpdate);
      controller.dispose();
    }
    super.dispose();
  }

  void _togglePlayPause() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      if (controller.value.position >= controller.value.duration &&
          controller.value.duration > Duration.zero) {
        controller.seekTo(Duration.zero);
      }
      controller.play();
    }
  }

  void _toggleMute() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final current = controller.value.volume;
    if (current > 0) {
      _lastNonZeroVolume = current;
      controller.setVolume(0);
    } else {
      controller.setVolume(_lastNonZeroVolume > 0 ? _lastNonZeroVolume : 1.0);
    }
  }

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 35999);
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final initialized = controller != null && controller.value.isInitialized;
    final duration = initialized ? controller.value.duration : Duration.zero;
    final position = initialized ? controller.value.position : Duration.zero;
    final isPlaying = initialized && controller.value.isPlaying;
    final volume = initialized ? controller.value.volume : 1.0;

    final maxMs = duration.inMilliseconds > 0
        ? duration.inMilliseconds.toDouble()
        : 1.0;
    final valueMs = position.inMilliseconds
        .clamp(0, maxMs.round())
        .toDouble();

    final playerContent = Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0E1111),
        borderRadius: BorderRadius.circular(_fullscreen ? 0 : 20),
        border: _fullscreen
            ? null
            : Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: _fullscreen
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  blurRadius: 32,
                  offset: const Offset(0, 12),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: _fullscreen ? MainAxisSize.max : MainAxisSize.min,
        children: [
          // Top bar: title + fullscreen + close
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 8),
            color: Colors.black.withValues(alpha: 0.55),
            child: Row(
              children: [
                Icon(
                  Icons.smart_display_rounded,
                  color: widget.accentColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${widget.title} · Explainer',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _fullscreen ? 'Exit fullscreen' : 'Fullscreen',
                  visualDensity: VisualDensity.compact,
                  color: Colors.white,
                  onPressed: () => setState(() => _fullscreen = !_fullscreen),
                  icon: Icon(
                    _fullscreen
                        ? Icons.fullscreen_exit_rounded
                        : Icons.fullscreen_rounded,
                  ),
                ),
                IconButton(
                  tooltip: 'Close video',
                  visualDensity: VisualDensity.compact,
                  color: Colors.white,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),

          // 9:16 Video viewport
          Flexible(
            child: Center(
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: Container(
                  color: Colors.black,
                  child: _buildViewport(controller, initialized, isPlaying),
                ),
              ),
            ),
          ),

          // Controls bar: seek/scrub, play/pause, mute/volume
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            color: Colors.black.withValues(alpha: 0.72),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      _formatDuration(position),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 12,
                          ),
                          activeTrackColor: widget.accentColor,
                          thumbColor: widget.accentColor,
                          inactiveTrackColor: Colors.white24,
                        ),
                        child: Slider(
                          value: valueMs,
                          min: 0,
                          max: maxMs,
                          onChanged: initialized && duration.inMilliseconds > 0
                              ? (ms) => controller.seekTo(
                                  Duration(milliseconds: ms.round()),
                                )
                              : null,
                        ),
                      ),
                    ),
                    Text(
                      _formatDuration(duration),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      tooltip: isPlaying ? 'Pause' : 'Play',
                      visualDensity: VisualDensity.compact,
                      color: Colors.white,
                      onPressed: initialized ? _togglePlayPause : null,
                      icon: Icon(
                        isPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_filled_rounded,
                        size: 30,
                      ),
                    ),
                    IconButton(
                      tooltip: volume > 0 ? 'Mute' : 'Unmute',
                      visualDensity: VisualDensity.compact,
                      color: Colors.white,
                      onPressed: initialized ? _toggleMute : null,
                      icon: Icon(
                        volume == 0
                            ? Icons.volume_off_rounded
                            : volume < 0.5
                            ? Icons.volume_down_rounded
                            : Icons.volume_up_rounded,
                      ),
                    ),
                    if (_showVolumeSlider || _fullscreen)
                      SizedBox(
                        width: 84,
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 2.5,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 5,
                            ),
                            activeTrackColor: Colors.white,
                            thumbColor: Colors.white,
                            inactiveTrackColor: Colors.white24,
                          ),
                          child: Slider(
                            value: volume.clamp(0.0, 1.0),
                            onChanged: initialized
                                ? (v) {
                                    if (v > 0) _lastNonZeroVolume = v;
                                    controller.setVolume(v);
                                  }
                                : null,
                          ),
                        ),
                      )
                    else
                      TextButton(
                        onPressed: initialized
                            ? () => setState(() => _showVolumeSlider = true)
                            : null,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        child: const Text(
                          'Volume',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                    const Spacer(),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  widget.disclaimer,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 10.5,
                    fontStyle: FontStyle.italic,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (_fullscreen) {
      return Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(child: playerContent),
      );
    }

    final size = MediaQuery.sizeOf(context);
    final maxHeight = (size.height * 0.88).clamp(320.0, 760.0);
    final maxWidth = (size.width * 0.92).clamp(260.0, 400.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        child: playerContent,
      ),
    );
  }

  Widget _buildViewport(
    VideoPlayerController? controller,
    bool initialized,
    bool isPlaying,
  ) {
    if (_initializing) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: widget.accentColor),
            const SizedBox(height: 12),
            const Text(
              'Loading explainer...',
              style: TextStyle(color: Colors.white70, fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    if (_hasError || controller == null || !initialized) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.videocam_off_outlined,
                color: Colors.white54,
                size: 36,
              ),
              const SizedBox(height: 10),
              Text(
                _errorMessage ?? 'Video could not be loaded.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _initController,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _togglePlayPause,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: controller.value.size.width > 0
                  ? controller.value.size.width
                  : 1080,
              height: controller.value.size.height > 0
                  ? controller.value.size.height
                  : 1920,
              child: VideoPlayer(controller),
            ),
          ),
          if (!isPlaying)
            Container(
              color: Colors.black.withValues(alpha: 0.28),
              alignment: Alignment.center,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white70, width: 1.5),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 38,
                ),
              ),
            ),
          if (controller.value.isBuffering)
            Center(
              child: CircularProgressIndicator(color: widget.accentColor),
            ),
        ],
      ),
    );
  }
}
