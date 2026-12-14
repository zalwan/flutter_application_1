import 'package:shared_preferences/shared_preferences.dart';

import '../models/timer_settings.dart';

/// Pengaturan timer berbasis SharedPreferences (key-value primitif).
class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _prefix = 'uas_rizal.settings.';

  TimerSettings load() {
    return TimerSettings(
      focusMinutes: _prefs.getInt('${_prefix}focus') ?? 25,
      shortBreakMinutes: _prefs.getInt('${_prefix}shortBreak') ?? 5,
      longBreakMinutes: _prefs.getInt('${_prefix}longBreak') ?? 15,
      longBreakInterval: _prefs.getInt('${_prefix}interval') ?? 4,
      autoStartBreaks: _prefs.getBool('${_prefix}autoBreaks') ?? false,
      autoStartPomodoros: _prefs.getBool('${_prefix}autoPomodoros') ?? false,
      soundOnFinish: _prefs.getBool('${_prefix}sound') ?? true,
      vibrateOnFinish: _prefs.getBool('${_prefix}vibrate') ?? true,
      recordLocation: _prefs.getBool('${_prefix}location') ?? true,
    );
  }

  Future<void> save(TimerSettings settings) async {
    await _prefs.setInt('${_prefix}focus', settings.focusMinutes);
    await _prefs.setInt('${_prefix}shortBreak', settings.shortBreakMinutes);
    await _prefs.setInt('${_prefix}longBreak', settings.longBreakMinutes);
    await _prefs.setInt('${_prefix}interval', settings.longBreakInterval);
    await _prefs.setBool('${_prefix}autoBreaks', settings.autoStartBreaks);
    await _prefs.setBool(
      '${_prefix}autoPomodoros',
      settings.autoStartPomodoros,
    );
    await _prefs.setBool('${_prefix}sound', settings.soundOnFinish);
    await _prefs.setBool('${_prefix}vibrate', settings.vibrateOnFinish);
    await _prefs.setBool('${_prefix}location', settings.recordLocation);
  }

  // --- Checkpoint sesi aktif (pemulihan setelah app ditutup) ---
  static const String checkpointModeKey = '${_prefix}checkpoint.mode';
  static const String checkpointFinishAtKey = '${_prefix}checkpoint.finishAt';
  static const String checkpointTotalKey = '${_prefix}checkpoint.totalSeconds';
  static const String checkpointPomodorosKey =
      '${_prefix}checkpoint.completedPomodoros';

  Future<void> saveTimerCheckpoint({
    required String modeKey,
    required DateTime finishAt,
    required int totalSeconds,
    required int completedPomodoros,
  }) async {
    await _prefs.setString(checkpointModeKey, modeKey);
    await _prefs.setString(checkpointFinishAtKey, finishAt.toIso8601String());
    await _prefs.setInt(checkpointTotalKey, totalSeconds);
    await _prefs.setInt(checkpointPomodorosKey, completedPomodoros);
  }

  Future<void> clearTimerCheckpoint() async {
    await _prefs.remove(checkpointModeKey);
    await _prefs.remove(checkpointFinishAtKey);
    await _prefs.remove(checkpointTotalKey);
    await _prefs.remove(checkpointPomodorosKey);
  }
}
