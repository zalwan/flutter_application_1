import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/pomodoro_session.dart';
import '../models/timer_mode.dart';
import '../models/timer_settings.dart';
import '../repositories/session_repository.dart';
import '../repositories/settings_repository.dart';
import '../services/audio_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/timer_service.dart';

enum TimerPhase { idle, running, paused, finished }

/// ViewModel timer: *apa yang ditampilkan & apa yang terjadi saat tombol ditekan*.
///
/// View hanya memanggil intent ([start], [pause], [resume], [reset], [skip])
/// dan membaca state. Waktu dihitung ulang dari jangkar [TimerService]
/// setiap tick — ViewModel tidak pernah menguranginya sendiri.
class TimerViewModel extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  TimerViewModel({
    required TimerService timerService,
    required SessionRepository repository,
    required SettingsRepository settingsRepository,
    required NotificationService notificationService,
    required AudioService audioService,
    required LocationService locationService,
    Uuid? uuid,
    String Function()? currentUserId,
  }) : _timer = timerService,
       _repository = repository,
       _settingsRepository = settingsRepository,
       _notifications = notificationService,
       _audio = audioService,
       _location = locationService,
       _uuid = uuid ?? const Uuid(),
       _currentUserId = currentUserId ?? (() => 'guest') {
    _notifications.setTimerActionHandler(_handleNotificationAction);
    _settings = _settingsRepository.load();
    _remaining = _settings.durationFor(_mode);
    _subscriptions.add(
      _timer.ticks.listen((left) {
        _remaining = left;
        final second = left.inSeconds;
        if (_phase == TimerPhase.running && second != _lastNotifiedSecond) {
          _lastNotifiedSecond = second;
          unawaited(_showRunningTimerNotification(remaining: left));
        }
        notifyListeners();
      }),
    );
    _subscriptions.add(_timer.onFinished.listen((_) => _handleFinished()));
  }

  final TimerService _timer;
  final SessionRepository _repository;
  final SettingsRepository _settingsRepository;
  final NotificationService _notifications;
  final AudioService _audio;
  final LocationService _location;
  final Uuid _uuid;
  final String Function() _currentUserId;

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  TimerSettings _settings = const TimerSettings();
  TimerMode _mode = TimerMode.focus;
  TimerPhase _phase = TimerPhase.idle;
  Duration _remaining = const Duration(minutes: 25);
  Duration _currentTotal = const Duration(minutes: 25);
  int _completedPomodoros = 0;
  DateTime? _finishAt;
  LocationSnapshot? _pendingLocation;
  String? _notice;
  int? _lastNotifiedSecond;

  TimerSettings get settings => _settings;
  TimerMode get mode => _mode;
  TimerPhase get phase => _phase;
  Duration get remaining => _remaining;
  Duration get currentTotal => _currentTotal;
  int get completedPomodoros => _completedPomodoros;
  DateTime? get finishAt => _finishAt;
  String? get notice => _notice;

  bool get isRunning => _phase == TimerPhase.running;
  bool get isPaused => _phase == TimerPhase.paused;
  bool get isIdle => _phase == TimerPhase.idle;
  bool get isFinished => _phase == TimerPhase.finished;

  double get progress {
    if (_currentTotal.inMilliseconds <= 0) return 0;
    final value = _remaining.inMilliseconds / _currentTotal.inMilliseconds;
    return value.clamp(0.0, 1.0);
  }

  /// Label "selesai pukul 14:25" untuk ditampilkan di UI.
  String? get finishLabel {
    final at = _finishAt;
    if (at == null || _phase != TimerPhase.running) return null;
    final hh = at.hour.toString().padLeft(2, '0');
    final mm = at.minute.toString().padLeft(2, '0');
    return 'Selesai pukul $hh:$mm';
  }

  void consumeNotice() {
    _notice = null;
  }

  Future<void> start({bool permissionPrompt = true}) async {
    if (_phase == TimerPhase.running) return;

    if (permissionPrompt) {
      await _notifications.requestPermission();
    }

    final total = _settings.durationFor(_mode);
    _currentTotal = total;
    _remaining = total;
    _finishAt = DateTime.now().add(total);

    if (_settings.recordLocation && _pendingLocation == null) {
      _pendingLocation = await _location.currentPosition();
    }

    _timer.start(total);
    _phase = TimerPhase.running;
    _lastNotifiedSecond = total.inSeconds;
    await _scheduleNotification();
    await _showRunningTimerNotification();
    await _settingsRepository.saveTimerCheckpoint(
      modeKey: _mode.storageKey,
      finishAt: _finishAt!,
      totalSeconds: total.inSeconds,
      completedPomodoros: _completedPomodoros,
    );
    notifyListeners();
  }

  Future<void> pause() async {
    if (_phase != TimerPhase.running) return;
    _timer.pause();
    _phase = TimerPhase.paused;
    _lastNotifiedSecond = null;
    await _notifications.cancelSessionNotification();
    await _notifications.showTimerPaused(
      modeLabel: _mode.label,
      remaining: _remaining,
    );
    notifyListeners();
  }

  Future<void> resume() async {
    if (_phase != TimerPhase.paused) return;
    _timer.resume();
    _phase = TimerPhase.running;
    _finishAt = DateTime.now().add(_remaining);
    _lastNotifiedSecond = _remaining.inSeconds;
    await _scheduleNotification();
    await _showRunningTimerNotification();
    await _settingsRepository.saveTimerCheckpoint(
      modeKey: _mode.storageKey,
      finishAt: _finishAt!,
      totalSeconds: _currentTotal.inSeconds,
      completedPomodoros: _completedPomodoros,
    );
    notifyListeners();
  }

  Future<void> reset() async {
    _timer.reset();
    _phase = TimerPhase.idle;
    _remaining = _settings.durationFor(_mode);
    _currentTotal = _remaining;
    _finishAt = null;
    _pendingLocation = null;
    _lastNotifiedSecond = null;
    await _notifications.cancelSessionNotification();
    await _notifications.cancelTimerNotification();
    await _settingsRepository.clearTimerCheckpoint();
    notifyListeners();
  }

  /// Lewati sesi: fokus terhitung selesai (completed=false), istirahat dilewati.
  Future<void> skip() async {
    if (_phase == TimerPhase.idle) return;
    await _finishCurrentSession(completed: false, viaSkip: true);
  }

  Future<void> _handleFinished() async {
    if (_phase != TimerPhase.running) return;
    await _finishCurrentSession(completed: true, viaSkip: false);
  }

  Future<void> _finishCurrentSession({
    required bool completed,
    required bool viaSkip,
  }) async {
    _timer.reset();
    _phase = TimerPhase.finished;
    _remaining = Duration.zero;
    _lastNotifiedSecond = null;
    final finishedAt = DateTime.now();

    await _notifications.cancelSessionNotification();
    await _notifications.cancelTimerNotification();
    await _settingsRepository.clearTimerCheckpoint();

    final elapsedSeconds = _currentTotal.inSeconds - _remaining.inSeconds;
    final actualSeconds = completed
        ? _currentTotal.inSeconds
        : elapsedSeconds.clamp(0, _currentTotal.inSeconds);

    final session = PomodoroSession(
      id: _uuid.v4(),
      userId: _currentUserId(),
      mode: _mode,
      plannedDurationSeconds: _currentTotal.inSeconds,
      actualDurationSeconds: actualSeconds,
      completed: completed,
      finishedAt: finishedAt,
      latitude: _pendingLocation?.latitude,
      longitude: _pendingLocation?.longitude,
      locationLabel: _pendingLocation?.label,
    );
    await _repository.saveSession(session);

    if (_mode == TimerMode.focus && completed) {
      _completedPomodoros++;
    }

    if (_settings.soundOnFinish && !viaSkip) {
      await _audio.playFinishChime(enabled: true);
    }

    _notice = completed
        ? 'Sesi ${_mode.label} selesai. Kerja bagus!'
        : 'Sesi ${_mode.label} dilewati.';

    // Tentukan mode berikutnya (siklus Pomodoro klasik).
    final nextMode = _nextModeAfter(_mode);
    _mode = nextMode;
    _remaining = _settings.durationFor(_mode);
    _currentTotal = _remaining;
    _pendingLocation = null;

    final shouldAutoStart =
        (_mode.isBreak && _settings.autoStartBreaks) ||
        (!_mode.isBreak && _settings.autoStartPomodoros);
    if (shouldAutoStart && completed) {
      await start(permissionPrompt: false);
    }
    notifyListeners();
  }

  TimerMode _nextModeAfter(TimerMode finished) {
    if (finished != TimerMode.focus) return TimerMode.focus;
    final remainder = _settings.longBreakInterval <= 0
        ? 0
        : _completedPomodoros % _settings.longBreakInterval;
    if (_completedPomodoros > 0 && remainder == 0) {
      return TimerMode.longBreak;
    }
    return TimerMode.shortBreak;
  }

  Future<void> _handleNotificationAction(
    String actionId,
    String? payload,
  ) async {
    if (actionId == 'pause') {
      await pause();
    } else if (actionId == 'resume') {
      await resume();
    } else if (actionId == 'skip') {
      await skip();
    }
  }

  Future<void> _showRunningTimerNotification({Duration? remaining}) async {
    final at = _finishAt;
    if (at == null) return;
    final hh = at.hour.toString().padLeft(2, '0');
    final mm = at.minute.toString().padLeft(2, '0');
    final left = remaining ?? _remaining;
    await _notifications.showTimerCountdown(
      modeLabel: _mode.label,
      finishAt: at,
      body: 'Sisa waktu ${_formatCountdown(left)} • selesai pukul $hh:$mm',
    );
  }

  String _formatCountdown(Duration duration) {
    final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _scheduleNotification() async {
    final at = _finishAt;
    if (at == null) return;
    await _notifications.scheduleSessionFinished(
      finishAt: at,
      title: 'Sesi ${_mode.label} selesai',
      body:
          'Waktu ${_mode.label.toLowerCase()} sudah habis. '
          'Buka Ritme untuk melanjutkan.',
    );
  }

  /// Dipanggil dari SettingsView: muat ulang durasi saat idle.
  void applySettings(TimerSettings settings) {
    _settings = settings;
    if (_phase == TimerPhase.idle) {
      _remaining = _settings.durationFor(_mode);
      _currentTotal = _remaining;
    }
    notifyListeners();
  }

  void selectMode(TimerMode mode) {
    if (_phase == TimerPhase.running || _phase == TimerPhase.paused) return;
    _mode = mode;
    _phase = TimerPhase.idle;
    _remaining = _settings.durationFor(_mode);
    _currentTotal = _remaining;
    _finishAt = null;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final sub in _subscriptions) {
      unawaited(sub.cancel());
    }
    _timer.dispose();
    super.dispose();
  }
}
