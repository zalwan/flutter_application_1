import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:uas_rizal/views/home_view.dart';
import 'package:uas_rizal/views/register_view.dart';
import 'package:intl/date_symbol_data_local.dart';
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

class _SilentAudio extends Fake implements AudioService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<SharedPreferences> prefs() => SharedPreferences.getInstance();

  testWidgets('Dokumentasi layar Ritme', (tester) async {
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
      audioService: _SilentAudio(),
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

    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    await initializeDateFormatting('id_ID');
    await tester.runAsync(() async {
      for (final entry in {
        'Roboto': 'roboto-regular.ttf',
        'MaterialIcons': 'materialicons-regular.otf',
      }.entries) {
        final font = FontLoader(entry.key)
          ..addFont(
            Future.value(
              ByteData.sublistView(
                File(
                  '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/${entry.value}',
                ).readAsBytesSync(),
              ),
            ),
          );
        await font.load();
      }
    });
    final key = GlobalKey();
    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 2);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File(
          'docs/screenshots/ritme_$name.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
        img.dispose();
      });
    }

    for (final screen in <String, Widget>{
      'login': const LoginView(),
      'register': const RegisterView(),
      'fokus': const HomeView(),
    }.entries) {
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MultiProvider(
            providers: [
              Provider<LocalSessionRepository>.value(value: repo),
              Provider<SettingsRepository>.value(value: settingsRepo),
              Provider<NotificationService>.value(value: NotificationService()),
              Provider<AudioService>.value(value: _SilentAudio()),
              Provider<FcmService>.value(value: fcm),
              Provider<dynamic>.value(value: null),
              ChangeNotifierProvider<AuthViewModel>.value(value: auth),
              ChangeNotifierProvider<TimerViewModel>.value(value: timerVm),
              ChangeNotifierProvider<HistoryViewModel>.value(value: historyVm),
              ChangeNotifierProvider<TaskViewModel>.value(value: taskVm),
              ChangeNotifierProvider<SettingsViewModel>.value(
                value: settingsVm,
              ),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.dark(),
              key: ValueKey(screen.key),
              home: screen.value,
            ),
          ),
        ),
      );

      if (screen.key == 'login') {
        await tester.runAsync(
          () => precacheImage(
            const AssetImage('assets/icon/app_icon.png'),
            tester.element(find.byType(LoginView)),
          ),
        );
        await tester.pump();
      }
      await capture(screen.key);
    }
    for (final menu in ['Riwayat', 'Tugas', 'Profil', 'Setelan']) {
      await tester.tap(
        find
            .descendant(
              of: find.byType(NavigationBar),
              matching: find.text(menu),
            )
            .last,
      );
      await tester.pump(const Duration(milliseconds: 400));
      await capture(menu.toLowerCase());
      if (menu == 'Tugas') {
        await tester.tap(find.text('Tugas baru').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).first,
          'Latihan presentasi UAS',
        );
        await tester.enterText(
          find.byType(TextField).last,
          'Jelaskan alur MVVM dan CRUD',
        );
        await capture('form');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();
        await capture('hasil');
      }
    }
    await tester.pumpWidget(const SizedBox());
  });
}
