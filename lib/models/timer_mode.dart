import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Mode sesi Pomodoro.
enum TimerMode {
  focus('Fokus'),
  shortBreak('Istirahat Pendek'),
  longBreak('Istirahat Panjang');

  const TimerMode(this.label);

  final String label;

  Color get color => switch (this) {
    TimerMode.focus => ModeColors.focus,
    TimerMode.shortBreak => ModeColors.shortBreak,
    TimerMode.longBreak => ModeColors.longBreak,
  };

  String get storageKey => name;

  bool get isBreak => this != TimerMode.focus;

  static TimerMode fromStorageKey(String? value) {
    return TimerMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => TimerMode.focus,
    );
  }
}
