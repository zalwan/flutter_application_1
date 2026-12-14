import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/pomodoro_session.dart';
import '../viewmodels/history_viewmodel.dart';
import '../widgets/session_tile.dart';

/// Menu Riwayat: ListView sesi Pomodoro dengan hapus (swipe + dialog).
class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<HistoryViewModel>();
    final sessions = vm.sessions;

    if (sessions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history_toggle_off_rounded,
                size: 72,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(height: 16),
              Text(
                'Belum ada riwayat',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Selesaikan sesi fokus pertamamu dari menu Fokus, '
                'lalu riwayatnya akan muncul di sini.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      itemCount: sessions.length,
      itemBuilder: (context, index) {
        final session = sessions[index];
        return SessionTile(
          session: session,
          onDelete: () => _confirmDelete(context, vm, session),
          onTap: () => _showDetail(context, session),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    HistoryViewModel vm,
    PomodoroSession session,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus sesi?'),
        content: Text(
          'Sesi ${session.mode.label} pukul '
          '${session.finishedAt.hour.toString().padLeft(2, '0')}:'
          '${session.finishedAt.minute.toString().padLeft(2, '0')} '
          'akan dihapus dari riwayat.',
        ),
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
    await vm.deleteSession(session);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Sesi dihapus dari riwayat.'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () => vm.restoreSession(session),
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, PomodoroSession session) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(session.mode.label),
        content: Text(
          'Durasi terencana: ${session.plannedDurationSeconds ~/ 60} menit\n'
          'Durasi aktual: ${formatDurationShort(Duration(seconds: session.actualDurationSeconds))}\n'
          'Status: ${session.completed ? 'Selesai penuh' : 'Dilewati / sebagian'}\n'
          'Lokasi GPS: ${session.locationLabel ?? '-'}\n'
          'Sinkronisasi: ${session.synced ? 'Sudah ke Supabase' : 'Baru di perangkat ini'}',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}
