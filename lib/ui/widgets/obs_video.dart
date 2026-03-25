import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import '../../models/grid_widget.dart';

class ObsVideo extends StatefulWidget {
  final GridWidget widget;
  final Player? player;
  final VideoController? videoController;
  final Widget Function(BuildContext, VideoController)? videoBuilder;
  const ObsVideo({
    super.key, 
    required this.widget, 
    this.player, 
    this.videoController,
    this.videoBuilder,
  });

  @override
  State<ObsVideo> createState() => _ObsVideoState();
}

class _ObsVideoState extends State<ObsVideo> {
  Player? _player;
  VideoController? _videoController;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeController();
  }

  Future<void> _initializeController() async {
    try {
      final rtspUrl = widget.widget.data['rtspUrl'] ?? '';
      if (rtspUrl.isEmpty) {
        setState(() => _errorMessage = 'No RTSP URL provided');
        return;
      }

      final player = widget.player ?? Player(
        configuration: const PlayerConfiguration(
          bufferSize: 0,
        ),
      );
      
      // Performance and low-latency optimizations
      // We use dynamic cast to access setProperty on NativePlayer if it exists
      final dynamic platform = player.platform;
      try {
        await platform.setProperty('profile', 'low-latency');
        await platform.setProperty('vo', 'gpu');
        await platform.setProperty('hwdec', 'auto');
        await platform.setProperty('framedrop', 'vo');
        await platform.setProperty('speed', '1.0');
        await platform.setProperty('cache', 'no');
        await platform.setProperty('cache-pause', 'no');
        await platform.setProperty('demuxer-readahead-secs', '0');
        await platform.setProperty('demuxer-max-bytes', '1048576'); // 1MB
        await platform.setProperty('rtsp-transport', 'udp');
        await platform.setProperty('network-timeout', '5000000'); // 5s in microseconds
      } catch (e) {
        debugPrint('MediaKit: Error setting low-latency properties: $e');
      }

      final controller = widget.videoController ?? VideoController(player);

      await player.open(Media(rtspUrl));

      setState(() {
        _player = player;
        _videoController = controller;
        _errorMessage = null;
      });
    } catch (e) {
      print('MediaKit Initialization Exception: $e');
      if (mounted) setState(() => _errorMessage = e.toString());
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _videoController;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Container(
        color: Colors.black,
        child: Center(
          child: _errorMessage != null
            ? Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 10), textAlign: TextAlign.center),
              )
            : controller == null 
              ? const CircularProgressIndicator()
              : widget.videoBuilder != null
                ? widget.videoBuilder!(context, controller)
                : Video(
                    controller: controller,
                  ),
        ),
      ),
    );
  }
}
