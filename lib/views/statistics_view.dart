import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/history_viewmodel.dart';
import '../widgets/session_tile.dart' show formatDurationShort;

/// Menu Statistik: total fokus, sesi hari ini, dan grafik 7 hari terakhir.
class StatisticsView extends StatelessWidget {
  const StatisticsView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vm = context.watch<HistoryViewModel>();
    final week = vm.last7DaysFocusMinutes;
    final maxMinutes = week.fold<int>(0, (a, b) => a > b ? a : b);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'Fokus hari ini',
                value: formatDurationShort(vm.todayFocusDuration),
                icon: Icons.today_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                title: 'Total sesi fokus',
                value: '${vm.totalFocusSessions}',
                icon: Icons.center_focus_strong,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _StatCard(
          title: 'Total waktu fokus',
          value: formatDurationShort(vm.totalFocusDuration),
          icon: Icons.timer_outlined,
          wide: true,
        ),
        const SizedBox(height: 24),
        Text(
          '7 hari terakhir',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Menit fokus per hari (hari ini di kanan).',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 170,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List<Widget>.generate(7, (index) {
              final minutes = week[index];
              final fraction = maxMinutes == 0 ? 0.0 : minutes / maxMinutes;
              final isToday = index == 6;
              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      minutes == 0 ? '0' : '$minutes',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isToday
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: fraction),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          height: 8 + 110 * value,
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: isToday
                                ? scheme.primary
                                : scheme.primary.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _dayInitial(index),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline, color: scheme.secondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    vm.totalFocusSessions == 0
                        ? 'Mulai sesi fokus pertamamu untuk melihat statistik mingguan di sini.'
                        : 'Konsistensi kecil setiap hari mengalahkan sesi panjang yang jarang. Pertahankan ritmenya!',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _dayInitial(int indexFromTodayMinus6) {
    final now = DateTime.now();
    final day = DateTime(
      now.year,
      now.month,
      now.day - (6 - indexFromTodayMinus6),
    );
    const initials = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
    return initials[day.weekday % 7];
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    this.wide = false,
  });

  final String title;
  final String value;
  final IconData icon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: scheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style:
                  (wide
                          ? theme.textTheme.headlineSmall
                          : theme.textTheme.titleLarge)
                      ?.copyWith(fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}
