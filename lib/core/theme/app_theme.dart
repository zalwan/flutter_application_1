import 'package:flutter/material.dart';

/// Palet warna mode Pomodoro (dipakai timer, ring, dan aksen UI).
abstract final class ModeColors {
  static const Color focus = Color(0xFFE05A4A);
  static const Color shortBreak = Color(0xFF3FA46A);
  static const Color longBreak = Color(0xFF4A8FE0);

  static const Color darkBackground = Color(0xFF0F1115);
  static const Color darkSurface = Color(0xFF171B22);
  static const Color darkSurfaceHigh = Color(0xFF1F242E);
  static const Color success = Color(0xFF3FA46A);
}

/// Tema Material 3 premium dark-first untuk aplikasi UAS Pomodoro.
abstract final class AppTheme {
  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: ModeColors.focus,
      onPrimary: Colors.white,
      secondary: ModeColors.shortBreak,
      onSecondary: Colors.white,
      tertiary: ModeColors.longBreak,
      onTertiary: Colors.white,
      error: Color(0xFFE57373),
      onError: Colors.white,
      surface: ModeColors.darkSurface,
      onSurface: Color(0xFFF2F4F8),
      surfaceContainerHighest: ModeColors.darkSurfaceHigh,
      onSurfaceVariant: Color(0xFF9AA3B2),
      outline: Color(0xFF2C333F),
      outlineVariant: Color(0xFF232933),
      inverseSurface: Color(0xFFE9EDF3),
      onInverseSurface: Color(0xFF14181F),
      inversePrimary: Color(0xFFB33A2C),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: ModeColors.darkBackground,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFFF2F4F8),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: 0.22),
        labelTextStyle: WidgetStatePropertyAll(
          base.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.surfaceContainerHighest,
        contentTextStyle: TextStyle(color: scheme.onSurface),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(scheme.onPrimary),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        thumbColor: scheme.primary,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}
