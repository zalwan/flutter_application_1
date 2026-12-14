import 'package:flutter/material.dart';

/// Indikator siklus: titik-titik yang terisi seiring sesi fokus selesai.
/// Menggunakan [AnimatedContainer] agar perubahan ukuran/warna halus.
class SessionDots extends StatelessWidget {
  const SessionDots({super.key, required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (total <= 0) return const SizedBox.shrink();
    final safeCompleted = completed.clamp(0, total);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List<Widget>.generate(total, (index) {
        final active = index < safeCompleted;
        final isCurrent = index == safeCompleted && completed < total;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutBack,
          margin: const EdgeInsets.symmetric(horizontal: 5),
          width: active || isCurrent ? 26 : 12,
          height: 12,
          decoration: BoxDecoration(
            color: active
                ? scheme.primary
                : (isCurrent
                      ? scheme.primary.withValues(alpha: 0.45)
                      : scheme.outlineVariant),
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }
}
