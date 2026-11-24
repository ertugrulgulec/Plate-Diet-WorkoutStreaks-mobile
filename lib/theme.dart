import 'package:flutter/material.dart';

/// Koyu (siyah) tema renkleri.
class AppColors {
  static const bg = Color(0xFF000000);
  static const surface = Color(0xFF111416);
  static const border = Color(0xFF252B2F);

  static const green = Color(0xFF58CC02);
  static const greenDark = Color(0xFF3F9400);
  static const orange = Color(0xFFFF9600);
  static const blue = Color(0xFF1CB0F6);
  static const blueDark = Color(0xFF1185BB);
  static const gold = Color(0xFFFFC800);
  static const goldDark = Color(0xFFC79500);

  /// Kilitli / boş düğümler ve yapılmış butonlar.
  static const idle = Color(0xFF2A3136);
  static const idleShadow = Color(0xFF181D20);

  static const text = Color(0xFFF1F4F5);
  static const textMuted = Color(0xFF8A959B);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.green,
    brightness: Brightness.dark,
  ).copyWith(surface: AppColors.surface);
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    snackBarTheme: const SnackBarThemeData(
      contentTextStyle:
          TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.surface),
    bottomSheetTheme:
        const BottomSheetThemeData(backgroundColor: AppColors.surface),
  );
}
