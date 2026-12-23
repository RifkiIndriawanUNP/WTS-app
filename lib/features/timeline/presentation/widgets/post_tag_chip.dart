import 'package:flutter/material.dart';

import '../../../../core/theme/home_ui.dart';

/// Palet warna kategori. Warna dipilih dari id kategori sehingga satu kategori
/// selalu berwarna sama di semua layar (kartu, pencarian, form).
abstract final class TagColors {
  // Urutan mengikuti id kategori desain: 1 Kisi-kisi UTS (biru),
  // 2 Diskusi Kuliah (magenta), 3 Tugas & Proyek (hijau),
  // 4 Info Kampus (oranye), 5 Marketplace (ungu). Indeks 0 dan 6+ cadangan.
  static const List<Color> palette = [
    Color(0xFF0F766E), // teal (cadangan)
    Color(0xFF2563EB), // biru
    Color(0xFFD61FBF), // magenta
    Color(0xFF059669), // hijau
    Color(0xFFD9480F), // oranye
    Color(0xFF7C3AED), // ungu
    Color(0xFFB45309), // amber
    Color(0xFFDC2626), // merah
    Color(0xFF4F46E5), // indigo
    Color(0xFF0E7490), // cyan
  ];

  static Color of(int tagId) => palette[tagId.abs() % palette.length];
}

/// Label kategori/status pada postingan. [solid] = biru pekat (kategori);
/// lembut = status (Selesai, Pengumuman resmi). Bila [onTap] diisi, chip bisa
/// diketuk (mis. membuka Home dengan kategori itu).
class PostTagChip extends StatelessWidget {
  const PostTagChip({
    super.key,
    required this.label,
    this.icon,
    this.solid = true,
    this.onTap,
    this.accent,
  });

  final String label;
  final IconData? icon;
  final bool solid;
  final VoidCallback? onTap;

  /// Warna kategori; null = biru bawaan (dipakai chip status).
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final chip = HomePill(
      label: label,
      icon: icon,
      solid: solid,
      accent: accent,
    );
    if (onTap == null) {
      return chip;
    }
    return Semantics(
      button: true,
      label: 'Kategori $label',
      child: GestureDetector(onTap: onTap, child: chip),
    );
  }
}
