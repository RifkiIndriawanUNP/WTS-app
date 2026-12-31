import 'package:flutter/material.dart';

/// Palet mode gelap.
///
/// Warna di kode tetap ditulis untuk mode terang. Di titik warna dipakai,
/// pilih PERAN-nya: [surfaceTone] (latar), [textTone] (teks & ikon), atau
/// [lineTone] (garis). Saat mode terang ketiganya mengembalikan warna asli.
abstract final class AppDark {
  /// Diatur oleh `buildWithThemeMode` sebelum seluruh layar dibangun.
  static bool on = false;

// Latar, dari yang paling bawah ke paling atas.
  static const Color page = Color(0xFF000000);
  static const Color card = Color(0xFF0F0F0F);
  static const Color soft = Color(0xFF171717); // kolom isian, chip, pita
  static const Color raised = Color(0xFF212121); // pegangan, latar menonjol
  static const Color solid = Color(0xFF2E2E2E); // tombol netral pekat

  // Teks dan ikon.
  static const Color text = Color(0xFFEBEBEB);
  static const Color textMuted = Color(0xFFA0A0A0);
  static const Color textFaint = Color(0xFF6B6B6B);

  // Garis.
  static const Color line = Color(0xFF1F1F1F);
  static const Color lineStrong = Color(0xFF4D4D4D);

// Navigasi bawah.
  static const Color navBar = Color(0xFF0A0A0A);
  static const Color navBorder = Color(0xFF1F1F1F);
  // Sengaja BUKAN putih murni (0xFFFFFFFF): putih murni terdaftar di _tokens
  // dan membuat semua latar `Colors.white.surfaceTone` tetap putih di mode gelap.
  static const Color navIdle = Color(0xFFF2F2F2);
  static const Color navSelected = Color.fromARGB(60, 22, 39, 66);       // biru gelap transparan sebagai latar pill
  static const Color navSelectedBorder = Color(0xFF284B82); // garis tepi biru
  static const Color navSelectedText = Color.fromARGB(255, 1, 76, 189);   // biru terang untuk ikon & teks

  /// Warna yang sudah gelap-mode; tidak boleh dipetakan dua kali.
  /// `page` (hitam murni) sengaja tidak dimasukkan agar `Colors.black.textTone`
  /// tetap berubah menjadi teks terang; `surface()` tetap menjaga hitam murni
  /// tetap hitam.
  static final Set<int> _tokens = {
    for (final c in const [
      card,
      soft,
      raised,
      solid,
      text,
      textMuted,
      textFaint,
      line,
      lineStrong,
      navBar,
      navBorder,
      navIdle,
      navSelected,
      navSelectedBorder,
    ])
      c.toARGB32() & 0x00FFFFFF,
  };

  static bool _skip(Color c) =>
      !on ||
      c.a == 0 && c.r == 0 ||
      _tokens.contains(c.toARGB32() & 0x00FFFFFF);

  static Color surface(Color c) {
    if (_skip(c)) return c;
    final hsl = HSLColor.fromColor(c);
    final l = hsl.lightness;
    final chroma =
        [c.r, c.g, c.b].reduce((a, b) => a > b ? a : b) -
        [c.r, c.g, c.b].reduce((a, b) => a < b ? a : b);
    // Putih transparan tipis = kilau di atas warna/foto: biarkan.
    if (l > 0.98 && c.a > 0.03 && c.a < 0.35) return c;
    if (l < 0.22) {
      // Navy pekat akan tenggelam di latar gelap, jadi diangkat. Hitam
      // (penampil foto, bayangan) dibiarkan.
      final navy = hsl.hue > 205 && hsl.hue < 245 && chroma > 0.05;
      return navy ? solid.withValues(alpha: c.a) : c;
    }
    if (l < 0.72) return c; // warna merek/aksen
    // Putih dan abu kebiruan -> tingkatan netral.
    final Color out;
    if (l >= 0.985) {
      out = card;
    } else if (chroma < 0.045 || (hsl.hue > 200 && hsl.hue < 240 && l > 0.9)) {
      out = l > 0.9 ? soft : raised;
    } else {
      // Latar berwarna lembut (hijau, merah, kuning, biru): versi gelapnya.
      return HSLColor.fromAHSL(
        c.a,
        hsl.hue,
        (hsl.saturation * 0.55).clamp(0.0, 0.55),
        l > 0.85 ? 0.22 : 0.28,
      ).toColor();
    }
    return out.withValues(alpha: c.a);
  }

  static Color foreground(Color c) {
    if (_skip(c)) return c;
    final hsl = HSLColor.fromColor(c);
    final l = hsl.lightness;
    if (l >= 0.72) return c; // sudah terang (mis. putih di tombol biru)
    final neutral =
        hsl.saturation < 0.25 ||
        (hsl.hue > 205 && hsl.hue < 245 && (l < 0.22 || hsl.saturation < 0.5));
    if (neutral) {
      final out = l < 0.3 ? text : (l < 0.52 ? textMuted : textFaint);
      // Hitam transparan (black54 dsb.) jangan jadi dua kali pudar.
      if (l == 0 && c.a < 1) return c.a < 0.7 ? textMuted : text;
      return out.withValues(alpha: c.a);
    }
    // Aksen gelap dicerahkan supaya terbaca, coraknya tetap.
    if (l >= 0.62) return c;
    return hsl
        .withLightness(0.70)
        .withSaturation(hsl.saturation.clamp(0.0, 0.85))
        .toColor();
  }

  static Color border(Color c) {
    if (_skip(c)) return c;
    final hsl = HSLColor.fromColor(c);
    final l = hsl.lightness;
    if (l > 0.98 && c.a < 0.35) return c;
    if (l < 0.25) return lineStrong.withValues(alpha: c.a);
    if (l < 0.6) return c;
    if (hsl.saturation < 0.45 || (hsl.hue > 200 && hsl.hue < 240)) {
      return line.withValues(alpha: c.a);
    }
    return HSLColor.fromAHSL(c.a, hsl.hue, 0.4, 0.34).toColor();
  }
}

extension DarkTone on Color {
  Color get surfaceTone => AppDark.surface(this);
  Color get textTone => AppDark.foreground(this);
  Color get lineTone => AppDark.border(this);
}

extension DarkToneNullable on Color? {
  Color? get surfaceTone => this == null ? null : AppDark.surface(this!);
  Color? get textTone => this == null ? null : AppDark.foreground(this!);
  Color? get lineTone => this == null ? null : AppDark.border(this!);
}