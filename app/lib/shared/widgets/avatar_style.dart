import 'package:flutter/material.dart';

/// Gaya avatar yang SAMA di seluruh aplikasi (profil, linimasa, komentar,
/// chat, Market). Satu akun selalu punya warna dan inisial yang sama, di
/// halaman mana pun ia tampil. Kuncinya adalah username (stabil, tidak
/// berubah saat nama tampilan diganti).
abstract final class AvatarStyle {
  static const List<Color> palette = [
    Color(0xFFE2571C), // oranye
    Color(0xFF7C3AED), // ungu
    Color(0xFF0D9488), // teal
    Color(0xFFDB2777), // pink
    Color(0xFFD97706), // amber
    Color(0xFF2563EB), // biru
    Color(0xFF16A34A), // hijau
    Color(0xFF0891B2), // cyan
  ];

  /// Warna latar avatar berinisial untuk [username].
  static Color colorFor(String username) {
    var h = 0;
    for (final c in username.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return palette[h % palette.length];
  }

  /// Dua huruf pertama username (tanpa garis bawah), huruf besar.
  static String initialsOf(String username) {
    final letters = username.replaceAll('_', '');
    if (letters.isEmpty) {
      return '?';
    }
    return letters.substring(0, letters.length >= 2 ? 2 : 1).toUpperCase();
  }
}
