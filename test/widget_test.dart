import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/main.dart';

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
}
