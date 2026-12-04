import 'package:flutter/material.dart';

import '../media/player_widgets.dart';
import 'audio_view_model.dart';

class AudioPage extends StatefulWidget {
  const AudioPage({super.key});

  @override
  State<AudioPage> createState() => _AudioPageState();
}

class _AudioPageState extends State<AudioPage> {
  final _viewModel = AudioViewModel();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Audio Player')),
    body: ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final vm = _viewModel;
        final playing = vm.status == AudioStatus.playing;
        final canStop = playing || vm.status == AudioStatus.paused;
        final theme = Theme.of(context);
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Container(
              height: 204,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF152E36), Color(0xFF2A6158)],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Center(
                child: Icon(
                  Icons.graphic_eq,
                  size: 92,
                  color: Color(0xFFF4D08F),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              vm.source.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(switch (vm.status) {
              AudioStatus.ready => vm.busy ? 'Memuat audio…' : 'Siap diputar',
              AudioStatus.playing => 'Sedang diputar',
              AudioStatus.paused => 'Dijeda',
              AudioStatus.stopped => 'Dihentikan',
              AudioStatus.complete => 'Pemutaran selesai',
            }),
            const SizedBox(height: 20),
            PlaybackProgress(
              position: vm.position,
              duration: vm.duration,
              playing: playing,
            ),
            const SizedBox(height: 13),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: vm.busy || playing ? null : vm.play,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Play'),
                ),
                OutlinedButton.icon(
                  onPressed: vm.busy || !playing ? null : vm.pause,
                  icon: const Icon(Icons.pause_rounded),
                  label: const Text('Pause'),
                ),
                OutlinedButton.icon(
                  onPressed: vm.busy || !canStop ? null : vm.stop,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text('Stop'),
                ),
              ],
            ),
            if (vm.error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(),
            ),
            Text('Sumber audio', style: theme.textTheme.titleMedium),
            const SizedBox(height: 5),
            MediaSourceButtons(
              isAudio: true,
              onSelect: vm.busy ? null : vm.select,
              example: AudioViewModel.example,
            ),
          ],
        );
      },
    ),
  );
}
