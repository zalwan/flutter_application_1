import 'package:audioplayers/audioplayers.dart';

import '../media/media_source.dart';

class AudioModel {
  final AudioPlayer _player = AudioPlayer();

  Stream<Duration> get positions => _player.onPositionChanged;
  Stream<Duration> get durations => _player.onDurationChanged;
  Stream<void> get completions => _player.onPlayerComplete;

  Future<void> play(MediaSource source) => _player.play(switch (source.type) {
    MediaSourceType.asset => AssetSource(source.location),
    MediaSourceType.file => DeviceFileSource(source.location),
    MediaSourceType.network => UrlSource(source.location),
  });

  Future<void> resume() => _player.resume();
  Future<void> pause() => _player.pause();
  Future<void> stop() => _player.stop();
  Future<void> dispose() => _player.dispose();
}
