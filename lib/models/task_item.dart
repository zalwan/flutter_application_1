/// Tugas yang dikelola pada menu Tugas (CRUD dinamis).
class TaskItem {
  const TaskItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.notes,
    required this.isDone,
    required this.createdAt,
    this.estimatedPomodoros = 1,
    this.completedPomodoros = 0,
    this.synced = false,
  });

  final String id;
  final String userId;
  final String title;
  final String notes;
  final bool isDone;
  final DateTime createdAt;
  final int estimatedPomodoros;
  final int completedPomodoros;
  final bool synced;

  TaskItem copyWith({
    String? title,
    String? notes,
    bool? isDone,
    int? estimatedPomodoros,
    int? completedPomodoros,
    bool? synced,
  }) {
    return TaskItem(
      id: id,
      userId: userId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      isDone: isDone ?? this.isDone,
      createdAt: createdAt,
      estimatedPomodoros: estimatedPomodoros ?? this.estimatedPomodoros,
      completedPomodoros: completedPomodoros ?? this.completedPomodoros,
      synced: synced ?? this.synced,
    );
  }

  Map<String, dynamic> toSupabaseJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'notes': notes,
    'is_done': isDone,
    'estimated_pomodoros': estimatedPomodoros,
    'completed_pomodoros': completedPomodoros,
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  factory TaskItem.fromSupabaseJson(Map<String, dynamic> json) {
    return TaskItem(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      isDone: json['is_done'] as bool? ?? false,
      estimatedPomodoros: (json['estimated_pomodoros'] as num?)?.toInt() ?? 1,
      completedPomodoros: (json['completed_pomodoros'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      synced: true,
    );
  }
}
