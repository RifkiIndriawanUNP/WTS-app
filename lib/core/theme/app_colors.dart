import 'package:flutter/material.dart';

/// Token warna dari Figma "Campus Market & Exchange".
abstract final class AppColors {
  static const Color navy = Color(0xFF0F172A); // Primary
  static const Color navyDeep = Color(0xFF0B1224); // latar gelap
  static const Color secondary = Color(0xFF0EA5E9); // Secondary
  static const Color tertiary = Color(0xFFF0F9FF); // Tertiary
  static const Color neutral = Color(0xFF64748B); // Neutral
  static const Color brandBlue = Color(0xFF2196F3); // biru pada logo

  static const Color success = Color(0xFF16A34A);
  static const Color error = Color(0xFFDC2626);

  // ---- Token fitur Market / Chat / Notifikasi --------------------------------
  // Dipakai bersama oleh seluruh fitur supaya warna aksi, teks, dan garis
  // sama di semua tab (sebelumnya masing-masing fitur punya paletnya sendiri).
  static const Color primary = Color(0xFF2F6BFF);
  static const Color primarySoft = Color(0xFFDCE8FF);
  static const Color ink = Color(0xFF111827);
  static const Color muted = Color(0xFF6B7280);
  static const Color line = Color(0xFFE5E7EB);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
}
