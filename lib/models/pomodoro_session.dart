import 'timer_mode.dart';

/// Satu sesi Pomodoro yang selesai (data murni, bisa dikirim ke Supabase).
class PomodoroSession {
  const PomodoroSession({
    required this.id,
    required this.userId,
    required this.mode,
    required this.plannedDurationSeconds,
    required this.actualDurationSeconds,
    required this.completed,
    required this.finishedAt,
    this.latitude,
    this.longitude,
    this.locationLabel,
    this.synced = false,
  });

  final String id;
  final String userId;
  final TimerMode mode;
  final int plannedDurationSeconds;
  final int actualDurationSeconds;
  final bool completed;
  final DateTime finishedAt;

  /// Koordinat GPS saat sesi dimulai (syarat fitur GPS pada UAS).
  final double? latitude;
  final double? longitude;
  final String? locationLabel;

  /// true bila sudah ter-push ke Supabase (local-first sync).
  final bool synced;

  bool get isFocus => mode == TimerMode.focus;

  Map<String, dynamic> toSupabaseJson() => {
    'id': id,
    'user_id': userId,
    'mode': mode.storageKey,
    'planned_duration_seconds': plannedDurationSeconds,
    'actual_duration_seconds': actualDurationSeconds,
    'completed': completed,
    'finished_at': finishedAt.toUtc().toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'location_label': locationLabel,
  };

  factory PomodoroSession.fromSupabaseJson(Map<String, dynamic> json) {
    return PomodoroSession(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      mode: TimerMode.fromStorageKey(json['mode']?.toString()),
      plannedDurationSeconds:
          (json['planned_duration_seconds'] as num?)?.toInt() ?? 0,
      actualDurationSeconds:
          (json['actual_duration_seconds'] as num?)?.toInt() ?? 0,
      completed: json['completed'] as bool? ?? false,
      finishedAt:
          DateTime.tryParse(json['finished_at']?.toString() ?? '') ??
          DateTime.now(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      locationLabel: json['location_label']?.toString(),
      synced: true,
    );
  }

  PomodoroSession copyWith({bool? synced}) {
    return PomodoroSession(
      id: id,
      userId: userId,
      mode: mode,
      plannedDurationSeconds: plannedDurationSeconds,
      actualDurationSeconds: actualDurationSeconds,
      completed: completed,
      finishedAt: finishedAt,
      latitude: latitude,
      longitude: longitude,
      locationLabel: locationLabel,
      synced: synced ?? this.synced,
    );
  }
}
