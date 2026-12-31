import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/core/l10n/tr_text.dart';

import '../../../../core/theme/home_ui.dart';
import '../../../../shared/widgets/app_icons.dart';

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

/// Label kategori/status pada postingan berbentuk kotak bersudut membulat.
/// [solid] = warna pekat (kategori); lembut = status (Selesai, Pengumuman resmi).
class PostTagChip extends StatelessWidget {
  const PostTagChip({
    super.key,
    required this.label,
    this.icon,
    this.solid = true,
    this.onTap,
    this.accent,
    this.borderRadius = 6,
    this.compact = false,
  });

  final bool compact;

  final String label;
  final IconData? icon;
  final bool solid;
  final VoidCallback? onTap;

  /// Warna kategori; null = biru bawaan (dipakai chip status).
  final Color? accent;

  /// Radius sudut kotak tag.
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final fg = solid ? Colors.white : (accent ?? HomeColors.blue);
    final bg = accent == null
        ? (solid ? HomeColors.blueDeep : HomeColors.softBlue)
        : (solid ? accent! : accent!.withValues(alpha: 0.14));

    final chip = Container(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
          : const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg.surfaceTone,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            WIcon(icon, size: 11.5, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: HomeText.s(
              compact ? 9.5 : 10.5,
              weight: FontWeight.w600,
              color: fg,
              height: 1.15,
            ),
          ),
        ],
      ),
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
