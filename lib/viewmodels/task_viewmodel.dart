import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/task_item.dart';
import '../repositories/session_repository.dart';

/// ViewModel CRUD tugas: stream Drift -> UI dinamis.
class TaskViewModel extends ChangeNotifier {
  TaskViewModel(
    this._repository, {
    Uuid? uuid,
    String Function()? currentUserId,
  }) : _uuid = uuid ?? const Uuid(),
       _currentUserId = currentUserId ?? (() => 'guest') {
    _subscription = _repository.watchTasks().listen((tasks) {
      _tasks = tasks;
      notifyListeners();
    });
  }

  final SessionRepository _repository;
  final Uuid _uuid;
  final String Function() _currentUserId;
  late final StreamSubscription<List<TaskItem>> _subscription;

  List<TaskItem> _tasks = [];

  List<TaskItem> get tasks => _tasks;
  List<TaskItem> get activeTasks => _tasks.where((t) => !t.isDone).toList();
  List<TaskItem> get doneTasks => _tasks.where((t) => t.isDone).toList();

  Future<void> addTask({
    required String title,
    String notes = '',
    int estimatedPomodoros = 1,
  }) async {
    final task = TaskItem(
      id: _uuid.v4(),
      userId: _currentUserId(),
      title: title.trim(),
      notes: notes.trim(),
      isDone: false,
      createdAt: DateTime.now(),
      estimatedPomodoros: estimatedPomodoros.clamp(1, 12),
    );
    await _repository.saveTask(task);
  }

  Future<void> updateTask(TaskItem task) => _repository.saveTask(task);

  Future<void> toggleDone(TaskItem task) =>
      _repository.saveTask(task.copyWith(isDone: !task.isDone));

  Future<void> incrementPomodoro(TaskItem task) => _repository.saveTask(
    task.copyWith(completedPomodoros: task.completedPomodoros + 1),
  );

  Future<void> deleteTask(TaskItem task) => _repository.deleteTask(task.id);

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
