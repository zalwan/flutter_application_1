/// Konstanta identitas aplikasi Ritme.
abstract final class AppConstants {
  static const String appName = 'Ritme: Fokus & Pomodoro Timer';
  static const String appShortName = 'Ritme';
  static const String appTagline = 'Fokus dan jeda di ritme yang tepat.';
  static const String appVersion = '1.0.0';

  // Kredit pengembang (ditampilkan di Profil -> Kredit & tentang).
  static const String ownerName = 'Rizal Suryawan';
  static const String ownerNim = '241011750067';
  static const String university = 'Universitas Pamulang';
  static const String course = 'Mobile Programming';
  static const String lecturer = 'Samso Supriyatna, S.Kom., M.Kom';

  /// package name mengubah import menjadi `package:uas_rizal/...`
  static const String supabaseUrlFromDefine = String.fromEnvironment(
    'SUPABASE_URL',
  );
  static const String supabaseAnonKeyFromDefine = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Deep link callback untuk konfirmasi email Supabase Auth.
  /// Harus terdaftar di Supabase Dashboard -> Authentication -> URL Configuration.
  static const String authRedirectUrl =
      'com.rizalsuryawan.uasrizal://auth-callback';

  static bool get hasSupabaseConfig =>
      supabaseUrlFromDefine.isNotEmpty && supabaseAnonKeyFromDefine.isNotEmpty;
}
