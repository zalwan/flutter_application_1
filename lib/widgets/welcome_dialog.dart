import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _welcomeSeenKey = 'ritme.welcomeSeen';

/// Membungkus halaman utama agar dialog selamat datang dipanggil
/// dari context yang berada di bawah Navigator MaterialApp.
class WelcomeGate extends StatefulWidget {
  const WelcomeGate({super.key, required this.prefs, required this.child});

  final SharedPreferences prefs;
  final Widget child;

  @override
  State<WelcomeGate> createState() => _WelcomeGateState();
}

class _WelcomeGateState extends State<WelcomeGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showWelcomeDialogIfNeeded(context, widget.prefs);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Tampilkan dialog selamat datang sekali saat aplikasi pertama dibuka.
Future<void> showWelcomeDialogIfNeeded(
  BuildContext context,
  SharedPreferences prefs,
) async {
  if (prefs.getBool(_welcomeSeenKey) ?? false) return;
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      icon: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.asset(
          'assets/icon/app_icon.png',
          width: 56,
          height: 56,
          fit: BoxFit.cover,
        ),
      ),
      title: const Text('Selamat datang di Ritme'),
      content: const Text(
        'Fokus, jeda, dan selesaikan tugasmu dengan ritme yang tepat.\n\n'
        'Mulai sesi fokus, atur durasi sesuai kebutuhan, lalu pantau '
        'progres belajarmu di menu Riwayat.',
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Mulai'),
        ),
      ],
    ),
  );

  await prefs.setBool(_welcomeSeenKey, true);
}
