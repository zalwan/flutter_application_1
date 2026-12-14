import 'dart:async';

/// Mesin waktu Pomodoro yang **anti-drift**.
///
/// Prinsipnya mudah dijelaskan saat sidang/demo:
/// 1. [Stopwatch] (monotonic clock) adalah *jangkar* pengukur waktu.
/// 2. [Timer.periodic] 100 ms hanya menjadi *heartbeat* pemicu hitung ulang.
/// 3. Sisa waktu selalu dihitung ulang: `remaining = total - elapsed`.
///    Tidak pernah dikurangi per tick, sehingga keterlambatan callback
///    (app di-background, GC) tidak menumpuk menjadi error.
///
/// Service ini murni Dart (tanpa Flutter) agar dapat di-unit-test.
class TimerService {
  TimerService({this.tickInterval = const Duration(milliseconds: 100)});

  final Duration tickInterval;

  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;

  Duration _elapsedBeforeSegment = Duration.zero;
  Duration _totalDuration = Duration.zero;

  final StreamController<Duration> _tickController =
      StreamController<Duration>.broadcast();
  final StreamController<void> _finishedController =
      StreamController<void>.broadcast();

  /// Stream sisa waktu yang berubah setiap tick.
  Stream<Duration> get ticks => _tickController.stream;

  /// Dipancarkan sekali saat sesi mencapai nol.
  Stream<void> get onFinished => _finishedController.stream;

  bool get isRunning => _ticker != null && _stopwatch.isRunning;

  Duration get totalDuration => _totalDuration;

  Duration get elapsed {
    if (!_stopwatch.isRunning) return _elapsedBeforeSegment;
    return _elapsedBeforeSegment + _stopwatch.elapsed;
  }

  Duration get remaining {
    final left = _totalDuration - elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  double get progress {
    if (_totalDuration.inMilliseconds <= 0) return 0;
    final value = remaining.inMilliseconds / _totalDuration.inMilliseconds;
    return value.clamp(0.0, 1.0);
  }

  void start(Duration total) {
    _totalDuration = total;
    _elapsedBeforeSegment = Duration.zero;
    _beginSegment();
  }

  void pause() {
    if (!_stopwatch.isRunning) return;
    _elapsedBeforeSegment = elapsed;
    _stopwatch.stop();
    _ticker?.cancel();
    _ticker = null;
  }

  void resume() {
    if (_ticker != null || _totalDuration.inMilliseconds <= 0) return;
    _beginSegment();
  }

  void reset() {
    _ticker?.cancel();
    _ticker = null;
    _stopwatch.stop();
    _stopwatch.reset();
    _elapsedBeforeSegment = Duration.zero;
    _totalDuration = Duration.zero;
  }

  void _beginSegment() {
    _stopwatch
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(tickInterval, (_) => _onTick());
    _onTick();
  }

  void _onTick() {
    final left = remaining;
    if (!_tickController.isClosed) _tickController.add(left);
    if (left <= Duration.zero) {
      reset();
      if (!_finishedController.isClosed) _finishedController.add(null);
    }
  }

  Future<void> dispose() async {
    _ticker?.cancel();
    await _tickController.close();
    await _finishedController.close();
  }
}
