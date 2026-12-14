import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/settings_viewmodel.dart';

/// Menu Pengaturan: durasi, auto-start, suara, getaran, dan lokasi GPS.
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<SettingsViewModel>();
    final settings = vm.settings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _SectionTitle('Durasi (menit)'),
        _DurationSlider(
          label: 'Fokus',
          value: settings.focusMinutes,
          min: 1,
          max: 90,
          onChanged: (value) =>
              vm.update(settings.copyWith(focusMinutes: value.round())),
        ),
        _DurationSlider(
          label: 'Istirahat pendek',
          value: settings.shortBreakMinutes,
          min: 1,
          max: 30,
          onChanged: (value) =>
              vm.update(settings.copyWith(shortBreakMinutes: value.round())),
        ),
        _DurationSlider(
          label: 'Istirahat panjang',
          value: settings.longBreakMinutes,
          min: 1,
          max: 60,
          onChanged: (value) =>
              vm.update(settings.copyWith(longBreakMinutes: value.round())),
        ),
        _DurationSlider(
          label: 'Interval istirahat panjang (setiap … sesi)',
          value: settings.longBreakInterval,
          min: 2,
          max: 8,
          divisions: 6,
          onChanged: (value) =>
              vm.update(settings.copyWith(longBreakInterval: value.round())),
        ),
        const SizedBox(height: 8),
        _SectionTitle('Otomatisasi'),
        _SwitchTile(
          title: 'Mulai istirahat otomatis',
          subtitle: 'Langsung masuk mode istirahat setelah fokus selesai',
          value: settings.autoStartBreaks,
          onChanged: (value) =>
              vm.update(settings.copyWith(autoStartBreaks: value)),
        ),
        _SwitchTile(
          title: 'Mulai fokus otomatis',
          subtitle: 'Langsung fokus lagi setelah istirahat selesai',
          value: settings.autoStartPomodoros,
          onChanged: (value) =>
              vm.update(settings.copyWith(autoStartPomodoros: value)),
        ),
        const SizedBox(height: 8),
        _SectionTitle('Sesi selesai & privasi'),
        _SwitchTile(
          title: 'Bunyi selesai',
          subtitle: 'Putar ding.wav saat sesi berakhir',
          value: settings.soundOnFinish,
          onChanged: (value) =>
              vm.update(settings.copyWith(soundOnFinish: value)),
        ),
        _SwitchTile(
          title: 'Getar saat selesai',
          subtitle: 'Notifikasi lokal tetap terjadwal di waktu selesai',
          value: settings.vibrateOnFinish,
          onChanged: (value) =>
              vm.update(settings.copyWith(vibrateOnFinish: value)),
        ),
        _SwitchTile(
          title: 'Catat lokasi GPS',
          subtitle: 'Simpan koordinat saat sesi dimulai (menu Riwayat)',
          value: settings.recordLocation,
          onChanged: (value) =>
              vm.update(settings.copyWith(recordLocation: value)),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Perubahan durasi diterapkan saat timer dalam keadaan idle. '
              'Pengaturan tersimpan otomatis di perangkat.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _DurationSlider extends StatelessWidget {
  const _DurationSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '$value mnt',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            Slider(
              value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: divisions ?? (max - min),
              label: '$value',
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: SwitchListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
