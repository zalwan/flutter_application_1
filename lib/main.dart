import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/app_database.dart';
import 'repositories/local_session_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/supabase_session_repository.dart';
import 'services/audio_service.dart';
import 'services/fcm_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/timer_service.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/history_viewmodel.dart';
import 'viewmodels/settings_viewmodel.dart';
import 'viewmodels/task_viewmodel.dart';
import 'viewmodels/timer_viewmodel.dart';
import 'views/home_view.dart';
import 'views/login_view.dart';
import 'widgets/welcome_dialog.dart';

/// Composition root aplikasi Ritme.
///
/// Alur program:
/// 1. Inisialisasi binding, locale tanggal Indonesia, notifikasi lokal.
/// 2. Supabase & Firebase diinisialisasi *bila* kredensial tersedia:
///    tanpa kredensial aplikasi tetap berjalan penuh dalam mode demo lokal
///    (local-first), sehingga APK selalu bisa didemokan offline.
/// 3. Repository (Drift + SharedPreferences) dibuat, lalu ViewModel
///    di-inject ke View melalui [MultiProvider].
/// 4. Root widget memilih LoginView / HomeView berdasarkan sesi akun.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');

  final prefs = await SharedPreferences.getInstance();

  final supabaseConfigured = AppConstants.hasSupabaseConfig;
  if (supabaseConfigured) {
    await Supabase.initialize(
      url: AppConstants.supabaseUrlFromDefine,
      publishableKey: AppConstants.supabaseAnonKeyFromDefine,
    );
  }

  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (_) {
    // google-services.json belum tersedia: FCM nonaktif, app tetap jalan.
    firebaseReady = false;
  }

  final db = AppDatabase.local();
  final localRepository = LocalSessionRepository(db);
  final settingsRepository = SettingsRepository(prefs);

  final notificationService = NotificationService();
  await notificationService.init(onTap: (_) {});

  final audioService = AudioService();
  await audioService.init();

  final fcmService = FcmService();

  SupabaseSyncService? syncService;
  if (supabaseConfigured) {
    syncService = SupabaseSyncService(localRepository);
  }

  // Kirim token FCM ke Supabase untuk user yang sedang login.
  // Token bisa didapat sebelum login, jadi registration tidak hanya
  // bergantung pada onTokenRefresh saat init — lihat juga _AuthGate,
  // yang memanggil ulang saat userId berubah.
  Future<void> registerTokenForCurrentUser() async {
    final service = syncService;
    if (!supabaseConfigured || service == null) return;
    final token = fcmService.token ?? await fcmService.getToken();
    final authUser = Supabase.instance.client.auth.currentUser;
    if (token != null && authUser != null) {
      await service.registerDeviceToken(userId: authUser.id, token: token);
    }
  }

  if (firebaseReady) {
    await fcmService.init(
      onForegroundMessage: (message) =>
          notificationService.showFcmMessage(message),
      onTokenRefresh: (_) => registerTokenForCurrentUser(),
    );
  }

  final authViewModel = AuthViewModel(
    supabaseConfigured: supabaseConfigured,
    prefs: prefs,
  );
  await authViewModel.restoreSession();

  runApp(
    RitmeApp(
      prefs: prefs,
      localRepository: localRepository,
      settingsRepository: settingsRepository,
      notificationService: notificationService,
      audioService: audioService,
      fcmService: fcmService,
      authViewModel: authViewModel,
      syncService: syncService,
      onAuthChanged: registerTokenForCurrentUser,
      supabaseConfigured: supabaseConfigured,
    ),
  );
}

class RitmeApp extends StatelessWidget {
  const RitmeApp({
    super.key,
    required this.prefs,
    required this.localRepository,
    required this.settingsRepository,
    required this.notificationService,
    required this.audioService,
    required this.fcmService,
    required this.authViewModel,
    required this.syncService,
    required this.onAuthChanged,
    required this.supabaseConfigured,
  });

  final SharedPreferences prefs;
  final LocalSessionRepository localRepository;
  final SettingsRepository settingsRepository;
  final NotificationService notificationService;
  final AudioService audioService;
  final FcmService fcmService;
  final AuthViewModel authViewModel;
  final SupabaseSyncService? syncService;
  final Future<void> Function() onAuthChanged;
  final bool supabaseConfigured;

  @override
  Widget build(BuildContext context) {
    return _AccountScope(
      auth: authViewModel,
      builder: (owner) {
        final localRepository = this.localRepository.scoped(owner);
        final syncService =
            supabaseConfigured &&
                authViewModel.isSignedIn &&
                !authViewModel.isDemoMode
            ? SupabaseSyncService(localRepository)
            : null;
        return MultiProvider(
          key: ValueKey(owner),
          providers: [
            Provider<LocalSessionRepository>.value(value: localRepository),
            Provider<SettingsRepository>.value(value: settingsRepository),
            Provider<NotificationService>.value(value: notificationService),
            Provider<AudioService>.value(value: audioService),
            Provider<FcmService>.value(value: fcmService),
            Provider<SupabaseSyncService?>.value(value: syncService),
            ChangeNotifierProvider<AuthViewModel>.value(value: authViewModel),
            ChangeNotifierProvider<TimerViewModel>(
              create: (_) => TimerViewModel(
                timerService: TimerService(),
                repository: localRepository,
                settingsRepository: settingsRepository,
                notificationService: notificationService,
                audioService: audioService,
                locationService: LocationService(),
                currentUserId: () => owner,
              ),
            ),
            ChangeNotifierProvider<HistoryViewModel>(
              create: (_) => HistoryViewModel(localRepository),
            ),
            ChangeNotifierProvider<TaskViewModel>(
              create: (_) =>
                  TaskViewModel(localRepository, currentUserId: () => owner),
            ),
            ChangeNotifierProvider<SettingsViewModel>(
              create: (context) => SettingsViewModel(
                repository: settingsRepository,
                timerViewModel: context.read<TimerViewModel>(),
              ),
            ),
          ],
          child: _AuthGate(prefs: prefs, onAuthChanged: onAuthChanged),
        );
      },
    );
  }
}

/// Memilih layar login atau beranda berdasarkan status akun.
class _AuthGate extends StatefulWidget {
  const _AuthGate({required this.prefs, required this.onAuthChanged});

  final SharedPreferences prefs;
  final Future<void> Function() onAuthChanged;

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<SupabaseSyncService?>()?.sync();
    }
  }

  // Berubah bersama userId agar token FCM dikirim ulang saat login
  // sesudahnya (token mungkin sudah didapat sebelum login).
  String? _lastUserId;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();

    // Sinkronisasi local-first saat pengguna berhasil login ke Supabase.
    final syncService = context.read<SupabaseSyncService?>();
    if (syncService != null && auth.isSignedIn && !auth.isDemoMode) {
      final userId = auth.userId;
      if (userId != null) {
        if (_lastUserId != userId) {
          _lastUserId = userId;
          syncService.sync();
          widget.onAuthChanged();
        }
      }
    }

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: WelcomeGate(
        prefs: widget.prefs,
        child: auth.isSignedIn ? const HomeView() : const LoginView(),
      ),
    );
  }
}

class _AccountScope extends StatelessWidget {
  const _AccountScope({required this.auth, required this.builder});
  final AuthViewModel auth;
  final Widget Function(String) builder;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: auth,
    child: Selector<AuthViewModel, String>(
      selector: (_, a) => a.effectiveUserId,
      builder: (_, owner, _) => builder(owner),
    ),
  );
}
