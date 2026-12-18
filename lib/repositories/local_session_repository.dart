import 'dart:typed_data';
import 'package:drift/drift.dart' show Variable;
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
  LocalSessionRepository(this._db, {this.owner = 'guest'});
  LocalSessionRepository scoped(String id) =>
      LocalSessionRepository(_db, owner: id);
  final String owner;
  void Function()? onChange;
  int revision = 0;
  void _changed() {
    revision++;
    onChange?.call();
  }

  void _check(String id) {
    if (id != owner) throw StateError('Akun berbeda');
  }

  Future<void> _queue() => _db.customStatement(
    'CREATE TABLE IF NOT EXISTS pending_delete(owner TEXT, kind TEXT, id TEXT, PRIMARY KEY(owner,kind,id))',
  );
  Future<List<Map<String, dynamic>>> pending() async {
    await _queue();
    return (await _db.customSelect('SELECT * FROM pending_delete').get())
        .map((r) => r.data)
        .where((r) => r['owner'] == owner)
        .toList();
  }

  Future<void> acknowledge(String kind, String id) => _db.customStatement(
    'DELETE FROM pending_delete WHERE owner=? AND kind=? AND id=?',
    [owner, kind, id],
  );
  Future<void> _remove(String kind, String id) async {
    await _db.transaction(() async {
      await _queue();
      final task = kind == 'tasks';
      final exists = task
          ? (await getTasks()).any((r) => r.id == id)
          : (await getSessions()).any((r) => r.id == id);
      if (!exists) return;
      if (!owner.startsWith('local-') && owner != 'guest') {
        await _db.customStatement(
          'INSERT OR IGNORE INTO pending_delete VALUES(?,?,?)',
          [owner, kind, id],
        );
      }
      if (task) {
        await _db.deleteTask(id);
      } else {
        await _db.deleteSession(id);
      }
    });
    _changed();
  }

  Future<void> merge(
    List<PomodoroSession> sessions,
    List<TaskItem> tasks,
    int expected, {
    bool fullSnapshot = false,
  }) => _db.transaction(() async {
    if (revision != expected) return;
    final removed = (await pending()).map((r) => r['id']).toSet();
    if (fullSnapshot) {
      final sessionIds = sessions.map((s) => s.id).toSet();
      final taskIds = tasks.map((t) => t.id).toSet();
      for (final row in await getSessions()) {
        if (row.synced && !sessionIds.contains(row.id)) {
          await _db.deleteSession(row.id);
        }
      }
      for (final row in await getTasks()) {
        if (row.synced && !taskIds.contains(row.id)) {
          await _db.deleteTask(row.id);
        }
      }
    }
    for (final s in sessions) {
      _check(s.userId);
      if (!removed.contains(s.id)) await _db.upsertSession(_rowFromSession(s));
    }
    for (final t in tasks) {
      _check(t.userId);
      if (!removed.contains(t.id)) await _db.upsertTask(_rowFromTask(t));
    }
  });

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
  Stream<List<PomodoroSession>> watchSessions() => _db.watchSessions().map(
    (rows) =>
        rows.where((r) => r.userId == owner).map(_sessionFromRow).toList(),
  );

  @override
  Future<List<PomodoroSession>> getSessions() async =>
      (await _db.getSessionsOnce())
          .where((r) => r.userId == owner)
          .map(_sessionFromRow)
          .toList();

  @override
  Future<void> saveSession(PomodoroSession item) async {
    _check(item.userId);
    await _db.transaction(() async {
      await _queue();
      await acknowledge('pomodoro_sessions', item.id);
      await _db.upsertSession(_rowFromSession(item.copyWith(synced: false)));
    });
    _changed();
  }

  @override
  Future<void> deleteSession(String id) => _remove('pomodoro_sessions', id);

  @override
  Future<List<PomodoroSession>> getUnsyncedSessions() async =>
      (await _db.getUnsyncedSessions())
          .where((r) => r.userId == owner)
          .map(_sessionFromRow)
          .toList();

  @override
  Future<void> markSessionSynced(String id, {int? expected}) => _db.transaction(
    () async {
      if (expected != null && revision != expected) return;
      final rows = await getSessions();
      final target = rows.where((s) => s.id == id).firstOrNull;
      if (target != null) {
        await _db.upsertSession(_rowFromSession(target.copyWith(synced: true)));
      }
    },
  );

  // --- Tugas ---
  @override
  Stream<List<TaskItem>> watchTasks() => _db.watchTasks().map(
    (rows) => rows.where((r) => r.userId == owner).map(_taskFromRow).toList(),
  );

  @override
  Future<List<TaskItem>> getTasks() async => (await _db.getTasksOnce())
      .where((r) => r.userId == owner)
      .map(_taskFromRow)
      .toList();

  @override
  Future<void> saveTask(TaskItem item) async {
    _check(item.userId);
    await _db.transaction(() async {
      await _queue();
      await acknowledge('tasks', item.id);
      await _db.upsertTask(_rowFromTask(item.copyWith(synced: false)));
    });
    _changed();
  }

  @override
  Future<void> deleteTask(String id) => _remove('tasks', id);

  @override
  Future<List<TaskItem>> getUnsyncedTasks() async =>
      (await _db.getUnsyncedTasks())
          .where((r) => r.userId == owner)
          .map(_taskFromRow)
          .toList();

  @override
  Future<void> markTaskSynced(String id, {int? expected}) =>
      _db.transaction(() async {
        if (expected != null && revision != expected) return;
        final rows = await getTasks();
        final target = rows.where((t) => t.id == id).firstOrNull;
        if (target != null) {
          await _db.upsertTask(_rowFromTask(target.copyWith(synced: true)));
        }
      });

  Future<void> _photos() => _db.customStatement(
    'CREATE TABLE IF NOT EXISTS photos(owner TEXT PRIMARY KEY, data BLOB)',
  );
  Future<Uint8List?> photo() async {
    await _photos();
    final row = await _db
        .customSelect(
          'SELECT data FROM photos WHERE owner=?',
          variables: [Variable.withString(owner)],
        )
        .getSingleOrNull();
    return row?.readNullable<Uint8List>('data');
  }

  Future<void> savePhoto(Uint8List? data) async {
    await _photos();
    if (data == null) {
      await _db.customStatement('DELETE FROM photos WHERE owner=?', [owner]);
    } else {
      await _db.customStatement('INSERT OR REPLACE INTO photos VALUES(?,?)', [
        owner,
        data,
      ]);
    }
  }
}
