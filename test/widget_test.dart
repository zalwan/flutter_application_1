import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/media/player_widgets.dart';

void main() {
  testWidgets('home shows student identity and opens the audio module', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('RIZAL SURYAWAN'), findsOneWidget);
    expect(find.textContaining('241011750067'), findsOneWidget);
    await tester.tap(find.text('Audio Player'));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets(
    'video accepts a direct HTTPS source and explains invalid input',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.tap(find.text('Video Player'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('URL'), 150);
      await tester.tap(find.text('URL'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'invalid');
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      expect(find.text('Masukkan URL HTTPS yang valid.'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        'https://example.org/video/klip.mp4',
      );
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      expect(find.text('klip.mp4'), findsOneWidget);
    },
  );

  testWidgets('maps waits for an explicit request before checking GPS', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.scrollUntilVisible(find.text('Maps & GPS'), 100);
    await tester.tap(find.text('Maps & GPS'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Lokasi saya'),
      120,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Lokasi saya'), findsOneWidget);
    expect(
      find.text('Izin lokasi diminta saat tombol ditekan.'),
      findsOneWidget,
    );
    expect(find.text('Latitude'), findsNothing);
  });

  testWidgets('elapsed time remains visible when total duration is unknown', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PlaybackProgress(
            position: Duration(seconds: 6),
            duration: Duration.zero,
          ),
        ),
      ),
    );
    expect(find.text('00:06'), findsOneWidget);
    expect(find.text('--:--'), findsOneWidget);
  });
}
