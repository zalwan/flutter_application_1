import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';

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
  StreamSubscription<AuthState>? _authSubscription;

  static const String _localUserKey = 'uas_rizal.auth.localUser';

  bool _isLoading = false;
  String? _error;
  String? _notice;
  String? _userId;
  String? _email;
  bool _isDemoMode = false;

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Pesan sukses non-sesi, misalnya registrasi menunggu konfirmasi email.
  /// Dipisah dari [_error] agar UI menampilkannya sebagai informasi,
  /// bukan kegagalan.
  String? get notice => _notice;
  String? get userId => _userId;
  String? get email => _email;
  bool get isDemoMode => _isDemoMode;
  bool get isSignedIn => _userId != null;
  bool get supabaseConfigured => _supabaseConfigured;

  String get effectiveUserId => _userId ?? 'guest';

  /// Panggil saat app dibuka untuk memulihkan sesi Supabase / demo lokal.
  Future<void> restoreSession() async {
    if (_supabaseConfigured) {
      _listenAuthChanges();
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
      _notice = null;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _error = _localizeAuthError(e);
      _notice = null;
      return false;
    } catch (_) {
      _error = 'Tidak dapat terhubung. Periksa koneksi internet Anda.';
      _notice = null;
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
          emailRedirectTo: AppConstants.authRedirectUrl,
        );
        final user = res.user;
        if (user != null && res.session != null) {
          _userId = user.id;
          _email = user.email ?? email.trim();
          _isDemoMode = false;
          _notice = null;
        } else if (user != null) {
          // Konfirmasi email aktif: akun dibuat, tapi belum ada sesi.
          // Ini BUKAN error — jangan tampilkan sebagai kegagalan.
          _error = null;
          _notice =
              'Registrasi berhasil. Buka email dan klik tautan konfirmasi — '
              'aplikasi akan terbuka otomatis dan langsung masuk.';
          notifyListeners();
          return true;
        } else {
          _error = 'Registrasi gagal. Coba lagi beberapa saat.';
          _notice = null;
          return false;
        }
      } else {
        await _signInDemo(email);
        _notice = null;
      }
      _error = null;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _error = _localizeAuthError(e);
      _notice = null;
      return false;
    } catch (_) {
      _error = 'Registrasi gagal. Coba lagi beberapa saat.';
      _notice = null;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Masuk atau daftar dengan akun Google melalui Supabase OAuth.
  Future<void> signInWithGoogle() async {
    _setLoading(true);
    try {
      if (!_supabaseConfigured) {
        _error = 'Login Google memerlukan konfigurasi Supabase.';
        _notice = null;
        return;
      }
      final launched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: AppConstants.authRedirectUrl,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _error = 'Tidak dapat membuka halaman login Google.';
        _notice = null;
      } else {
        _error = null;
        _notice = null;
      }
    } on AuthException catch (e) {
      _error = _localizeAuthError(e);
      _notice = null;
    } catch (_) {
      _error =
          'Tidak dapat membuka halaman login Google. Periksa koneksi internet Anda.';
      _notice = null;
    } finally {
      _setLoading(false);
    }
  }

  /// Masuk sebagai tamu demo lokal secara eksplisit, tanpa pernah
  /// menyentuh Supabase Auth — jadi tetap berhasil meski Supabase sudah
  /// terkonfigurasi (sebelumnya jalur ini ikut login cloud dan gagal
  /// dengan "Invalid login credentials").
  Future<bool> signInAsGuestDemo() async {
    _setLoading(true);
    try {
      await _signInDemo('demo@dikitlagi.app');
      _error = null;
      _notice = null;
      notifyListeners();
      return true;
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
      _notice = null;
      notifyListeners();
    } catch (_) {
      // Tetap bersihkan state lokal.
      _userId = null;
      _email = null;
      _isDemoMode = false;
      _error = null;
      _notice = null;
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  /// Format email pragmatis (lokal@domain.tld) untuk validator form.
  /// Dipakai bersama oleh login & register agar konsisten.
  static bool isValidEmail(String? value) {
    if (value == null) return false;
    final v = value.trim();
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v);
  }

  /// Terjemahkan error Supabase Auth ke pesan Indonesia yang ramah.
  /// Jangan teruskan `e.message` mentah (Inggris, teknis) ke UI —
  /// itulah yang menghasilkan "email rate limit exceeded" di layar.
  static String _localizeAuthError(AuthException e) {
    final raw = '${e.code ?? ''} ${e.message}'.toLowerCase();
    if (raw.contains('failed host lookup') ||
        raw.contains('socketexception') ||
        raw.contains('clientexception') ||
        raw.contains('timed out') ||
        raw.contains('connection') ||
        raw.contains('network')) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
    }
    if (raw.contains('invalid api key') ||
        raw.contains('no api key') ||
        raw.contains('invalid jwt')) {
      return 'Konfigurasi Supabase tidak valid. Periksa URL dan API key.';
    }
    if (raw.contains('rate limit') ||
        raw.contains('over_email_send_rate_limit') ||
        raw.contains('too_many_requests')) {
      return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
    }
    if (raw.contains('user_already_exists') ||
        raw.contains('email_exists') ||
        (raw.contains('already') && raw.contains('registered')) ||
        raw.contains('already exists')) {
      return 'Email sudah terdaftar. Silakan masuk dengan akun tersebut.';
    }
    if (raw.contains('invalid login credentials') ||
        raw.contains('invalid_credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (raw.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Cek inbox email, lalu masuk lagi.';
    }
    if (raw.contains('weak_password') || raw.contains('password should')) {
      return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
    }
    if (raw.contains('invalid email') ||
        raw.contains('email_address_invalid') ||
        raw.contains('validation_failed')) {
      return 'Format email tidak valid.';
    }
    return 'Tidak dapat melanjutkan. Periksa email dan kata sandi, lalu coba lagi.';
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

  /// Dengarkan perubahan sesi Supabase, termasuk hasil exchange deep link
  /// konfirmasi email yang membuka aplikasi kembali.
  void _listenAuthChanges() {
    _authSubscription ??= Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        final user = data.session?.user;
        if (user != null) {
          _userId = user.id;
          _email = user.email;
          _isDemoMode = false;
          _error = null;
          _notice = null;
          notifyListeners();
        } else if (data.event == AuthChangeEvent.signedOut && !_isDemoMode) {
          _userId = null;
          _email = null;
          notifyListeners();
        }
      },
    );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  void clearError() {
    _error = null;
    _notice = null;
    notifyListeners();
  }
}
