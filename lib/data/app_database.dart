import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Tabel sesi Pomodoro (cache lokal local-first).
@DataClassName('SessionRow')
class PomodoroSessions extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant('guest'))();
  TextColumn get mode => text()();
  IntColumn get plannedDurationSeconds => integer()();
  IntColumn get actualDurationSeconds => integer()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get finishedAt => dateTime()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  TextColumn get locationLabel => text().nullable()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tabel tugas (cache lokal local-first).
@DataClassName('TaskRow')
class TaskItems extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant('guest'))();
  TextColumn get title => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get estimatedPomodoros =>
      integer().withDefault(const Constant(1))();
  IntColumn get completedPomodoros =>
      integer().withDefault(const Constant(0))();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [PomodoroSessions, TaskItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Untuk production: SQLite file via drift_flutter.
  factory AppDatabase.local() => AppDatabase(driftDatabase(name: 'uas_rizal'));

  /// Untuk test: in-memory.
  factory AppDatabase.memory() =>
      AppDatabase(NativeDatabase.memory(logStatements: false));

  @override
  int get schemaVersion => 1;

  // --- Sesi ---
  Stream<List<SessionRow>> watchSessions() => (select(
    pomodoroSessions,
  )..orderBy([(t) => OrderingTerm.desc(t.finishedAt)])).watch();

  Future<List<SessionRow>> getSessionsOnce() => (select(
    pomodoroSessions,
  )..orderBy([(t) => OrderingTerm.desc(t.finishedAt)])).get();

  Future<void> upsertSession(SessionRow row) =>
      into(pomodoroSessions).insertOnConflictUpdate(row);

  Future<void> deleteSession(String id) =>
      (delete(pomodoroSessions)..where((t) => t.id.equals(id))).go();

  Future<List<SessionRow>> getUnsyncedSessions() =>
      (select(pomodoroSessions)..where((t) => t.synced.equals(false))).get();

  // --- Tugas ---
  Stream<List<TaskRow>> watchTasks() => (select(
    taskItems,
  )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Future<List<TaskRow>> getTasksOnce() => (select(
    taskItems,
  )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();

  Future<void> upsertTask(TaskRow row) =>
      into(taskItems).insertOnConflictUpdate(row);

  Future<void> deleteTask(String id) =>
      (delete(taskItems)..where((t) => t.id.equals(id))).go();

  Future<List<TaskRow>> getUnsyncedTasks() =>
      (select(taskItems)..where((t) => t.synced.equals(false))).get();
}
