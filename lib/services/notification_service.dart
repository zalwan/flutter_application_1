import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Notifikasi lokal terjadwal saat sesi Pomodoro selesai.
///
/// Waktu selesai sudah diketahui di perangkat sejak tombol Start ditekan,
/// karena itu notifikasi lokal (bukan FCM) adalah mekanisme yang tepat:
/// tanpa server, tanpa internet, dan tetap muncul saat app di-background.
class NotificationService {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const int sessionNotificationId = 1001;
  static const String channelId = 'pomodoro_session';
  static const String channelName = 'Sesi Pomodoro';

  bool _initialized = false;

  Future<void> init({void Function(String? payload)? onTap}) async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      } catch (_) {
        // Fallback ke zona waktu perangkat bila database tidak punya entri.
      }

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const settings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          onTap?.call(response.payload);
        },
      );
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService.init gagal: $e');
    }
  }

  /// Minta izin POST_NOTIFICATIONS (Android 13+).
  ///
  /// Dipanggil secara kontekstual saat tombol Start pertama ditekan,
  /// bukan saat aplikasi dibuka — sesuai best practice Android.
  Future<bool> requestPermission() async {
    if (!_initialized) await init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    try {
      return await android.requestNotificationsPermission() ?? true;
    } catch (_) {
      return false;
    }
  }

  /// Jadwalkan notifikasi tepat di [finishAt] (zonedSchedule).
  Future<void> scheduleSessionFinished({
    required DateTime finishAt,
    required String title,
    required String body,
    bool exact = true,
  }) async {
    if (!_initialized) await init();
    final scheduled = tz.TZDateTime.from(finishAt, tz.local);
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Pengingat sesi Pomodoro selesai',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    try {
      await _plugin.zonedSchedule(
        id: sessionNotificationId,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'session_finished',
      );
    } on PlatformException {
      // Exact alarm ditolak sistem (Android 14+): coba mode tidak persis.
      if (exact) {
        await scheduleSessionFinished(
          finishAt: finishAt,
          title: title,
          body: body,
          exact: false,
        );
      }
    } catch (_) {
      // Abaikan kegagalan penjadwalan; timer foreground tetap bekerja.
    }
  }

  Future<void> cancelSessionNotification() async {
    try {
      await _plugin.cancel(id: sessionNotificationId);
    } catch (_) {
      // Tidak ada yang perlu dibatalkan.
    }
  }
}
