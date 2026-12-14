import 'package:flutter/foundation.dart';

import '../models/timer_settings.dart';
import '../repositories/settings_repository.dart';
import 'timer_viewmodel.dart';

/// ViewModel pengaturan: muat/simpan ke SharedPreferences dan
/// teruskan perubahan durasi ke [TimerViewModel].
class SettingsViewModel extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  SettingsViewModel({
    required SettingsRepository repository,
    required TimerViewModel timerViewModel,
  }) : _repository = repository,
       _timerViewModel = timerViewModel {
    _settings = _repository.load();
  }

  final SettingsRepository _repository;
  final TimerViewModel _timerViewModel;

  TimerSettings _settings = const TimerSettings();

  TimerSettings get settings => _settings;

  Future<void> update(TimerSettings next) async {
    _settings = next;
    await _repository.save(next);
    _timerViewModel.applySettings(next);
    notifyListeners();
  }
}
