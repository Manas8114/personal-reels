import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/media_item.dart';

class VideoFeedItem extends StatefulWidget {
  final MediaItem item;
  final bool isActive;
  final bool autoAdvance;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onFinished;

  const VideoFeedItem({
    super.key,
    required this.item,
    required this.isActive,
    this.autoAdvance = false,
    this.onDoubleTap,
    this.onFinished,
  });

  @override
  State<VideoFeedItem> createState() => _VideoFeedItemState();
}

class _VideoFeedItemState extends State<VideoFeedItem> {
  VideoPlayerController? _controller;
  bool _isMuted = true;
  bool _showPlayPauseIndicator = false;
  double _playbackSpeed = 1.0;
  bool _hasTriggeredFinished = false;

  final List<double> _speeds = [1.0, 1.25, 1.5, 2.0, 0.5];

  @override
  void initState() {
    super.initState();
    _initController();
  }

  void _initController() {
    _controller = VideoPlayerController.file(File(widget.item.path))
      ..setLooping(!widget.autoAdvance)
      ..setVolume(_isMuted ? 0.0 : 1.0)
      ..setPlaybackSpeed(_playbackSpeed)
      ..initialize().then((_) {
        if (mounted) setState(() {});
        if (widget.isActive) {
          _controller?.play();
        }
      });

    _controller?.addListener(_videoListener);
  }

  void _videoListener() {
    if (_controller == null || !_controller!.value.isInitialized) return;

    if (widget.autoAdvance &&
        _controller!.value.duration > Duration.zero &&
        _controller!.value.position >= _controller!.value.duration &&
        !_hasTriggeredFinished) {
      _hasTriggeredFinished = true;
      widget.onFinished?.call();
    }
  }

  @override
  void didUpdateWidget(VideoFeedItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _hasTriggeredFinished = false;
        _controller?.play();
      } else {
        _controller?.pause();
      }
    }

    if (widget.autoAdvance != oldWidget.autoAdvance) {
      _controller?.setLooping(!widget.autoAdvance);
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_videoListener);
    _controller?.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (_controller == null || !_controller!.value.isInitialized) return;
    setState(() {
      if (_controller!.value.isPlaying) {
        _controller!.pause();
      } else {
        _controller!.play();
      }
      _showPlayPauseIndicator = true;
    });

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        setState(() {
          _showPlayPauseIndicator = false;
        });
      }
    });
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
      _controller?.setVolume(_isMuted ? 0.0 : 1.0);
    });
  }

  void _cycleSpeed() {
    final nextIndex = (_speeds.indexOf(_playbackSpeed) + 1) % _speeds.length;
    final nextSpeed = _speeds[nextIndex];
    setState(() {
      _playbackSpeed = nextSpeed;
      _controller?.setPlaybackSpeed(nextSpeed);
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 800),
        content: Text('Speed: ${nextSpeed}x'),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    final isInitialized =
        _controller != null && _controller!.value.isInitialized;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Thumbnail placeholder
        if (widget.item.thumbnailPath != null && !isInitialized)
          Image.file(
            File(widget.item.thumbnailPath!),
            fit: BoxFit.cover,
          )
        else if (!isInitialized)
          const Center(
            child: CircularProgressIndicator(color: Colors.blueAccent),
          ),

        // Video Player
        if (isInitialized)
          GestureDetector(
            onTap: _togglePlayPause,
            onDoubleTap: widget.onDoubleTap,
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: _controller!.value.size.width,
                height: _controller!.value.size.height,
                child: VideoPlayer(_controller!),
              ),
            ),
          ),

        // Play/Pause Center Indicator Animation
        if (isInitialized && _showPlayPauseIndicator)
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _controller!.value.isPlaying
                    ? Icons.play_arrow
                    : Icons.pause,
                color: Colors.white,
                size: 48,
              ),
            ),
          ),

        // Video Timeline, Scrubber & Controls at the bottom
        if (isInitialized)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.only(left: 12, right: 12, bottom: 8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.black87, Colors.transparent],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ValueListenableBuilder(
                        valueListenable: _controller!,
                        builder: (context, VideoPlayerValue value, child) {
                          return Text(
                            '${_formatDuration(value.position)} / ${_formatDuration(value.duration)}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          );
                        },
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Playback Speed Button
                          GestureDetector(
                            onTap: _cycleSpeed,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: Colors.white12,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _playbackSpeed != 1.0
                                      ? Colors.blueAccent
                                      : Colors.white24,
                                ),
                              ),
                              child: Text(
                                '${_playbackSpeed}x',
                                style: TextStyle(
                                  color: _playbackSpeed != 1.0
                                      ? Colors.blueAccent
                                      : Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),

                          // Mute Toggle Button
                          IconButton(
                            iconSize: 20,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: Icon(
                              _isMuted ? Icons.volume_off : Icons.volume_up,
                              color: Colors.white,
                            ),
                            onPressed: _toggleMute,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  VideoProgressIndicator(
                    _controller!,
                    allowScrubbing: true,
                    colors: const VideoProgressColors(
                      playedColor: Colors.blueAccent,
                      bufferedColor: Colors.white24,
                      backgroundColor: Colors.white12,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
