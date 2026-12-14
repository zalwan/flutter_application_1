import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task_item.dart';
import '../viewmodels/task_viewmodel.dart';

/// Menu Tugas: CRUD dinamis (tambah, edit, centang, hapus).
class TasksView extends StatelessWidget {
  const TasksView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<TaskViewModel>();
    final all = vm.tasks;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTaskForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tugas baru'),
      ),
      body: all.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.task_alt_rounded,
                      size: 72,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Belum ada tugas',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tekan tombol Tugas baru untuk menambahkan tugas '
                      'belajarmu, misalnya "Review Mobile Programming".',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(top: 12, bottom: 96),
              itemCount: all.length,
              itemBuilder: (context, index) {
                final task = all[index];
                return _TaskTile(task: task);
              },
            ),
    );
  }

  Future<void> _showTaskForm(BuildContext context, {TaskItem? editing}) async {
    final vm = context.read<TaskViewModel>();
    final titleController = TextEditingController(text: editing?.title ?? '');
    final notesController = TextEditingController(text: editing?.notes ?? '');
    var estimated = editing?.estimatedPomodoros ?? 1;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocalState) => AlertDialog(
          title: Text(editing == null ? 'Tugas baru' : 'Ubah tugas'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titleController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Nama tugas',
                    hintText: 'cth. Belajar Flutter MVVM',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: notesController,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Estimasi Pomodoro'),
                    const Spacer(),
                    IconButton(
                      onPressed: estimated > 1
                          ? () => setLocalState(() => estimated--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '$estimated',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    IconButton(
                      onPressed: estimated < 12
                          ? () => setLocalState(() => estimated++)
                          : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final title = titleController.text.trim();
                if (title.isEmpty) return;
                if (editing == null) {
                  await vm.addTask(
                    title: title,
                    notes: notesController.text,
                    estimatedPomodoros: estimated,
                  );
                } else {
                  await vm.updateTask(
                    editing.copyWith(
                      title: title,
                      notes: notesController.text.trim(),
                      estimatedPomodoros: estimated,
                    ),
                  );
                }
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.task});

  final TaskItem task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vm = context.read<TaskViewModel>();
    final progress = task.estimatedPomodoros <= 0
        ? 0.0
        : (task.completedPomodoros / task.estimatedPomodoros).clamp(0.0, 1.0);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        leading: Checkbox(
          value: task.isDone,
          onChanged: (_) => vm.toggleDone(task),
        ),
        title: Text(
          task.title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            decoration: task.isDone
                ? TextDecoration.lineThrough
                : TextDecoration.none,
            color: task.isDone ? scheme.onSurfaceVariant : null,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (task.notes.isNotEmpty) Text(task.notes),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${task.completedPomodoros}/${task.estimatedPomodoros} sesi',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        trailing: Wrap(
          spacing: 2,
          children: [
            IconButton(
              tooltip: 'Tambah 1 sesi selesai',
              onPressed: () => vm.incrementPomodoro(task),
              icon: const Icon(Icons.add_task_rounded, size: 20),
            ),
            IconButton(
              tooltip: 'Ubah',
              onPressed: () =>
                  TasksView()._showTaskForm(context, editing: task),
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            IconButton(
              tooltip: 'Hapus',
              onPressed: () => _confirmDelete(context, task),
              icon: const Icon(Icons.delete_outline, size: 20),
              color: scheme.error,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, TaskItem task) async {
    final vm = context.read<TaskViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text('Tugas "${task.title}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await vm.deleteTask(task);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Tugas "${task.title}" dihapus.')));
  }
}
