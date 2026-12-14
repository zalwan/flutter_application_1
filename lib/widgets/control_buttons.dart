import 'package:flutter/material.dart';

import '../viewmodels/timer_viewmodel.dart';

/// Tombol utama Start/Pause/Resume dengan transisi ikon halus
/// ([AnimatedSwitcher]) + tombol Reset & Skip.
class ControlButtons extends StatelessWidget {
  const ControlButtons({
    super.key,
    required this.phase,
    required this.onIntent,
  });

  final TimerPhase phase;

  /// intent: 'start' | 'pause' | 'resume' | 'reset' | 'skip' | 'again'
  final void Function(String intent) onIntent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isRunning = phase == TimerPhase.running;

    final Widget mainIcon = switch (phase) {
      TimerPhase.running => const Icon(Icons.pause_rounded, size: 34),
      _ => const Icon(Icons.play_arrow_rounded, size: 34),
    };

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Reset
        IconButton.filledTonal(
          tooltip: 'Reset',
          onPressed: phase == TimerPhase.idle ? null : () => onIntent('reset'),
          icon: const Icon(Icons.restart_alt_rounded),
          style: IconButton.styleFrom(
            fixedSize: const Size(52, 52),
            backgroundColor: scheme.surfaceContainerHighest,
          ),
        ),
        const SizedBox(width: 18),
        // Start / Pause / Resume
        ElevatedButton(
          onPressed: () => onIntent(isRunning ? 'pause' : 'start'),
          style: ElevatedButton.styleFrom(
            fixedSize: const Size(76, 76),
            shape: const CircleBorder(),
            padding: EdgeInsets.zero,
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            elevation: 6,
            shadowColor: scheme.primary.withValues(alpha: 0.45),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, animation) {
              return ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            child: KeyedSubtree(
              key: ValueKey<String>(phase.name),
              child: mainIcon,
            ),
          ),
        ),
        const SizedBox(width: 18),
        // Skip
        IconButton.filledTonal(
          tooltip: 'Lewati sesi',
          onPressed: phase == TimerPhase.idle ? null : () => onIntent('skip'),
          icon: const Icon(Icons.skip_next_rounded),
          style: IconButton.styleFrom(
            fixedSize: const Size(52, 52),
            backgroundColor: scheme.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }
}
