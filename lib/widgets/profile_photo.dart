import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import '../repositories/local_session_repository.dart';

class ProfilePhoto extends StatefulWidget {
  const ProfilePhoto({super.key, required this.owner, required this.cloud});
  final String owner;
  final bool cloud;
  @override
  State<ProfilePhoto> createState() => _ProfilePhotoState();
}

class _ProfilePhotoState extends State<ProfilePhoto> {
  Uint8List? photo;
  bool busy = true;
  String get path => '${widget.owner}/avatar';
  StorageFileApi get bucket =>
      Supabase.instance.client.storage.from('ritme-avatars');
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final local = context.read<LocalSessionRepository>();
    try {
      photo = await local.photo();
      if (widget.cloud) {
        try {
          photo = await bucket.download(path);
        } on StorageException catch (e) {
          if (e.statusCode != '404' && e.error != 'not_found') rethrow;
          photo = null;
        }
        await local.savePhoto(photo);
      }
    } catch (_) {
      debugPrint('Foto cloud tidak tersedia');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit(ImageSource? source) async {
    final local = context.read<LocalSessionRepository>();
    setState(() => busy = true);
    try {
      Uint8List? bytes;
      String mime = 'image/jpeg';
      if (source != null) {
        final file = await ImagePicker().pickImage(
          source: source,
          maxWidth: 800,
          maxHeight: 800,
          imageQuality: 82,
        );
        if (file == null || !mounted) return;
        bytes = await file.readAsBytes();
        if (bytes.length > 2097152 || bytes.length < 8) {
          throw const FormatException();
        }
        if (bytes.first == 137) {
          mime = 'image/png';
        } else if (bytes.first != 255) {
          throw const FormatException();
        }
      }
      if (!mounted) return;
      if (widget.cloud) {
        if (bytes == null) {
          await bucket.remove([path]);
        } else {
          await bucket.uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(upsert: true, contentType: mime),
          );
        }
      }
      await local.savePhoto(bytes);
      photo = bytes;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is FormatException
                  ? 'Pilih JPG atau PNG hingga 2 MB.'
                  : 'Foto gagal disimpan. Periksa izin dan koneksi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      CircleAvatar(
        radius: 44,
        backgroundImage: photo == null ? null : MemoryImage(photo!),
        child: photo == null
            ? const Icon(Icons.person_rounded, size: 44)
            : null,
      ),
      if (busy)
        const LinearProgressIndicator()
      else
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => edit(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Kamera'),
            ),
            TextButton.icon(
              onPressed: () => edit(ImageSource.gallery),
              icon: const Icon(Icons.photo_outlined),
              label: const Text('Galeri'),
            ),
            if (photo != null)
              IconButton(
                tooltip: 'Hapus foto',
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Hapus foto profil?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('Batal'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Hapus'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && mounted) await edit(null);
                },
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
    ],
  );
}
