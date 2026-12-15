import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Sessiz ve döngüsel şekilde oynatılan tam ekran video arka planı.
/// Video bulunamazsa veya yüklenemezse [fallback] widget'ı gösterilir,
/// böylece uygulama asla çökmez.
///
/// Kaynak olarak [assetPath] (paket içi video) veya [networkUrl]
/// (sunucudan video) verilebilir; öncelik networkUrl'dedir.
class VideoBackground extends StatefulWidget {
  final String? assetPath;
  final String? networkUrl;
  final Widget child;
  final Widget fallback;
  final Color overlayColor;
  final VoidCallback? onFailed;

  const VideoBackground({
    super.key,
    this.assetPath,
    this.networkUrl,
    required this.child,
    required this.fallback,
    this.overlayColor = const Color(0x99000000),
    this.onFailed,
  });

  @override
  State<VideoBackground> createState() => _VideoBackgroundState();
}

class _VideoBackgroundState extends State<VideoBackground> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _failed = false;
  int _initGen = 0;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  @override
  void didUpdateWidget(VideoBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath ||
        oldWidget.networkUrl != widget.networkUrl) {
      _controller?.dispose();
      _controller = null;
      _ready = false;
      _failed = false;
      _initVideo();
    }
  }

  Future<void> _initVideo() async {
    final gen = ++_initGen;
    final networkUrl = widget.networkUrl;
    final assetPath = widget.assetPath;
    if (networkUrl == null && assetPath == null) {
      if (mounted) setState(() => _failed = true);
      return;
    }

    try {
      final controller = networkUrl != null
          ? VideoPlayerController.networkUrl(Uri.parse(networkUrl))
          : VideoPlayerController.asset(assetPath!);
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();

      if (!mounted || gen != _initGen) {
        controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _ready = true;
      });
    } catch (e) {
      // Eski bir init denemesinin hatası güncel denemeyi etkilemesin
      if (!mounted || gen != _initGen) return;
      final source = widget.networkUrl ?? widget.assetPath ?? 'unknown';
      debugPrint('Video arka plan yüklenemedi ($source): $e');
      setState(() => _failed = true);
      widget.onFailed?.call();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showVideo = _ready && !_failed && _controller != null;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Video hazır değilken / başarısız olduğunda gösterilecek arka plan
        Positioned.fill(child: widget.fallback),

        if (showVideo)
          Positioned.fill(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller!.value.size.width,
                height: _controller!.value.size.height,
                child: VideoPlayer(_controller!),
              ),
            ),
          ),

        if (showVideo)
          Positioned.fill(
            child: Container(color: widget.overlayColor),
          ),

        widget.child,
      ],
    );
  }
}
