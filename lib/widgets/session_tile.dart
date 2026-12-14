import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/pomodoro_session.dart';

String formatDurationShort(Duration duration) {
  final totalSeconds = duration.inSeconds;
  if (totalSeconds < 60) return '${totalSeconds}d';
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return seconds == 0 ? '${minutes}m' : '${minutes}m ${seconds}d';
}

/// Baris riwayat sesi untuk ListView (mendukung Dismissible + hapus).
class SessionTile extends StatelessWidget {
  const SessionTile({
    super.key,
    required this.session,
    this.onDelete,
    this.onTap,
  });

  final PomodoroSession session;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final modeColor = session.mode.color;
    final dateLabel = DateFormat(
      'EEEE, d MMM yyyy • HH:mm',
      'id_ID',
    ).format(session.finishedAt);
    final durationLabel = formatDurationShort(
      Duration(seconds: session.actualDurationSeconds),
    );

    final tile = Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: modeColor.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: Icon(
            session.isFocus ? Icons.center_focus_strong : Icons.coffee,
            color: modeColor,
            size: 22,
          ),
        ),
        title: Text(
          session.mode.label,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          [
            dateLabel,
            if (session.locationLabel != null) session.locationLabel!,
            session.synced ? 'Tersinkron' : 'Lokal saja',
          ].join('\n'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              durationLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: modeColor,
              ),
            ),
            Icon(
              session.completed ? Icons.check_circle : Icons.skip_next,
              size: 16,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );

    if (onDelete == null) return tile;

    return Dismissible(
      key: ValueKey(session.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.only(right: 24),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: scheme.error,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => onDelete?.call(),
      child: tile,
    );
  }
}
