import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_type.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;

    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.secondary,
          brightness: brightness,
        ).copyWith(
          primary: dark ? AppColors.secondary : AppColors.navy,
          onPrimary: Colors.white,
          secondary: AppColors.secondary,
          surface: dark ? AppColors.navyDeep : AppColors.tertiary,
          onSurface: dark ? const Color(0xFFF1F5F9) : AppColors.navy,
          onSurfaceVariant: dark
              ? const Color(0xFF9FB0C8)
              : const Color(0xFF475569),
          error: AppColors.error,
        );

    final text = _textTheme(brightness)
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      textTheme: text,
      // Semua Scaffold transparan agar LiquidBackground (di app.dart) terlihat.
      scaffoldBackgroundColor: Colors.transparent,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.secondary,
        selectionHandleColor: AppColors.secondary,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF1E2B4A) : AppColors.navy,
        contentTextStyle: const TextStyle(color: Colors.white),
      ),
    );
  }

  /// Headline: Plus Jakarta Sans. Body & label: Inter (sesuai Figma).
/// Headline: Plus Jakarta Sans. Body & label: Inter (sesuai Figma).
  static TextTheme _textTheme(Brightness brightness) {
    final base = brightness == Brightness.dark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;
    final body = GoogleFonts.interTextTheme(base);
    final head = GoogleFonts.plusJakartaSansTextTheme(base);

    // ✅ Aman: berikan ukuran default Material 3 jika fontSize bernilai null,
    // lalu hitung skala secara langsung tanpa .apply()
    TextStyle? scaleStyle(TextStyle? s, double defaultSize) {
      if (s == null) return null;
      final size = s.fontSize ?? defaultSize;
      return s.copyWith(
        fontSize: size * 0.88 + 0.5,
        height: AppType.bodyHeight,
      );
    }

    return TextTheme(
      displayLarge: scaleStyle(head.displayLarge, 57),
      displayMedium: scaleStyle(head.displayMedium, 45),
      displaySmall: scaleStyle(head.displaySmall, 36),
      headlineLarge: scaleStyle(head.headlineLarge, 32),
      headlineMedium: scaleStyle(head.headlineMedium, 28),
      headlineSmall: scaleStyle(head.headlineSmall, 24),
      titleLarge: scaleStyle(head.titleLarge, 22),
      titleMedium: scaleStyle(body.titleMedium, 16),
      titleSmall: scaleStyle(body.titleSmall, 14),
      bodyLarge: scaleStyle(body.bodyLarge, 16),
      bodyMedium: scaleStyle(body.bodyMedium, 14),
      bodySmall: scaleStyle(body.bodySmall, 12),
      labelLarge: scaleStyle(body.labelLarge, 14),
      labelMedium: scaleStyle(body.labelMedium, 12),
      labelSmall: scaleStyle(body.labelSmall, 11),
    );
  }
}