import 'package:wts/core/router/nav_collapse.dart';
import 'package:wts/core/theme/dark_filter.dart';
import 'package:wts/shared/widgets/wts_back_button.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_type.dart';
import 'app_icons.dart';
import 'avatar_style.dart';
import 'press_scale.dart';
import 'glass_sheet.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Kit UI bersama (warna, gaya teks, kartu, tombol, saklar) untuk layar bergaya
/// baru: profil, pengaturan, moderasi. Ukuran teks & tombol mengikuti
/// [AppType] (skala ala Facebook/Reddit).
abstract final class PC {
  static const Color bg = Color(0xFFEBF2FD);
  static const Color ink = Color(0xFF0F172A);
  static const Color muted = Color(0xFF64748B);
  static const Color label = Color(0xFF6B7A90);
  static const Color primary = Color(0xFF2563EB);
  static const Color line = Color(0xFFEEF2F7);
  static const Color banner = Color(0xFFE7EFFE);
  static const Color bannerText = Color(0xFF1E40AF);
  static const Color danger = Color(0xFFFF3B3B);
  static const Color trackOff = Color(0xFFDDE5EF);
}

/// Gaya teks Plus Jakarta Sans. [size] ditulis dalam "ukuran desain" lama
/// lalu diskalakan [AppType.scale]. Di `flutter test` memakai font bawaan
/// supaya tidak mencoba mengunduh font.
TextStyle pjs(
  double size, {
  FontWeight w = FontWeight.w500,
  Color color = PC.ink,
  double? height,
  double? letterSpacing,
}) {
  final base = TextStyle(
    fontSize: AppType.scale(size),
    fontWeight: w,
    color: color,
    height: height ?? AppType.bodyHeight,
    letterSpacing: letterSpacing,
  );
  if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
    return base;
  }
  return GoogleFonts.plusJakartaSans(textStyle: base);
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(glassSnackBar(message));
}

/// Tombol bulat putih (kembali, cari, bagikan, pengaturan).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = AppType.iconButton,
    this.iconSize = 20,
    this.fill,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    // Gaya sama dengan tombol bulat Market: putih, bayangan lembut, dan
    // mengecil sedikit saat ditekan.
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip ?? '',
        child: PressScale(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill ?? Colors.white,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A0F172A),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Center(child: WIcon(icon, size: iconSize, color: PC.ink)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kerangka layar dalam: latar biru muda, tombol kembali bulat, judul tebal.
class ProfileScaffold extends StatelessWidget {
  const ProfileScaffold({
    super.key,
    required this.title,
    required this.body,
    this.trailing,
    this.headerColor,
    this.centerTitle = false,
    this.bottom,
    this.backgroundColor,
  });

  final Color? backgroundColor;
  final String title;
  final Widget body;
  final Widget? trailing;
  final Color? headerColor;
  final bool centerTitle;

  /// Elemen tetap di bawah (mis. tombol "Tambah chat cepat").
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final titleWidget = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: centerTitle ? TextAlign.center : TextAlign.start,
      style: pjs(22, w: FontWeight.w800),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: backgroundColor ?? PC.bg,
        body: Column(
          children: [
            Container(
              color: headerColor,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      const WtsBackButton(),
                      const SizedBox(width: 12),
                      Expanded(child: titleWidget),
                      if (trailing != null)
                        trailing!
                      else if (centerTitle)
                        const SizedBox(width: kWtsBackButtonSize),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(child: NavCollapseOnScroll(child: body)),
            if (bottom != null)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: bottom,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Label bagian huruf besar ("AKUN", "NOTIFIKASI", ...).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final style = pjs(
      12.5,
      w: FontWeight.w700,
      color: PC.label,
      letterSpacing: 0.4,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 8),
      child: Row(
        children: [
          Expanded(child: Text(text.toUpperCase(), style: style)),
          if (trailing != null)
            Text(trailing!, style: pjs(13, color: PC.label)),
        ],
      ),
    );
  }
}

/// Kartu putih membulat; anak-anaknya dipisah garis tipis.
class PCard extends StatelessWidget {
  const PCard({
    super.key,
    required this.children,
    this.radius = 20,
    this.divided = true,
    this.borderColor,
  });

  /// Bila diisi, kartu diberi garis tepi tipis (tanpa bayangan).
  final Color? borderColor;
  final List<Widget> children;
  final double radius;
  final bool divided;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (divided && i > 0) {
        rows.add(const Divider(height: 1, thickness: 1, color: PC.line));
      }
      rows.add(children[i]);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: borderColor == null ? null : Border.all(color: borderColor!),
        boxShadow: borderColor != null
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: Column(children: rows),
      ),
    );
  }
}

/// Ikon di dalam kotak bulat berwarna lembut.
class TintIcon extends StatelessWidget {
  const TintIcon({
    super.key,
    required this.icon,
    required this.color,
    required this.bg,
    this.size = 38,
    this.iconSize = 19,
    this.radius = 12,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: WIcon(icon, size: iconSize, color: color),
    );
  }
}

/// Satu baris menu: ikon, judul, subjudul, dan aksesori di kanan.
class PTile extends StatelessWidget {
  const PTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconRadius = 12,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final double iconRadius;

  static const Widget chevron = WIcon(
    Icons.chevron_right_rounded,
    size: 22,
    color: Color(0xFF8A99AE),
  );

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            TintIcon(
              icon: icon,
              color: iconColor,
              bg: iconBg,
              radius: iconRadius,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: pjs(15.5, w: FontWeight.w700, height: AppType.titleHeight)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: pjs(12.5, color: PC.muted, height: 1.3),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Saklar biru sesuai desain.
class PSwitch extends StatelessWidget {
  const PSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 50,
          height: 30,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? PC.primary : PC.trackOff,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak info biru muda dengan ikon "i".
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.child, this.icon});

  final Widget child;
  final IconData? icon;

  factory InfoBanner.text(String text, {Key? key, IconData? icon}) =>
      InfoBanner(
        key: key,
        icon: icon,
        child: Text(text, style: pjs(13, color: PC.bannerText, height: 1.4)),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PC.banner,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE6FB)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WIcon(icon ?? Icons.info_outline_rounded, size: 20, color: PC.primary),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Pil kecil berwarna (status, "UTAMA", dst.).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.fg,
    required this.bg,
    this.icon,
    this.size = 12,
    this.border,
  });

  final String label;
  final Color fg;
  final Color bg;
  final IconData? icon;
  final double size;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
        border: border == null ? null : Border.all(color: border!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            WIcon(icon, size: size + 3, color: fg),
            const SizedBox(width: 5),
          ],
          Text(label, style: pjs(size, w: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }
}

/// Tombol pil penuh (biru) dengan ikon opsional.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color = PC.primary,
    this.height = AppType.buttonHeight,
    this.outlined = false,
    this.shadow = true,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final double height;
  final bool outlined;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? color : Colors.white;
    return Semantics(
      button: true,
      label: label,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          boxShadow: shadow && !outlined
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.30),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: outlined ? Colors.white : color,
          shape: outlined
              ? StadiumBorder(side: BorderSide(color: color, width: 1.3))
              : const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    WIcon(icon, size: 22, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Text(label, style: pjs(15.5, w: FontWeight.w700, color: fg)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatar bulat berinisial (atau foto) dengan cincin putih.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    this.imagePath,
    this.size = 84,
    this.color = PC.primary,
    this.ring = 4,
    this.onTap,
  });

  final String initials;
  final String? imagePath;
  final double size;
  final Color color;
  final double ring;
  final VoidCallback? onTap;

  /// Warna avatar stabil per username (profil sendiri selalu biru).
  /// [own] dipertahankan agar kode lama tetap jalan, tapi tidak lagi dipakai:
  /// akun sendiri juga memakai warna username, sama seperti di chat/linimasa.
  static Color colorFor(String username, {bool own = false}) =>
      AvatarStyle.colorFor(username);

  Widget _photo(String path) {
    Widget fallback(BuildContext c, Object e, StackTrace? s) => _initials();
    final inner = size - ring * 2;
    if (kIsWeb || path.startsWith('http')) {
      return Undarken(child: Image.network(
        path,
        fit: BoxFit.cover,
        width: inner,
        height: inner,
        errorBuilder: fallback,
      ));
    }
    return Undarken(child: Image.file(
      File(path),
      fit: BoxFit.cover,
      width: inner,
      height: inner,
      errorBuilder: fallback,
    ));
  }

  Widget _initials() => Center(
    child: Text(
      initials,
      style: pjs(size * 0.32, w: FontWeight.w800, color: Colors.white),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final inner = size - ring * 2;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(ring),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Container(
          width: inner,
          height: inner,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: ClipOval(
            child: imagePath != null ? _photo(imagePath!) : _initials(),
          ),
        ),
      ),
    );
  }
}

/// Tab bertanda garis bawah (Semua / Diproses / Selesai, Postingan / ...).
class UnderlineTabs<T> extends StatelessWidget {
  const UnderlineTabs({
    super.key,
    required this.items,
    required this.current,
    required this.labelOf,
    required this.onChanged,
    this.padding = EdgeInsets.zero,
  });

  final List<T> items;
  final T current;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE3E9F2))),
      ),
      padding: padding,
      child: Row(
        children: [
          for (final t in items)
            Expanded(
              child: Semantics(
                button: true,
                selected: t == current,
                label: labelOf(t),
                child: InkWell(
                  onTap: () => onChanged(t),
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: t == current ? PC.primary : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                    ),
                    child: Text(
                      labelOf(t),
                      style: pjs(
                        16,
                        w: t == current ? FontWeight.w800 : FontWeight.w600,
                        color: t == current ? PC.ink : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pesan kosong / galat bergaya baru.
class ProfileNotice extends StatelessWidget {
  const ProfileNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.mascot,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Path aset maskot; bila diisi, menggantikan ikon.
  final String? mascot;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 28),
      child: Column(
        children: [
          if (mascot != null)
            Undarken(
              child: Image.asset(
                mascot!,
                width: 190,
                fit: BoxFit.contain,
                errorBuilder: (_, error, _) {
                  debugPrint('Maskot gagal dimuat: $mascot ($error)');
                  return const SizedBox.shrink();
                },
              ),
            )
          else

            WIcon(icon, size: 44, color: const Color(0xFF94A3B8)),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: pjs(16, w: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: pjs(13.5, color: PC.muted, height: 1.4),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: 200,
              child: PillButton(
                label: actionLabel!,
                height: 46,
                onTap: onAction,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Chip filter bulat (terpilih = gelap). Dipakai antrean moderasi, Tersimpan.
class PChip extends StatelessWidget {
  const PChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : PC.ink;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? PC.ink : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? PC.ink : const Color(0xFFCBD5E1)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  WIcon(icon, size: 15, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: pjs(
                    13.5,
                    w: selected ? FontWeight.w800 : FontWeight.w600,
                    color: fg,
                    height: AppType.titleHeight,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
