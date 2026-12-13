import 'dart:async';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// Full-screen video player backed by `media_kit` (libmpv).
///
/// Plays remote HTTP/HLS streams as well as local files (e.g. finished
/// torrent downloads) on macOS, Windows, Linux, Android and iOS.
class CopperMediaPlayer extends StatefulWidget {
  /// Remote stream URL or local media file path.
  /// Falls back to a test media source if omitted.
  final String? initialSource;

  /// Title shown in the app bar.
  final String title;

  /// Whether playback should start automatically.
  final bool autoPlay;

  /// Optional HTTP headers (e.g. Referer / User-Agent) forwarded to libmpv.
  final Map<String, String>? httpHeaders;

  const CopperMediaPlayer({
    super.key,
    this.initialSource,
    this.title = 'COPPER STREAM',
    this.autoPlay = true,
    this.httpHeaders,
  });

  @override
  State<CopperMediaPlayer> createState() => _CopperMediaPlayerState();
}

class _CopperMediaPlayerState extends State<CopperMediaPlayer> {
  static const String _testStreamUrl =
      'https://user-images.githubusercontent.com/28951144/229373695-22f88f13-d18f-4288-9bf1-c3e078d83722.mp4';

  late final Player _player = Player();
  late final VideoController _controller = VideoController(_player);

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  bool _isLoading = true;
  String? _errorMessage;

  String get _source => widget.initialSource ?? _testStreamUrl;

  @override
  void initState() {
    super.initState();

    // Surface libmpv errors (bad URL, unsupported codec, network failure...).
    _subscriptions.add(
      _player.stream.error.listen((message) {
        debugPrint('[CopperMediaPlayer] Playback error: $message');
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = message;
        });
      }),
    );

    // Hide the loading indicator once playback has started.
    _subscriptions.add(
      _player.stream.buffering.listen((buffering) {
        if (!mounted || _errorMessage != null) return;
        if (!buffering && _isLoading) {
          setState(() => _isLoading = false);
        }
      }),
    );

    openMedia(_source);
  }

  /// Opens a remote stream URL (HTTP/HLS) or local downloaded file path.
  Future<void> openMedia(
    String source, {
    bool? autoPlay,
    Map<String, String>? httpHeaders,
  }) async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _player.open(
        Media(
          source,
          httpHeaders: httpHeaders ?? widget.httpHeaders,
        ),
        play: autoPlay ?? widget.autoPlay,
      );
      // Local files do not always emit a buffering event, so clear the
      // loader as soon as the media has been opened.
      if (mounted && _errorMessage == null) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('[CopperMediaPlayer] Failed to open "$source": $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_errorMessage != null) return _buildError();

    return Stack(
      fit: StackFit.expand,
      children: [
        Video(
          controller: _controller,
          fit: BoxFit.contain,
          fill: Colors.black,
        ),
        if (_isLoading)
          const ColoredBox(
            color: Colors.black,
            child: Center(
              child: CircularProgressIndicator(color: Colors.amber),
            ),
          ),
      ],
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.amber),
            const SizedBox(height: 20),
            const Text(
              'Unable to play this stream.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: () => openMedia(_source),
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Go Back',
                style: TextStyle(color: Colors.white54),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
