import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class AudioService {
  AudioService({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      _ready = true;
    } on PlatformException {
      _ready = false;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> playFinishChime({required bool enabled}) async {
    if (!enabled) return;
    await init();
    if (!_ready) return;
    try {
      await _player.play(AssetSource('sounds/ding.wav'));
    } on PlatformException {
      return;
    } catch (_) {
      return;
    }
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}
