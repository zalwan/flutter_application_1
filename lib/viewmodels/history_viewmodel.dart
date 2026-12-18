import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/pomodoro_session.dart';
import '../models/timer_mode.dart';
import '../repositories/session_repository.dart';

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel(this._repository) {
    _subscription = _repository.watchSessions().listen((sessions) {
      _sessions = sessions;
      notifyListeners();
    });
  }

  final SessionRepository _repository;
  late final StreamSubscription<List<PomodoroSession>> _subscription;

  List<PomodoroSession> _sessions = [];

  List<PomodoroSession> get sessions => _sessions;

  List<PomodoroSession> get focusSessions =>
      _sessions.where((s) => s.mode == TimerMode.focus).toList();

  int get totalFocusSessions => focusSessions.length;

  Duration get totalFocusDuration => focusSessions.fold(
    Duration.zero,
    (sum, s) => sum + Duration(seconds: s.actualDurationSeconds),
  );

  Duration get todayFocusDuration {
    final now = DateTime.now();
    return focusSessions
        .where(
          (s) =>
              s.finishedAt.year == now.year &&
              s.finishedAt.month == now.month &&
              s.finishedAt.day == now.day,
        )
        .fold(
          Duration.zero,
          (sum, s) => sum + Duration(seconds: s.actualDurationSeconds),
        );
  }

  List<int> get last7DaysFocusMinutes {
    final now = DateTime.now();
    return List<int>.generate(7, (i) {
      final day = DateTime(now.year, now.month, now.day - (6 - i));
      final total = focusSessions
          .where(
            (s) =>
                s.finishedAt.year == day.year &&
                s.finishedAt.month == day.month &&
                s.finishedAt.day == day.day,
          )
          .fold<int>(0, (sum, s) => sum + s.actualDurationSeconds);
      return (total / 60).round();
    });
  }

  Future<void> deleteSession(PomodoroSession session) {
    return _repository.deleteSession(session.id);
  }

  Future<void> restoreSession(PomodoroSession session) {
    return _repository.saveSession(session);
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
