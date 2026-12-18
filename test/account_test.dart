import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:uas_rizal/data/app_database.dart';
import 'package:uas_rizal/models/task_item.dart';
import 'package:uas_rizal/repositories/local_session_repository.dart';

void main() {
  test('CRUD, isolasi akun, konflik sinkronisasi dan antrean hapus', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final a = LocalSessionRepository(db, owner: 'a');
    final b = a.scoped('b');
    final task = TaskItem(
      id: 't',
      userId: 'a',
      title: 'UAS',
      notes: '',
      isDone: false,
      createdAt: DateTime(2026),
    );
    await a.saveTask(task);
    expect(await b.watchTasks().first, isEmpty);
    await expectLater(b.saveTask(task), throwsStateError);
    await b.deleteTask(task.id);
    expect((await a.getTasks()).single.title, 'UAS');
    final version = a.revision;
    await a.saveTask(task.copyWith(isDone: true));
    await a.markTaskSynced(task.id, expected: version);
    await a.merge([], [task], version);
    expect((await a.getUnsyncedTasks()).single.isDone, isTrue);
    await a.deleteTask(task.id);
    await a.merge([], [task], a.revision);
    expect(await a.getTasks(), isEmpty);
    expect(await b.pending(), isEmpty);
    expect((await a.scoped('a').pending()).single['id'], 't');
    await a.acknowledge('tasks', 't');
    expect(await a.pending(), isEmpty);
    await a.saveTask(task);
    await a.markTaskSynced(task.id);
    await a.merge([], [], a.revision, fullSnapshot: true);
    expect(await a.getTasks(), isEmpty);
    await a.savePhoto(Uint8List.fromList([1, 2]));
    expect(await b.photo(), isNull);
    expect(await a.photo(), [1, 2]);
    await a.savePhoto(null);
    expect(await a.photo(), isNull);
  });
}
