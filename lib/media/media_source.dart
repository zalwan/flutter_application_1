enum MediaSourceType { asset, file, network }

class MediaSource {
  const MediaSource.asset(this.label, this.location)
    : type = MediaSourceType.asset;
  const MediaSource.file(this.label, this.location)
    : type = MediaSourceType.file;
  const MediaSource._network(this.label, this.location)
    : type = MediaSourceType.network;

  final String label;
  final String location;
  final MediaSourceType type;

  static MediaSource? fromUrl(String input) {
    final uri = Uri.tryParse(input.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return null;
    }

    final filename = uri.pathSegments.lastOrNull;
    final label = filename == null || filename.isEmpty ? uri.host : filename;
    return MediaSource._network(label, uri.toString());
  }
}
