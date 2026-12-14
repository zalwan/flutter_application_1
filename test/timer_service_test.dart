import 'package:flutter_test/flutter_test.dart';
import 'package:uas_rizal/services/timer_service.dart';

void main() {
  group('TimerService (anti-drift)', () {
    test('remaining berkurang seiring waktu berjalan', () async {
      final service = TimerService(
        tickInterval: const Duration(milliseconds: 20),
      );
      addTearDown(service.dispose);

      service.start(const Duration(seconds: 5));
      expect(service.isRunning, isTrue);
      expect(
        service.remaining.inMilliseconds,
        lessThanOrEqualTo(const Duration(seconds: 5).inMilliseconds),
      );

      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(service.remaining, lessThan(const Duration(seconds: 5)));
      expect(service.progress, lessThan(1.0));
    });

    test('pause membekukan sisa waktu, resume melanjutkan', () async {
      final service = TimerService(
        tickInterval: const Duration(milliseconds: 20),
      );
      addTearDown(service.dispose);

      service.start(const Duration(seconds: 10));
      await Future<void>.delayed(const Duration(milliseconds: 80));
      service.pause();
      final frozen = service.remaining;

      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(service.remaining, frozen);

      service.resume();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(service.remaining, lessThan(frozen));
    });

    test('selesai memancarkan onFinished tepat sekali', () async {
      final service = TimerService(
        tickInterval: const Duration(milliseconds: 10),
      );
      addTearDown(service.dispose);

      var finishedCount = 0;
      final sub = service.onFinished.listen((_) => finishedCount++);
      addTearDown(sub.cancel);

      service.start(const Duration(milliseconds: 150));
      await Future<void>.delayed(const Duration(milliseconds: 400));

      expect(finishedCount, 1);
      expect(service.remaining, Duration.zero);
    });

    test('reset mengembalikan sisa waktu ke nol', () async {
      final service = TimerService(
        tickInterval: const Duration(milliseconds: 20),
      );
      addTearDown(service.dispose);

      service.start(const Duration(seconds: 30));
      await Future<void>.delayed(const Duration(milliseconds: 60));
      service.reset();

      expect(service.isRunning, isFalse);
      expect(service.remaining, Duration.zero);
      expect(service.progress, 0);
    });
  });
}
