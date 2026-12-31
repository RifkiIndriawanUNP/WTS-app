import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/page_transition.dart';
import 'package:wts/shared/widgets/wts_overlay.dart';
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
          surface: dark ? AppDark.page : AppColors.tertiary,
          onSurface: dark ? AppDark.text : AppColors.navy,
          onSurfaceVariant: dark ? AppDark.textMuted : const Color(0xFF475569),
          error: AppColors.error,
        );
    // Permukaan bawaan Material (dialog, menu, sheet) ikut palet gelap.
    final themed = dark
        ? scheme.copyWith(
            surfaceContainerLowest: AppDark.page,
            surfaceContainerLow: AppDark.card,
            surfaceContainer: AppDark.card,
            surfaceContainerHigh: AppDark.soft,
            surfaceContainerHighest: AppDark.raised,
            outline: AppDark.lineStrong,
            outlineVariant: AppDark.line,
          )
        : scheme;

    final text = _textTheme(
      brightness,
    ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    return ThemeData(
      useMaterial3: true,
      // iOS tetap memakai bawaan agar geser-untuk-kembali berfungsi.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SlideFadeTransitions(),
          TargetPlatform.windows: SlideFadeTransitions(),
          TargetPlatform.linux: SlideFadeTransitions(),
          TargetPlatform.macOS: SlideFadeTransitions(),
          TargetPlatform.fuchsia: SlideFadeTransitions(),
        },
      ),
      brightness: brightness,
      shadowColor: Colors.transparent,
      colorScheme: themed,
      textTheme: text,
      // Semua Scaffold transparan agar LiquidBackground (di app.dart) terlihat.
      scaffoldBackgroundColor: Colors.transparent,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.secondary,
        selectionHandleColor: AppColors.secondary,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        modalBarrierColor: kWtsBarrierColor,
      ),
      dialogTheme: const DialogThemeData(barrierColor: kWtsBarrierColor),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? AppDark.raised : AppColors.navy,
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
