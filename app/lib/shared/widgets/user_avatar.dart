import 'package:wts/core/theme/dark_palette.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;

import 'glass_container.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Avatar bulat: foto bila ada, kalau tidak inisial nama.
/// [glass] = bingkai kaca (profil besar). Di daftar/kartu pakai `glass: false`
/// agar tidak menambah lapisan blur.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.initials,
    this.imagePath,
    this.size = 96,
    this.glass = true,
    this.color,
  });

  final String initials;
  final String? imagePath;
  final double size;
  final bool glass;

  /// Warna latar saat tidak ada foto (lihat AvatarStyle.colorFor). Bila diisi,
  /// inisial tampil putih di atas warna ini.
  final Color? color;

  /// Web (preview di browser) memakai URL blob; Android memakai file lokal.
  /// Saat integrasi, URL avatar dari Storage memakai `Image.network`.
  Widget _photo(String path, Widget fallback) {
    Widget error(BuildContext context, Object error, StackTrace? stackTrace) =>
        fallback;
    if (kIsWeb || path.startsWith('http')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: error,
      );
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      width: size,
      height: size,
      errorBuilder: error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fallback = Center(
      child: Text(
        initials,
        style: theme.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          fontSize: size * 0.34,
          color: (color == null ? null : Colors.white.textTone).textTone,
        ),
      ),
    );

    final content = SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: ColoredBox(
          color: (color ?? Colors.transparent).surfaceTone,
          child: imagePath != null ? _photo(imagePath!, fallback) : fallback,
        ),
      ),
    );

    if (!glass) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
        ),
        child: content,
      );
    }
    return GlassContainer(radius: size, child: content);
  }
}
