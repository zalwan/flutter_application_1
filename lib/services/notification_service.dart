import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

const String timerActionPortName = 'ritme_notification_actions';

/// Handler background untuk aksi notifikasi (Jeda/Lanjutkan/Lewati).
@pragma('vm:entry-point')
void notificationBackgroundResponseHandler(NotificationResponse response) {
  final actionId = response.actionId;
  if (actionId == null) return;
  final port = IsolateNameServer.lookupPortByName(timerActionPortName);
  port?.send(actionId);
}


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
  static const int fcmNotificationId = 1002;
  static const int timerNotificationId = 1003;
  static const String channelId = 'pomodoro_session';
  static const String channelName = 'Sesi Pomodoro';
  static const String timerChannelId = 'pomodoro_timer_v2';
  static const String timerChannelName = 'Timer Berjalan';
  static const String oldTimerChannelId = 'pomodoro_timer';

  bool _initialized = false;
  ReceivePort? _timerActionPort;

  Future<void> Function(String actionId, String? payload)? _timerActionHandler;

  /// Daftarkan handler aksi notifikasi timer (Jeda/Lanjutkan/Lewati).
  void setTimerActionHandler(
    Future<void> Function(String actionId, String? payload)? handler,
  ) {
    _timerActionHandler = handler;
  }

  void _setupTimerActionPort() {
    if (_timerActionPort != null) return;
    final port = ReceivePort();
    _timerActionPort = port;
    IsolateNameServer.removePortNameMapping(timerActionPortName);
    IsolateNameServer.registerPortWithName(port.sendPort, timerActionPortName);
    port.listen((message) {
      if (message is! String) return;
      final handler = _timerActionHandler;
      if (handler != null) handler(message, null);
    });
  }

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
          final actionId = response.actionId;
          final handler = _timerActionHandler;
          if (actionId != null && handler != null) {
            handler(actionId, response.payload);
            return;
          }
          onTap?.call(response.payload);
        },
        onDidReceiveBackgroundNotificationResponse:
            notificationBackgroundResponseHandler,
      );
      _setupTimerActionPort();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.deleteNotificationChannel(channelId: oldTimerChannelId);
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: 'Pesan FCM dan pengingat sesi Pomodoro',
          importance: Importance.high,
        ),
      );
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          timerChannelId,
          timerChannelName,
          description: 'Status hitung mundur sesi yang sedang berjalan',
          importance: Importance.defaultImportance,
          playSound: false,
          enableVibration: false,
          showBadge: false,
        ),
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

  /// Tampilkan pesan FCM yang tiba saat app foreground sebagai notifikasi
  /// lokal (channel yang sama, tanpa suara khusus).
  ///
  /// Tanpa ini, pesan foreground hanya ter-log di `FcmService.onMessage`
  /// dan tidak terlihat pengguna. Pesan data-only memakai `data.title/body`.
  Future<void> showFcmMessage(RemoteMessage message) async {
    if (!_initialized) await init();
    final title =
        message.notification?.title ?? message.data['title']?.toString() ?? 'Pesan baru';
    final body =
        message.notification?.body ?? message.data['body']?.toString() ?? '';
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Pesan FCM dan pengingat sesi Pomodoro',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    try {
      await _plugin.show(
        id: fcmNotificationId,
        title: title,
        body: body,
        notificationDetails: details,
        payload: 'fcm_message',
      );
    } catch (e) {
      debugPrint('NotificationService.showFcmMessage gagal: $e');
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

  /// Tampilkan notifikasi ongoing di expanded status bar dengan hitung mundur
  /// native Android (chronometer countdown) sampai [finishAt].
  Future<void> showTimerCountdown({
    required String modeLabel,
    required DateTime finishAt,
    required String body,
  }) async {
    if (!_initialized) await init();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        timerChannelId,
        timerChannelName,
        channelDescription: 'Status hitung mundur sesi yang sedang berjalan',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        showWhen: true,
        when: finishAt.millisecondsSinceEpoch,
        usesChronometer: true,
        chronometerCountDown: true,
        visibility: NotificationVisibility.public,
        playSound: false,
        enableVibration: false,
        actions: const [
          AndroidNotificationAction(
            'pause',
            'Jeda',
            cancelNotification: false,
          ),
          AndroidNotificationAction(
            'skip',
            'Lewati',
            cancelNotification: false,
          ),
        ],
      ),
    );
    try {
      await _plugin.show(
        id: timerNotificationId,
        title: 'Sesi $modeLabel berjalan',
        body: body,
        notificationDetails: details,
        payload: 'timer_running',
      );
    } catch (e) {
      debugPrint('NotificationService.showTimerCountdown gagal: $e');
    }
  }

  /// Tampilkan notifikasi ongoing statis saat timer dijeda.
  Future<void> showTimerPaused({
    required String modeLabel,
    required Duration remaining,
  }) async {
    if (!_initialized) await init();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        timerChannelId,
        timerChannelName,
        channelDescription: 'Status hitung mundur sesi yang sedang berjalan',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        showWhen: false,
        visibility: NotificationVisibility.public,
        playSound: false,
        enableVibration: false,
        actions: const [
          AndroidNotificationAction(
            'resume',
            'Lanjutkan',
            cancelNotification: false,
          ),
          AndroidNotificationAction(
            'skip',
            'Lewati',
            cancelNotification: false,
          ),
        ],
      ),
    );
    try {
      await _plugin.show(
        id: timerNotificationId,
        title: 'Sesi $modeLabel dijeda',
        body: 'Sisa waktu ${_formatClock(remaining)}',
        notificationDetails: details,
        payload: 'timer_paused',
      );
    } catch (e) {
      debugPrint('NotificationService.showTimerPaused gagal: $e');
    }
  }

  Future<void> cancelTimerNotification() async {
    try {
      await _plugin.cancel(id: timerNotificationId);
    } catch (_) {
      // Tidak ada yang perlu dibatalkan.
    }
  }

  String _formatClock(Duration duration) {
    final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
  }
}
