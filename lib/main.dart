import 'package:flutter/material.dart';

import 'audio/audio_page.dart';
import 'maps/maps_page.dart';
import 'video/video_page.dart';

void main() => runApp(const MyApp());

const ink = Color(0xFF142C35);
const paper = Color(0xFFF5F3EC);
const teal = Color(0xFF006553);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ruang Media',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: teal),
        scaffoldBackgroundColor: paper,
        appBarTheme: const AppBarTheme(
          backgroundColor: paper,
          foregroundColor: ink,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [ink, Color(0xFF204E4B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.graphic_eq, color: Color(0xFFF0C980)),
                    const SizedBox(height: 23),
                    const Text(
                      'PRAKTIKUM PERTEMUAN 13',
                      style: TextStyle(
                        color: Color(0xFFABD6C9),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.55,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ruang Media',
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Multimedia dan lokasi di Flutter',
                      style: TextStyle(color: Color(0xFFE0F1EB)),
                    ),
                    const SizedBox(height: 21),
                    const Divider(color: Color(0xFF659089)),
                    const SizedBox(height: 10),
                    const Text(
                      'RIZAL SURYAWAN',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      '241011750067  •  04SIFE002',
                      style: TextStyle(color: Color(0xFFABD6C9)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 26),
            Text(
              'Modul praktikum',
              style: theme.textTheme.titleLarge?.copyWith(
                color: ink,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const ModuleTile(
              title: 'Audio Player',
              subtitle: 'Putar, jeda, dan hentikan audio',
              icon: Icons.headphones,
              tint: Color(0xFFF3E4C4),
              page: AudioPage(),
            ),
            const ModuleTile(
              title: 'Video Player',
              subtitle: 'Putar dan jeda video',
              icon: Icons.ondemand_video_outlined,
              tint: Color(0xFFDCE9F1),
              page: VideoPage(),
            ),
            const ModuleTile(
              title: 'Maps & GPS',
              subtitle: 'Lihat posisi di peta dan koordinat',
              icon: Icons.map_outlined,
              tint: Color(0xFFD9ECE2),
              page: MapsPage(),
            ),
          ],
        ),
      ),
    );
  }
}

class ModuleTile extends StatelessWidget {
  const ModuleTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.page,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final Widget page;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: tint,
          foregroundColor: ink,
          child: Icon(icon),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(
          context,
        ).push<void>(MaterialPageRoute(builder: (_) => page)),
      ),
    );
  }
}
