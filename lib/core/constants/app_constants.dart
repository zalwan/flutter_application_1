/// Konstanta identitas aplikasi UAS: Rizal Suryawan, NIM 241011750067.
abstract final class AppConstants {
  static const String appName = 'Uas Rizal Pomodoro';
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

  static bool get hasSupabaseConfig =>
      supabaseUrlFromDefine.isNotEmpty && supabaseAnonKeyFromDefine.isNotEmpty;
}
