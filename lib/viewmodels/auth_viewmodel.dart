import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ViewModel akun pengguna.
///
/// Bila kredensial Supabase tersedia (via `--dart-define`), login/registrasi
/// dilakukan ke Supabase Auth sungguhan. Bila belum dikonfigurasi, mode demo
/// lokal dipakai agar aplikasi tetap bisa dijalankan & didemokan offline —
/// repository & UI tidak berubah, hanya sumber identitasnya.
class AuthViewModel extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  AuthViewModel({required bool supabaseConfigured, SharedPreferences? prefs})
    : _supabaseConfigured = supabaseConfigured,
      _prefs = prefs;

  final bool _supabaseConfigured;
  final SharedPreferences? _prefs;

  static const String _localUserKey = 'uas_rizal.auth.localUser';

  bool _isLoading = false;
  String? _error;
  String? _userId;
  String? _email;
  bool _isDemoMode = false;

  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get userId => _userId;
  String? get email => _email;
  bool get isDemoMode => _isDemoMode;
  bool get isSignedIn => _userId != null;
  bool get supabaseConfigured => _supabaseConfigured;

  String get effectiveUserId => _userId ?? 'guest';

  /// Panggil saat app dibuka untuk memulihkan sesi Supabase / demo lokal.
  Future<void> restoreSession() async {
    if (_supabaseConfigured) {
      try {
        final user = Supabase.instance.client.auth.currentUser;
        if (user != null) {
          _userId = user.id;
          _email = user.email;
          _isDemoMode = false;
          notifyListeners();
          return;
        }
      } catch (_) {
        // Jatuh ke mode demo bila Supabase tidak terjangkau.
      }
    }
    final local = _prefs?.getString(_localUserKey);
    if (local != null && local.isNotEmpty) {
      _userId = 'local-$local';
      _email = local;
      _isDemoMode = true;
      notifyListeners();
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    _setLoading(true);
    try {
      if (_supabaseConfigured) {
        final res = await Supabase.instance.client.auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
        final user = res.user;
        if (user == null) {
          _error = 'Login gagal. Periksa email dan kata sandi.';
          return false;
        }
        _userId = user.id;
        _email = user.email ?? email.trim();
        _isDemoMode = false;
      } else {
        await _signInDemo(email);
      }
      _error = null;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } catch (_) {
      _error = 'Tidak dapat terhubung. Periksa koneksi internet Anda.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signUp({required String email, required String password}) async {
    _setLoading(true);
    try {
      if (_supabaseConfigured) {
        final res = await Supabase.instance.client.auth.signUp(
          email: email.trim(),
          password: password,
        );
        final user = res.user;
        if (user != null && res.session != null) {
          _userId = user.id;
          _email = user.email ?? email.trim();
          _isDemoMode = false;
        } else {
          _error =
              'Registrasi berhasil. Silakan login (cek email konfirmasi bila aktif).';
          return false;
        }
      } else {
        await _signInDemo(email);
      }
      _error = null;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } catch (_) {
      _error = 'Registrasi gagal. Coba lagi beberapa saat.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      if (_supabaseConfigured && !_isDemoMode) {
        await Supabase.instance.client.auth.signOut();
      }
      await _prefs?.remove(_localUserKey);
      _userId = null;
      _email = null;
      _isDemoMode = false;
      _error = null;
      notifyListeners();
    } catch (_) {
      // Tetap bersihkan state lokal.
      _userId = null;
      _email = null;
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _signInDemo(String email) async {
    final trimmed = email.trim();
    await _prefs?.setString(_localUserKey, trimmed);
    _userId = 'local-$trimmed';
    _email = trimmed;
    _isDemoMode = true;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
