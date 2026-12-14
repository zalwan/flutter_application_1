import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/timer_mode.dart';
import '../viewmodels/timer_viewmodel.dart';
import '../widgets/control_buttons.dart';
import '../widgets/progress_ring.dart';
import '../widgets/session_dots.dart';

String _formatClock(Duration duration) {
  final totalSeconds = duration.inSeconds;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

/// Layar utama Pomodoro: ring progress besar + kontrol + indikator siklus.
///
/// Animasi diturunkan dari state ViewModel (`remaining`, `mode`, `phase`),
/// bukan menjadi sumber state itu sendiri.
class TimerView extends StatelessWidget {
  const TimerView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vm = context.watch<TimerViewModel>();
    final modeColor = vm.mode.color;
    final locked =
        vm.phase == TimerPhase.running || vm.phase == TimerPhase.paused;

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.55),
          radius: 1.25,
          colors: [modeColor.withValues(alpha: 0.20), Colors.transparent],
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            SegmentedButton<TimerMode>(
              segments: const [
                ButtonSegment(value: TimerMode.focus, label: Text('Fokus')),
                ButtonSegment(
                  value: TimerMode.shortBreak,
                  label: Text('Istirahat'),
                ),
                ButtonSegment(
                  value: TimerMode.longBreak,
                  label: Text('Panjang'),
                ),
              ],
              selected: {vm.mode},
              onSelectionChanged: locked
                  ? null
                  : (selection) => vm.selectMode(selection.first),
              showSelectedIcon: false,
            ),
            const SizedBox(height: 28),
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: vm.progress, end: vm.progress),
                duration: const Duration(milliseconds: 220),
                curve: Curves.linear,
                builder: (context, animatedProgress, child) {
                  return SizedBox(
                    width: 300,
                    height: 300,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(300, 300),
                          painter: ProgressRingPainter(
                            progress: animatedProgress,
                            color: modeColor,
                            trackColor: scheme.surfaceContainerHighest,
                            strokeWidth: 14,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: Text(
                                vm.mode.label.toUpperCase(),
                                key: ValueKey(vm.mode),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: modeColor,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.2,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _formatClock(vm.remaining),
                              style: theme.textTheme.displayLarge?.copyWith(
                                fontSize: 76,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              child: Text(
                                switch (vm.phase) {
                                  TimerPhase.running =>
                                    vm.finishLabel ?? 'Sedang berjalan…',
                                  TimerPhase.paused => 'Jeda — tekan lanjutkan',
                                  TimerPhase.finished =>
                                    'Sesi selesai. Kerja bagus!',
                                  TimerPhase.idle => 'Tekan mulai untuk fokus',
                                },
                                key: ValueKey(vm.phase),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 26),
            SessionDots(
              completed: vm.completedPomodoros,
              total: vm.settings.longBreakInterval,
            ),
            const SizedBox(height: 30),
            AnimatedScale(
              scale: vm.isFinished ? 1.06 : 1.0,
              duration: const Duration(milliseconds: 450),
              curve: Curves.elasticOut,
              child: ControlButtons(
                phase: vm.phase,
                onIntent: (intent) {
                  switch (intent) {
                    case 'start':
                      if (vm.isPaused) {
                        vm.resume();
                      } else {
                        vm.start();
                      }
                    case 'pause':
                      vm.pause();
                    case 'reset':
                      vm.reset();
                    case 'skip':
                      vm.skip();
                  }
                },
              ),
            ),
            const SizedBox(height: 18),
            if (vm.notice != null)
              Center(
                child: Text(
                  vm.notice!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
