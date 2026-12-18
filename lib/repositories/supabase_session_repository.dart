import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pomodoro_session.dart';
import '../models/task_item.dart';
import 'local_session_repository.dart';

/// Sinkronisasi lokal -> Supabase (local-first).
///
/// Drift tetap menjadi sumber kebenaran yang dibaca UI. Repository ini
/// hanya mendorong data yang belum tersinkron (`synced = false`) ke
/// PostgREST dan menarik data cloud terbaru ke Drift.
class SupabaseSyncService {
  SupabaseSyncService(this._local) {
    _local.onChange = sync;
  }
  final LocalSessionRepository _local;
  SupabaseClient get _client => Supabase.instance.client;
  bool _busy = false, _again = false;
  Future<List<Map<String, dynamic>>> _all(String table, String uid) async {
    final rows = <Map<String, dynamic>>[];
    while (true) {
      if (_client.auth.currentUser?.id != uid) throw StateError('Akun berubah');
      var query = _client.from(table).select().eq('user_id', uid);
      if (rows.isNotEmpty) query = query.gt('id', rows.last['id'] as String);
      final page = await query.order('id', ascending: true).limit(500);
      if (page.isEmpty) return rows;
      rows.addAll(page);
    }
  }

  Future<void> sync() async {
    _again = true;
    if (_busy) return;
    _busy = true;
    final uid = _local.owner;
    try {
      while (_again && _client.auth.currentUser?.id == uid) {
        _again = false;
        final version = _local.revision;
        for (final row in await _local.pending()) {
          final kind = row['kind'] as String;
          final id = row['id'] as String;
          if (_client.auth.currentUser?.id != uid) return;
          await _client.from(kind).delete().eq('user_id', uid).eq('id', id);
          await _local.acknowledge(kind, id);
        }
        for (final s in await _local.getUnsyncedSessions()) {
          await _client.from('pomodoro_sessions').upsert(s.toSupabaseJson());
          await _local.markSessionSynced(s.id, expected: version);
        }
        for (final t in await _local.getUnsyncedTasks()) {
          await _client.from('tasks').upsert(t.toSupabaseJson());
          await _local.markTaskSynced(t.id, expected: version);
        }
        if (_again) continue;
        final sessions = await _all('pomodoro_sessions', uid);
        final tasks = await _all('tasks', uid);
        if (_client.auth.currentUser?.id != uid) return;
        await _local.merge(
          sessions.map(PomodoroSession.fromSupabaseJson).toList(),
          tasks.map(TaskItem.fromSupabaseJson).toList(),
          version,
          fullSnapshot: true,
        );
      }
    } catch (e) {
      debugPrint('Sinkronisasi tertunda: $e');
    } finally {
      _busy = false;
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
}
