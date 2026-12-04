import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../media/media_source.dart';
import 'video_model.dart';

class VideoViewModel extends ChangeNotifier {
  static const example = MediaSource.asset('Orbit', 'assets/video/orbit.mp4');

  VideoModel? _model;
  bool _disposed = false;

  MediaSource source = example;
  bool busy = false;
  String? _error;

  VideoPlayerController? get controller => _model?.controller;
  VideoPlayerValue? get playback => controller?.value;
  String? get error => playback?.hasError == true ? _playbackError : _error;

  static const _playbackError =
      'Video gagal diputar. Periksa sumber atau koneksi.';

  Future<void> select(MediaSource next) => _run(() async {
    await _closePlayer();
    source = next;
  });

  Future<void> play() => _run(() async {
    var player = controller;
    if (player == null ||
        !player.value.isInitialized ||
        player.value.hasError) {
      await _closePlayer();
      if (_disposed) return;
      final model = VideoModel(source);
      _model = model;
      player = model.controller;
      player.addListener(_notify);
      await player.initialize().timeout(const Duration(seconds: 20));
    }
    if (_disposed) return;
    if (player.value.isCompleted) await player.seekTo(Duration.zero);
    if (!_disposed) await player.play();
  });

  Future<void> pause() => _run(() async {
    await controller?.pause();
  });

  Future<void> _closePlayer() async {
    final player = controller;
    _model = null;
    player?.removeListener(_notify);
    await player?.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_disposed || busy) return;
    busy = true;
    _error = null;
    _notify();
    try {
      await action();
    } catch (_) {
      _error = _playbackError;
    } finally {
      busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_closePlayer());
    super.dispose();
  }
}
