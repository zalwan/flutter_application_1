import 'dart:async';

import 'package:flutter/foundation.dart';

import '../media/media_source.dart';
import 'audio_model.dart';

enum AudioStatus { ready, playing, paused, stopped, complete }

class AudioViewModel extends ChangeNotifier {
  static const example = MediaSource.asset('Gelombang', 'audio/gelombang.mp3');

  AudioModel? _model;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  bool _disposed = false;

  MediaSource source = example;
  AudioStatus status = AudioStatus.ready;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  bool busy = false;
  String? error;

  AudioModel _openPlayer() {
    final model = AudioModel();
    _subscriptions.addAll([
      model.positions.listen((value) {
        if (status == AudioStatus.stopped || status == AudioStatus.complete) {
          return;
        }
        position = value;
        _notify();
      }, onError: (_) => _showError()),
      model.durations.listen((value) {
        duration = value;
        _notify();
      }, onError: (_) => _showError()),
      model.completions.listen((_) {
        if (error != null) return;
        status = AudioStatus.complete;
        if (duration > Duration.zero) position = duration;
        _notify();
      }, onError: (_) => _showError()),
    ]);
    return model;
  }

  void _showError() {
    status = AudioStatus.ready;
    error = 'Audio gagal diputar. Periksa sumber atau koneksi.';
    _notify();
  }

  Future<void> select(MediaSource next) => _run(() async {
    await _closePlayer();
    source = next;
    status = AudioStatus.ready;
    position = duration = Duration.zero;
  });

  Future<void> play() => _run(() async {
    if (status == AudioStatus.ready && _model != null) {
      await _closePlayer();
      if (_disposed) return;
      position = duration = Duration.zero;
    }

    final model = _model ??= _openPlayer();
    if (status == AudioStatus.paused) {
      await model.resume();
    } else {
      position = Duration.zero;
      await model.play(source);
    }
    if (error == null) status = AudioStatus.playing;
  });

  Future<void> pause() => _run(() async {
    await _model?.pause();
    status = AudioStatus.paused;
  });

  Future<void> stop() => _run(() async {
    await _model?.stop();
    status = AudioStatus.stopped;
    position = Duration.zero;
  });

  Future<void> _run(Future<void> Function() action) async {
    if (_disposed || busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      await action();
    } catch (_) {
      _showError();
    } finally {
      busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _closePlayer() async {
    final model = _model;
    _model = null;
    final cancellations = _subscriptions.map((item) => item.cancel()).toList();
    _subscriptions.clear();
    await Future.wait(cancellations);
    await model?.dispose();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_closePlayer());
    super.dispose();
  }
}
