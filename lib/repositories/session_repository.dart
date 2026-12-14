import '../models/pomodoro_session.dart';
import '../models/task_item.dart';

/// Kontrak data aplikasi: ViewModel tidak perlu tahu data datang
/// dari Drift lokal atau dari Supabase cloud.
abstract interface class SessionRepository {
  Stream<List<PomodoroSession>> watchSessions();

  Future<List<PomodoroSession>> getSessions();

  Future<void> saveSession(PomodoroSession session);

  Future<void> deleteSession(String id);

  Future<List<PomodoroSession>> getUnsyncedSessions();

  Future<void> markSessionSynced(String id);

  Stream<List<TaskItem>> watchTasks();

  Future<List<TaskItem>> getTasks();

  Future<void> saveTask(TaskItem task);

  Future<void> deleteTask(String id);

  Future<List<TaskItem>> getUnsyncedTasks();

  Future<void> markTaskSynced(String id);
}
