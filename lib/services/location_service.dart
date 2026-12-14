import 'package:geolocator/geolocator.dart';

/// Hasil pengambilan lokasi (GPS) saat sesi dimulai.
class LocationSnapshot {
  const LocationSnapshot({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  String get label =>
      'Lat ${latitude.toStringAsFixed(4)}, '
      'Lng ${longitude.toStringAsFixed(4)}';
}

/// Mengambil posisi GPS untuk dicatat pada sesi Pomodoro.
class LocationService {
  Future<LocationSnapshot?> currentPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return LocationSnapshot(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      return null;
    }
  }
}
