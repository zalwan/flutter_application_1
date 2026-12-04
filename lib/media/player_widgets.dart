import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'media_source.dart';

class MediaSourceButtons extends StatelessWidget {
  const MediaSourceButtons({
    super.key,
    required this.isAudio,
    required this.onSelect,
    required this.example,
  });

  final bool isAudio;
  final ValueChanged<MediaSource>? onSelect;
  final MediaSource example;

  Future<void> _pickFile(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: isAudio ? FileType.audio : FileType.video,
      );
      if (!context.mounted || result == null) return;
      final file = result.files.single;
      if (file.path == null) {
        _showPickerError(context);
        return;
      }
      onSelect?.call(MediaSource.file(file.name, file.path!));
    } catch (_) {
      if (context.mounted) _showPickerError(context);
    }
  }

  void _showPickerError(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('File tidak dapat dibuka.')));
  }

  Future<void> _enterUrl(BuildContext context) async {
    final source = await showDialog<MediaSource>(
      context: context,
      builder: (_) => const _MediaUrlDialog(),
    );
    if (context.mounted && source != null) onSelect?.call(source);
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: onSelect == null ? null : () => _pickFile(context),
          icon: const Icon(Icons.folder_open_outlined),
          label: const Text('Pilih file'),
        ),
        OutlinedButton.icon(
          onPressed: onSelect == null ? null : () => _enterUrl(context),
          icon: const Icon(Icons.link),
          label: const Text('URL'),
        ),
        TextButton(
          onPressed: onSelect == null ? null : () => onSelect!(example),
          child: const Text('Contoh'),
        ),
      ],
    );
  }
}

class _MediaUrlDialog extends StatefulWidget {
  const _MediaUrlDialog();

  @override
  State<_MediaUrlDialog> createState() => _MediaUrlDialogState();
}

class _MediaUrlDialogState extends State<_MediaUrlDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final source = MediaSource.fromUrl(_controller.text);
    if (source == null) {
      setState(() => _error = 'Masukkan URL HTTPS yang valid.');
      return;
    }
    Navigator.pop(context, source);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Buka URL media'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.url,
        autofocus: true,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'URL langsung ke file',
          hintText: 'https://',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Buka')),
      ],
    );
  }
}

class PlaybackProgress extends StatelessWidget {
  const PlaybackProgress({
    super.key,
    required this.position,
    required this.duration,
    this.playing = false,
  });

  final Duration position;
  final Duration duration;
  final bool playing;

  String _format(Duration time) {
    final minutes = time.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = time.inSeconds.remainder(60).toString().padLeft(2, '0');
    return time.inHours == 0
        ? '$minutes:$seconds'
        : '${time.inHours}:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final hasDuration = duration > Duration.zero;
    final progress = hasDuration
        ? (position.inMicroseconds / duration.inMicroseconds).clamp(0.0, 1.0)
        : null;
    return Column(
      children: [
        LinearProgressIndicator(
          value: progress ?? (playing ? null : 0.0),
          minHeight: 7,
          borderRadius: BorderRadius.circular(8),
          semanticsLabel: 'Progres pemutaran',
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _format(position),
              semanticsLabel: 'Posisi ${_format(position)}',
            ),
            Text(
              hasDuration ? _format(duration) : '--:--',
              semanticsLabel: hasDuration
                  ? 'Durasi ${_format(duration)}'
                  : 'Durasi belum diketahui',
            ),
          ],
        ),
      ],
    );
  }
}
