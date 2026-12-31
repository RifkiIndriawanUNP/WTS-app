import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/wts_header.dart';
import 'package:wts/core/router/nav_collapse.dart';
import 'package:wts/shared/widgets/wts_back_button.dart';
import 'dart:io';

import 'package:wts/shared/widgets/liquid_glass.dart';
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
    color: color.textTone,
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
          child: LiquidGlass(
            visible: isWhiteFill(fill),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isWhiteFill(fill) ? null : fill,
              ),
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Center(
                    child: WIcon(icon, size: iconSize, color: PC.ink.textTone),
                  ),
                ),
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
      style: pjs(kWtsTitleSize, w: FontWeight.w800),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: backgroundColor ?? PC.bg.surfaceTone,
        body: Column(
          children: [
            Container(
              color: headerColor,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: kWtsHeaderPadding,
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
      color: PC.label.textTone,
      letterSpacing: 0.4,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 8),
      child: Row(
        children: [
          Expanded(child: Text(text.toUpperCase(), style: style)),
          if (trailing != null)
            Text(trailing!, style: pjs(13, color: PC.label.textTone)),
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
    this.borderColor = const Color(0xFFDDE3F3),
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
        rows.add(Divider(height: 1, thickness: 1, color: PC.line.lineTone));
      }
      rows.add(children[i]);
    }
    return DecoratedBox(
      // Di depan, agar garis tepi tidak tertutup Material putih.
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: borderColor == null ? null : Border.all(color: borderColor!.lineTone),
      ),
      child: Material(
        color: Colors.white.surfaceTone,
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
                  Text(
                    title,
                    style: pjs(
                      15.5,
                      w: FontWeight.w700,
                      height: AppType.titleHeight,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: pjs(12.5, color: PC.muted.textTone, height: 1.3),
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
            color: value ? PC.primary.surfaceTone : PC.trackOff.surfaceTone,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.white.surfaceTone,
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
        child: Text(text, style: pjs(13, color: PC.bannerText.textTone, height: 1.4)),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PC.banner.surfaceTone,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Color(0xFFDCE6FB).lineTone),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WIcon(
            icon ?? Icons.info_outline_rounded,
            size: 20,
            color: PC.primary.textTone,
          ),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Label kecil berwarna (status, "Admin", "Moderator", dst.) bergaya tag postingan.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.fg,
    required this.bg,
    this.icon,
    this.size = 10.5,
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: border == null ? null : Border.all(color: border!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            WIcon(icon, size: size + 1, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: pjs(size, w: FontWeight.w600, color: fg, height: 1.15),
          ),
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
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(100)),
        child: Material(
          color: outlined ? Colors.white.surfaceTone : color,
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
                  Text(
                    label,
                    style: pjs(15.5, w: FontWeight.w700, color: fg),
                  ),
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
      return Image.network(
        path,
        fit: BoxFit.cover,
        width: inner,
        height: inner,
        errorBuilder: fallback,
      );
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      width: inner,
      height: inner,
      errorBuilder: fallback,
    );
  }

  Widget _initials() => Center(
    child: Text(
      initials,
      style: pjs(size * 0.32, w: FontWeight.w800, color: Colors.white.textTone),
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
        decoration: BoxDecoration(color: Colors.white.surfaceTone, shape: BoxShape.circle),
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
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE3E9F2).lineTone)),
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
                          color: t == current ? PC.primary.lineTone : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                    ),
                    child: Text(
                      labelOf(t),
                      style: pjs(
                        16,
                        w: t == current ? FontWeight.w800 : FontWeight.w600,
                        color: t == current ? PC.ink.textTone : Color(0xFF64748B).textTone,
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
            Image.asset(
              mascot!,
              width: 190,
              fit: BoxFit.contain,
              errorBuilder: (_, error, _) {
                debugPrint('Maskot gagal dimuat: $mascot ($error)');
                return const SizedBox.shrink();
              },
            )
          else
            WIcon(icon, size: 44, color: Color(0xFF94A3B8).textTone),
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
            style: pjs(13.5, color: PC.muted.textTone, height: 1.4),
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
    final fg = (selected ? Colors.white : PC.ink).textTone;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? PC.ink.surfaceTone : Colors.white.surfaceTone,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? PC.ink.lineTone : Color(0xFFCBD5E1).lineTone),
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
