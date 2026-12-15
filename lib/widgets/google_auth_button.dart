import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_viewmodel.dart';

/// Tombol login/register dengan akun Google (Supabase OAuth).
class GoogleAuthButton extends StatelessWidget {
  const GoogleAuthButton({super.key, this.label = 'Lanjut dengan Google'});

  final String label;

  Future<void> _continueWithGoogle(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    await auth.signInWithGoogle();
    if (!context.mounted) return;
    if (auth.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(auth.error!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: auth.isLoading ? null : () => _continueWithGoogle(context),
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
      icon: Text(
        'G',
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 18,
          color: scheme.primary,
        ),
      ),
      label: Text(label),
    );
  }
}
