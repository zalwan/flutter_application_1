import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Handler pesan FCM saat app di-background/terminated.
/// Harus berupa fungsi top-level agar dapat dipanggil platform.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint(
    'FCM background: ${message.messageId} ${message.notification?.title}',
  );
}

/// Firebase Cloud Messaging: token perangkat + handler foreground/background.
///
/// Tanpa `google-services.json`, service ini tidak aktif (isAvailable=false)
/// dan aplikasi tetap berjalan penuh — tidak ada crash saat build/demo.
class FcmService {
  FcmService([FirebaseMessaging? messaging]) : _messagingOverride = messaging;

  static const String announcementTopic = 'pengumuman';

  final FirebaseMessaging? _messagingOverride;

  /// Diakses lazy: di test / tanpa Firebase, instance tidak dibuat
  /// sehingga konstruktor tidak pernah melempar exception.
  FirebaseMessaging get _messaging =>
      _messagingOverride ?? FirebaseMessaging.instance;

  bool _available = false;
  String? _token;

  bool get isAvailable => _available;
  String? get token => _token;

  /// Panggil setelah Firebase.initializeApp() berhasil di main().
  ///
  /// [onForegroundMessage] menerima pesan saat app terbuka; [onTokenRefresh]
  /// dipanggil untuk token awal dan setiap refresh. Pendaftar token ke
  /// Supabase ditangani main() lewat callback ini + saat login berubah.
  Future<void> init({
    void Function(RemoteMessage message)? onForegroundMessage,
    void Function(String token)? onTokenRefresh,
  }) async {
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('FCM: izin notifikasi ditolak pengguna.');
        _available = false;
        return;
      }

      // ignore: deprecated_member_use
      _token = await _messaging.getToken();
      _available = _token != null;
      if (_token != null) {
        await _subscribeAnnouncementTopic();
        onTokenRefresh?.call(_token!);
      }

      // ignore: deprecated_member_use
      _messaging.onTokenRefresh.listen((newToken) {
        _token = newToken;
        _available = true;
        _subscribeAnnouncementTopic();
        onTokenRefresh?.call(newToken);
      });

      FirebaseMessaging.onMessage.listen((message) {
        debugPrint(
          'FCM foreground: ${message.notification?.title} / ${message.notification?.body}',
        );
        onForegroundMessage?.call(message);
      });

      // Pesan yang membuka app dari terminated state.
      final initial = await _messaging.getInitialMessage();
      if (initial != null) {
        debugPrint('FCM opened app from terminated: ${initial.messageId}');
      }

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        debugPrint('FCM opened app from background: ${message.messageId}');
      });
    } catch (e) {
      debugPrint('FCM tidak aktif (google-services.json belum ada?): $e');
      _available = false;
    }
  }

  Future<String?> getToken() async {
    if (_token != null) return _token;
    if (!_available) return null;
    try {
      // ignore: deprecated_member_use
      _token = await _messaging.getToken();
      return _token;
    } catch (_) {
      return null;
    }
  }

  /// Berlangganan topik pengumuman agar pengguna menerima broadcast FCM
  /// (misalnya pesan selamat datang/pengumuman dari Firebase Console).
  Future<void> _subscribeAnnouncementTopic() async {
    try {
      await _messaging.subscribeToTopic(announcementTopic);
      debugPrint('FCM: subscribed to topic $announcementTopic');
    } catch (e) {
      debugPrint('FCM: gagal subscribe topik $announcementTopic: $e');
    }
  }
}
