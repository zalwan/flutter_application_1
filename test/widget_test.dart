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
}
