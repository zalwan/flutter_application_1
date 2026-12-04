import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../media/player_widgets.dart';
import 'video_view_model.dart';

class VideoPage extends StatefulWidget {
  const VideoPage({super.key});

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  final _viewModel = VideoViewModel();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Video Player')),
    body: ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final vm = _viewModel;
        final playback = vm.playback;
        final player = vm.controller;
        final playing = playback?.isPlaying ?? false;
        final initialized = playback?.isInitialized ?? false;
        final theme = Theme.of(context);
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: ColoredBox(
                color: const Color(0xFF102B39),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Center(
                    child: initialized && player != null
                        ? AspectRatio(
                            aspectRatio: playback!.aspectRatio,
                            child: VideoPlayer(player),
                          )
                        : const Icon(
                            Icons.ondemand_video_outlined,
                            size: 62,
                            color: Color(0xFFB8DCE9),
                          ),
                  ),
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
            Text(switch (playback) {
              _ when vm.busy || playback?.isBuffering == true =>
                'Memuat video…',
              VideoPlayerValue(isCompleted: true) => 'Pemutaran selesai',
              VideoPlayerValue(isPlaying: true) => 'Sedang diputar',
              VideoPlayerValue(isInitialized: true) => 'Dijeda',
              _ => 'Siap diputar',
            }),
            const SizedBox(height: 20),
            PlaybackProgress(
              position: playback?.position ?? Duration.zero,
              duration: playback?.duration ?? Duration.zero,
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
            Text('Sumber video', style: theme.textTheme.titleMedium),
            const SizedBox(height: 5),
            MediaSourceButtons(
              isAudio: false,
              onSelect: vm.busy ? null : vm.select,
              example: VideoViewModel.example,
            ),
          ],
        );
      },
    ),
  );
}
