import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'maps_view_model.dart';

class MapsPage extends StatefulWidget {
  const MapsPage({super.key});

  @override
  State<MapsPage> createState() => _MapsPageState();
}

class _MapsPageState extends State<MapsPage> {
  final _viewModel = MapsViewModel();
  final _mapController = MapController();
  final _tileLayer = TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'id.ac.unpam.rizal.pertemuan13',
    maxNativeZoom: 19,
  );

  Future<void> _locate() async {
    final location = await _viewModel.locate();
    if (mounted && location != null) _mapController.move(location, 16);
  }

  Future<void> _openSettings() async {
    final opened = await _viewModel.openSettings();
    if (!mounted || opened) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Buka pengaturan Android secara manual.')),
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Maps & GPS')),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final location = _viewModel.location;
          final status = _viewModel.status;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  height: 372,
                  child: FlutterMap(
                    mapController: _mapController,
                    options: const MapOptions(
                      initialCenter: LatLng(-6.31, 106.76),
                      initialZoom: 12,
                      minZoom: 3,
                      maxZoom: 19,
                      backgroundColor: Color(0xFFDDEAE2),
                      interactionOptions: InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                    ),
                    children: [
                      _tileLayer,
                      if (location != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: location,
                              width: 50,
                              height: 50,
                              alignment: Alignment.topCenter,
                              child: const Icon(
                                Icons.location_on,
                                semanticLabel: 'Lokasi saya',
                                color: Color(0xFFB32A1B),
                                size: 48,
                                shadows: [
                                  Shadow(color: Colors.white, blurRadius: 6),
                                ],
                              ),
                            ),
                          ],
                        ),
                      SimpleAttributionLayer.singleLink(
                        text: '© OpenStreetMap contributors',
                        onTap: () => launchUrl(
                          Uri.https('www.openstreetmap.org', '/copyright'),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Posisi perangkat',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              if (location case final point?) _Coordinates(point: point),
              if (location == null)
                Text(switch (status) {
                  LocationStatus.idle =>
                    'Izin lokasi diminta saat tombol ditekan.',
                  LocationStatus.loading => 'Mencari posisi perangkat…',
                  LocationStatus.serviceDisabled =>
                    'Lokasi perangkat nonaktif. Aktifkan dari pengaturan.',
                  LocationStatus.denied =>
                    'Izin lokasi ditolak. Ketuk Lokasi saya untuk meminta izin lagi.',
                  LocationStatus.deniedForever =>
                    'Aktifkan izin lokasi Ruang Media dari pengaturan aplikasi.',
                  LocationStatus.timedOut =>
                    'Posisi belum ditemukan. Coba lagi saat sinyal lokasi lebih baik.',
                  LocationStatus.failed =>
                    'Lokasi gagal diperoleh. Silakan coba lagi.',
                  LocationStatus.ready => '',
                }),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: status == LocationStatus.loading
                        ? null
                        : _locate,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Lokasi saya'),
                  ),
                  if (status == LocationStatus.serviceDisabled ||
                      status == LocationStatus.deniedForever)
                    OutlinedButton(
                      onPressed: _openSettings,
                      child: const Text('Buka pengaturan'),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Coordinates extends StatelessWidget {
  const _Coordinates({required this.point});

  final LatLng point;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 20,
      runSpacing: 8,
      children: [
        for (final (label, value) in [
          ('Latitude', point.latitude),
          ('Longitude', point.longitude),
        ])
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              Text(
                value.toStringAsFixed(6),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
