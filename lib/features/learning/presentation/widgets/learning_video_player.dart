import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import 'package:siyar_al_sahaba/features/learning/data/youtube_parser.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/learning_providers.dart';

/// Official YouTube embedded player widget for Children's Learning lessons.
///
/// Features & Invariants:
/// 1. Uses the official YouTube IFrame Player API via [youtube_player_iframe].
/// 2. Isolated player lifecycle: each lesson owns its controller; switching lessons cleanly disposes and reinitializes.
/// 3. Completion Policy: [PlayerState.ended] triggers [LearningProgressController.markLessonVideoCompleted].
/// 4. Idempotent: once completed, repeated ended events or replays do not re-trigger duplicate progress mutations.
/// 5. LTR embedded media surface wrapped cleanly within the RTL Islamic manuscript design.
/// 6. Clear Arabic states: Initializing, Buffering, Ended, Error, and Offline / Invalid ID.
class LearningVideoPlayer extends ConsumerStatefulWidget {
  final LearningLesson lesson;
  final bool isVideoCompleted;
  final VoidCallback? onVideoCompleted;
  final VoidCallback? onVideoEnded;
  final VoidCallback? onPlaybackNearEnd;

  const LearningVideoPlayer({
    super.key,
    required this.lesson,
    this.isVideoCompleted = false,
    this.onVideoCompleted,
    this.onVideoEnded,
    this.onPlaybackNearEnd,
  });

  @override
  ConsumerState<LearningVideoPlayer> createState() => _LearningVideoPlayerState();
}

class _LearningVideoPlayerState extends ConsumerState<LearningVideoPlayer> {
  YoutubePlayerController? _controller;
  StreamSubscription<YoutubePlayerValue>? _subscription;

  bool _isInitializing = true;
  bool _hasError = false;
  String? _errorMessage;
  bool _completionTriggered = false;

  @override
  void initState() {
    super.initState();
    _completionTriggered = widget.isVideoCompleted;
    _initializePlayer();
  }

  @override
  void didUpdateWidget(covariant LearningVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lesson.id != widget.lesson.id ||
        oldWidget.lesson.youtubeVideoId != widget.lesson.youtubeVideoId) {
      // Isolate lesson lifecycle: tear down old controller completely
      _disposeCurrentPlayer();
      _completionTriggered = widget.isVideoCompleted;
      _initializePlayer();
    } else if (widget.isVideoCompleted && !_completionTriggered) {
      _completionTriggered = true;
    }
  }

  void _disposeCurrentPlayer() {
    _subscription?.cancel();
    _subscription = null;
    _controller?.close();
    _controller = null;
  }

  void _initializePlayer() {
    final videoId = widget.lesson.youtubeVideoId.trim();

    // 1. Video ID validation via canonical domain parser
    if (!YouTubeParser.isValidVideoId(videoId)) {
      setState(() {
        _isInitializing = false;
        _hasError = true;
        _errorMessage = 'فيديو الدرس غير متاح حاليًا (معرّف غير صالح)';
      });
      return;
    }

    setState(() {
      _isInitializing = true;
      _hasError = false;
      _errorMessage = null;
    });

    try {
      final controller = YoutubePlayerController.fromVideoId(
        videoId: videoId,
        autoPlay: false,
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: true,
          strictRelatedVideos: true,
          enableCaption: false,
          color: 'red',
        ),
      );

      _subscription = controller.stream.listen((value) {
        if (!mounted) return;

        // Completion Policy: YouTube PlayerState.ended = lesson completed
        if (value.playerState == PlayerState.ended) {
          _handleVideoEnded();
        }

        // Detect near-end playback region for hybrid fallback exposure
        if (value.playerState == PlayerState.paused) {
          widget.onPlaybackNearEnd?.call();
          controller.currentTime.then((currentSec) {
            final total = widget.lesson.durationSeconds;
            if (total != null && total > 0 && currentSec >= (total - 45)) {
              widget.onPlaybackNearEnd?.call();
            }
          }).catchError((_) {
            widget.onPlaybackNearEnd?.call();
          });
        }

        // Map technical errors to user-friendly Arabic
        if (value.hasError) {
          setState(() {
            _hasError = true;
            _errorMessage = _mapErrorToArabic(value.error);
          });
        }
      });

      setState(() {
        _controller = controller;
        _isInitializing = false;
      });
    } catch (e) {
      setState(() {
        _isInitializing = false;
        _hasError = true;
        _errorMessage = 'تعذر تحميل الفيديو حاليًا. يرجى التحقق من الاتصال بالإنترنت.';
      });
    }
  }

  String _mapErrorToArabic(YoutubeError error) {
    switch (error) {
      case YoutubeError.invalidParam:
        return 'معرف الفيديو غير صالح.';
      case YoutubeError.html5Error:
        return 'حدث خطأ في مشغل الفيديو.';
      case YoutubeError.videoNotFound:
      case YoutubeError.cannotFindVideo:
        return 'هذا الفيديو غير متاح حاليًا على يوتيوب.';
      case YoutubeError.notEmbeddable:
      case YoutubeError.sameAsNotEmbeddable:
      case YoutubeError.sameAsNotEmbeddable2:
        return 'هذا الفيديو غير متاح للتضمين.';
      case YoutubeError.none:
      case YoutubeError.unknown:
        return 'تعذر تحميل الفيديو حاليًا. حاول مرة أخرى.';
    }
  }

  Future<void> _handleVideoEnded() async {
    // Idempotency: avoid duplicate mutations if already completed
    if (_completionTriggered) return;
    _completionTriggered = true;

    try {
      if (widget.onVideoEnded != null) {
        widget.onVideoEnded!();
      } else {
        await ref
            .read(learningProgressControllerProvider)
            .markLessonVideoCompleted(widget.lesson.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ أحسنت! تمت مشاهدة الدرس بنجاح.'),
              backgroundColor: Color(0xFF2E6B47),
              duration: Duration(seconds: 4),
            ),
          );
        }
      }

      widget.onVideoCompleted?.call();
    } catch (_) {
      // Progress controller handles failures and sync queue
    }
  }

  void _retry() {
    _disposeCurrentPlayer();
    _initializePlayer();
  }

  @override
  void dispose() {
    _disposeCurrentPlayer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: _buildPlayerContent(context),
        ),
      ),
    );
  }

  Widget _buildPlayerContent(BuildContext context) {
    if (_isInitializing) {
      return _buildLoadingState();
    }

    if (_hasError || _controller == null) {
      return _buildErrorState();
    }

    // Embed as an isolated LTR media surface
    return Directionality(
      textDirection: TextDirection.ltr,
      child: YoutubePlayer(
        controller: _controller!,
        aspectRatio: 16 / 9,
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      color: const Color(0xFF1E1610),
      child: const Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: Color(0xFFB08A3E),
                strokeWidth: 3,
              ),
              SizedBox(height: 10),
              Text(
                'جاري تحميل الفيديو...',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 13,
                  color: Color(0xFFF2E7CF),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      color: const Color(0xFF1E1610),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Color(0xFFD32F2F),
                size: 28,
              ),
              const SizedBox(height: 4),
              Text(
                _errorMessage ?? 'تعذر تحميل الفيديو حاليًا',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFF2E7CF),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _retry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB08A3E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  minimumSize: const Size(48, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text(
                  'إعادة المحاولة',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
