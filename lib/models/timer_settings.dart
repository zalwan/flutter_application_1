import 'timer_mode.dart';

/// Pengaturan timer yang disimpan di SharedPreferences.
class TimerSettings {
  const TimerSettings({
    this.focusMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.longBreakInterval = 4,
    this.autoStartBreaks = false,
    this.autoStartPomodoros = false,
    this.soundOnFinish = true,
    this.vibrateOnFinish = true,
    this.recordLocation = true,
  });

  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int longBreakInterval;
  final bool autoStartBreaks;
  final bool autoStartPomodoros;
  final bool soundOnFinish;
  final bool vibrateOnFinish;
  final bool recordLocation;

  Duration durationFor(TimerMode mode) {
    final minutes = switch (mode) {
      TimerMode.focus => focusMinutes,
      TimerMode.shortBreak => shortBreakMinutes,
      TimerMode.longBreak => longBreakMinutes,
    };
    return Duration(minutes: minutes);
  }

  TimerSettings copyWith({
    int? focusMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? longBreakInterval,
    bool? autoStartBreaks,
    bool? autoStartPomodoros,
    bool? soundOnFinish,
    bool? vibrateOnFinish,
    bool? recordLocation,
  }) {
    return TimerSettings(
      focusMinutes: focusMinutes ?? this.focusMinutes,
      shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
      longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
      longBreakInterval: longBreakInterval ?? this.longBreakInterval,
      autoStartBreaks: autoStartBreaks ?? this.autoStartBreaks,
      autoStartPomodoros: autoStartPomodoros ?? this.autoStartPomodoros,
      soundOnFinish: soundOnFinish ?? this.soundOnFinish,
      vibrateOnFinish: vibrateOnFinish ?? this.vibrateOnFinish,
      recordLocation: recordLocation ?? this.recordLocation,
    );
  }
}
