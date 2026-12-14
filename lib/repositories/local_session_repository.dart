import '../data/app_database.dart';
import '../models/pomodoro_session.dart';
import '../models/task_item.dart';
import '../models/timer_mode.dart';
import 'session_repository.dart';

/// Implementasi [SessionRepository] berbasis Drift (SQLite lokal).
///
/// Inilah *sumber kebenaran* yang dibaca UI (local-first):
/// aplikasi selalu berfungsi penuh offline, Supabase hanya lapisan sync.
class LocalSessionRepository implements SessionRepository {
  LocalSessionRepository(this._db);

  final AppDatabase _db;

  // --- Mapping model <-> row ---
  PomodoroSession _sessionFromRow(SessionRow row) {
    return PomodoroSession(
      id: row.id,
      userId: row.userId,
      mode: TimerMode.fromStorageKey(row.mode),
      plannedDurationSeconds: row.plannedDurationSeconds,
      actualDurationSeconds: row.actualDurationSeconds,
      completed: row.completed,
      finishedAt: row.finishedAt,
      latitude: row.latitude,
      longitude: row.longitude,
      locationLabel: row.locationLabel,
      synced: row.synced,
    );
  }

  SessionRow _rowFromSession(PomodoroSession s) {
    return SessionRow(
      id: s.id,
      userId: s.userId,
      mode: s.mode.storageKey,
      plannedDurationSeconds: s.plannedDurationSeconds,
      actualDurationSeconds: s.actualDurationSeconds,
      completed: s.completed,
      finishedAt: s.finishedAt,
      latitude: s.latitude,
      longitude: s.longitude,
      locationLabel: s.locationLabel,
      synced: s.synced,
    );
  }

  TaskItem _taskFromRow(TaskRow row) {
    return TaskItem(
      id: row.id,
      userId: row.userId,
      title: row.title,
      notes: row.notes,
      isDone: row.isDone,
      createdAt: row.createdAt,
      estimatedPomodoros: row.estimatedPomodoros,
      completedPomodoros: row.completedPomodoros,
      synced: row.synced,
    );
  }

  TaskRow _rowFromTask(TaskItem t) {
    return TaskRow(
      id: t.id,
      userId: t.userId,
      title: t.title,
      notes: t.notes,
      isDone: t.isDone,
      createdAt: t.createdAt,
      estimatedPomodoros: t.estimatedPomodoros,
      completedPomodoros: t.completedPomodoros,
      synced: t.synced,
    );
  }

  // --- Sesi ---
  @override
  Stream<List<PomodoroSession>> watchSessions() =>
      _db.watchSessions().map((rows) => rows.map(_sessionFromRow).toList());

  @override
  Future<List<PomodoroSession>> getSessions() async =>
      (await _db.getSessionsOnce()).map(_sessionFromRow).toList();

  @override
  Future<void> saveSession(PomodoroSession session) =>
      _db.upsertSession(_rowFromSession(session));

  @override
  Future<void> deleteSession(String id) => _db.deleteSession(id);

  @override
  Future<List<PomodoroSession>> getUnsyncedSessions() async =>
      (await _db.getUnsyncedSessions()).map(_sessionFromRow).toList();

  @override
  Future<void> markSessionSynced(String id) async {
    final rows = await getSessions();
    final target = rows.where((s) => s.id == id).firstOrNull;
    if (target != null) {
      await _db.upsertSession(_rowFromSession(target.copyWith(synced: true)));
    }
  }

  // --- Tugas ---
  @override
  Stream<List<TaskItem>> watchTasks() =>
      _db.watchTasks().map((rows) => rows.map(_taskFromRow).toList());

  @override
  Future<List<TaskItem>> getTasks() async =>
      (await _db.getTasksOnce()).map(_taskFromRow).toList();

  @override
  Future<void> saveTask(TaskItem task) => _db.upsertTask(_rowFromTask(task));

  @override
  Future<void> deleteTask(String id) => _db.deleteTask(id);

  @override
  Future<List<TaskItem>> getUnsyncedTasks() async =>
      (await _db.getUnsyncedTasks()).map(_taskFromRow).toList();

  @override
  Future<void> markTaskSynced(String id) async {
    final rows = await getTasks();
    final target = rows.where((t) => t.id == id).firstOrNull;
    if (target != null) {
      await _db.upsertTask(_rowFromTask(target.copyWith(synced: true)));
    }
  }
}
