import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pomodoro_session.dart';
import '../models/task_item.dart';
import 'session_repository.dart';

/// Sinkronisasi lokal -> Supabase (local-first).
///
/// Drift tetap menjadi sumber kebenaran yang dibaca UI. Repository ini
/// hanya mendorong data yang belum tersinkron (`synced = false`) ke
/// PostgREST dan menarik data cloud terbaru ke Drift.
class SupabaseSyncService {
  SupabaseSyncService(this._local);

  final SessionRepository _local;

  SupabaseClient get _client => Supabase.instance.client;

  /// Push sesi & tugas yang belum tersinkron ke Supabase.
  Future<int> pushUnsynced() async {
    var pushed = 0;
    try {
      final sessions = await _local.getUnsyncedSessions();
      for (final session in sessions) {
        await _client
            .from('pomodoro_sessions')
            .upsert(session.toSupabaseJson());
        await _local.markSessionSynced(session.id);
        pushed++;
      }

      final tasks = await _local.getUnsyncedTasks();
      for (final task in tasks) {
        await _client.from('tasks').upsert(task.toSupabaseJson());
        await _local.markTaskSynced(task.id);
        pushed++;
      }
    } catch (e) {
      debugPrint('SupabaseSyncService.pushUnsynced gagal: $e');
    }
    return pushed;
  }

  /// Tarik sesi & tugas dari Supabase ke Drift lokal.
  Future<void> pullFromCloud({required String userId}) async {
    try {
      final sessionRows = await _client
          .from('pomodoro_sessions')
          .select()
          .eq('user_id', userId)
          .order('finished_at', ascending: false)
          .limit(200);
      for (final row in sessionRows) {
        await _local.saveSession(PomodoroSession.fromSupabaseJson(row));
      }

      final taskRows = await _client
          .from('tasks')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(200);
      for (final row in taskRows) {
        await _local.saveTask(TaskItem.fromSupabaseJson(row));
      }
    } catch (e) {
      debugPrint('SupabaseSyncService.pullFromCloud gagal: $e');
    }
  }

  /// Simpan token FCM perangkat ke tabel device_tokens.
  Future<void> registerDeviceToken({
    required String userId,
    required String token,
    String platform = 'android',
  }) async {
    try {
      await _client.from('device_tokens').upsert({
        'user_id': userId,
        'token': token,
        'platform': platform,
      }, onConflict: 'token');
    } catch (e) {
      debugPrint('SupabaseSyncService.registerDeviceToken gagal: $e');
    }
  }

  Future<void> pushSession(PomodoroSession session) async {
    try {
      await _client.from('pomodoro_sessions').upsert(session.toSupabaseJson());
      await _local.markSessionSynced(session.id);
    } catch (e) {
      debugPrint('SupabaseSyncService.pushSession gagal: $e');
    }
  }

  Future<void> pushTask(TaskItem task) async {
    try {
      await _client.from('tasks').upsert(task.toSupabaseJson());
      await _local.markTaskSynced(task.id);
    } catch (e) {
      debugPrint('SupabaseSyncService.pushTask gagal: $e');
    }
  }
}
