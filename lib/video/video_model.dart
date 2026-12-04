import 'dart:io';

import 'package:video_player/video_player.dart';

import '../media/media_source.dart';

class VideoModel {
  VideoModel(MediaSource source)
    : controller = switch (source.type) {
        MediaSourceType.asset => VideoPlayerController.asset(source.location),
        MediaSourceType.file => VideoPlayerController.file(
          File(source.location),
        ),
        MediaSourceType.network => VideoPlayerController.networkUrl(
          Uri.parse(source.location),
        ),
      };

  final VideoPlayerController controller;
}
