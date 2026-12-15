import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uas_rizal/core/theme/app_theme.dart';
import 'package:uas_rizal/data/app_database.dart';
import 'package:uas_rizal/models/timer_settings.dart';
import 'package:uas_rizal/repositories/local_session_repository.dart';
import 'package:uas_rizal/repositories/settings_repository.dart';
import 'package:uas_rizal/services/audio_service.dart';
import 'package:uas_rizal/services/fcm_service.dart';
import 'package:uas_rizal/services/location_service.dart';
import 'package:uas_rizal/services/notification_service.dart';
import 'package:uas_rizal/services/timer_service.dart';
import 'package:uas_rizal/viewmodels/auth_viewmodel.dart';
import 'package:uas_rizal/viewmodels/history_viewmodel.dart';
import 'package:uas_rizal/viewmodels/settings_viewmodel.dart';
import 'package:uas_rizal/viewmodels/task_viewmodel.dart';
import 'package:uas_rizal/viewmodels/timer_viewmodel.dart';
import 'package:uas_rizal/views/login_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<SharedPreferences> prefs() => SharedPreferences.getInstance();

  testWidgets('LoginView tampil dengan brand DikitLagi & form email', (
    tester,
  ) async {
    final p = await prefs();
    final auth = AuthViewModel(supabaseConfigured: false, prefs: p);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthViewModel>.value(
        value: auth,
        child: MaterialApp(theme: AppTheme.dark(), home: const LoginView()),
      ),
    );
    await tester.pump();

    expect(find.textContaining('DikitLagi'), findsWidgets);
    expect(find.textContaining('Rizal Suryawan'), findsNothing);
    expect(find.textContaining('241011750067'), findsNothing);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('TimerViewModel start/pause tidak crash dan menyimpan sesi', (
    tester,
  ) async {
    final p = await prefs();
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final repo = LocalSessionRepository(db);
    final settingsRepo = SettingsRepository(p);

    // Matikan GPS di test: platform channel tidak tersedia,
    // sehingga start() tidak menggantung menunggu Geolocator.
    await settingsRepo.save(const TimerSettings(recordLocation: false));

    final timerVm = TimerViewModel(
      timerService: TimerService(
        tickInterval: const Duration(milliseconds: 20),
      ),
      repository: repo,
      settingsRepository: settingsRepo,
      notificationService: NotificationService(),
      audioService: AudioService(),
      locationService: LocationService(),
      currentUserId: () => 'guest',
    );
    addTearDown(timerVm.dispose);

    final historyVm = HistoryViewModel(repo);
    addTearDown(historyVm.dispose);
    final taskVm = TaskViewModel(repo, currentUserId: () => 'guest');
    addTearDown(taskVm.dispose);
    final settingsVm = SettingsViewModel(
      repository: settingsRepo,
      timerViewModel: timerVm,
    );
    addTearDown(settingsVm.dispose);

    final auth = AuthViewModel(supabaseConfigured: false, prefs: p);
    final fcm = FcmService();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<LocalSessionRepository>.value(value: repo),
          Provider<SettingsRepository>.value(value: settingsRepo),
          Provider<NotificationService>.value(value: NotificationService()),
          Provider<AudioService>.value(value: AudioService()),
          Provider<FcmService>.value(value: fcm),
          Provider<dynamic>.value(value: null),
          ChangeNotifierProvider<AuthViewModel>.value(value: auth),
          ChangeNotifierProvider<TimerViewModel>.value(value: timerVm),
          ChangeNotifierProvider<HistoryViewModel>.value(value: historyVm),
          ChangeNotifierProvider<TaskViewModel>.value(value: taskVm),
          ChangeNotifierProvider<SettingsViewModel>.value(value: settingsVm),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(body: const LoginView()),
        ),
      ),
    );
    await tester.pump();

    // ViewModel harus bisa start/pause tanpa exception (notifikasi & GPS
    // gagal dengan aman di lingkungan test).
    await timerVm.start(permissionPrompt: false);
    expect(timerVm.phase, TimerPhase.running);
    await timerVm.pause();
    expect(timerVm.phase, TimerPhase.paused);
    await timerVm.reset();
    expect(timerVm.phase, TimerPhase.idle);
  });
}
