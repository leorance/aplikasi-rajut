import 'package:material_ui/material_ui.dart';

/// Warna inti, diambil dari prototipe (teal utama, rose untuk aksi utama).
class AppColors {
  AppColors._();

  static const teal = Color(0xFF0E6E6A);
  static const rose = Color(0xFFB5476A);
  static const background = Color(0xFFF5F3EF);
  static const ink = Color(0xFF1C1B1F);
  static const muted = Color(0xFF5E5A55);
  static const outline = Color(0xFFE4DFD8);
}

ThemeData buildAppTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.teal,
    primary: AppColors.teal,
    secondary: AppColors.rose,
    surface: AppColors.background,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      elevation: 0,
    ),
  );
}
