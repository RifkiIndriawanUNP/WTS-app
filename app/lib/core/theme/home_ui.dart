import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/wts_overlay.dart';
import 'dart:math' as math;
import 'package:wts/core/theme/dark_filter.dart';
import 'dart:io';

import 'package:wts/shared/widgets/liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:google_fonts/google_fonts.dart';
import '../../features/profile/presentation/profile_navigation.dart';
import '../../shared/widgets/app_icons.dart';
import '../../shared/widgets/glass_surface.dart';
import '../../shared/widgets/avatar_style.dart';
import 'app_type.dart';
import '../../shared/widgets/press_scale.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Token & komponen kecil untuk UI navigasi Home (linimasa, detail, komentar,
/// pencarian, buat postingan, filter, laporan, bagikan).
///
/// Dipisah dari tema "glass" agar fitur lain tidak ikut berubah.

abstract final class HomeColors {
  static const Color blue = Color(0xFF2563EB);
  static const Color blueDeep = Color(0xFF1D4ED8);
  static const Color blueGradA = Color(0xFF4F7DF8);
  static const Color blueGradB = Color(0xFF1D35C8);
  static const Color ink = Color(0xFF0F172A);
  static const Color muted = Color(0xFF64748B);
  static const Color faint = Color(0xFF94A3B8);
  static const Color line = Color(0xFFE2E8F0);
  static const Color band = Color(0xFFEFF2F8); // pemisah antar kartu
  static const Color chipBg = Color(0xFFE9ECF5);
  static const Color pillBg = Color(0xFFE8EEFB);
  static const Color pillBorder = Color(0xFFD5E0F6);
  static const Color softBlue = Color(0xFFDCE8FF);
  static const Color tint = Color(0xFFEEF3FF);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color price = Color(0xFFC2410C);
  static const Color priceBg = Color(0xFFFFEDD5);
  static const Color amberBg = Color(0xFFFEF3C7);
  static const Color peach = Color(0xFFFFD9C7);
  static const Color orange = Color(0xFFE8704F);
}

/// Path aset ilustrasi. Semua pemakaian punya cadangan ikon bila berkas
/// belum ada, jadi aman jika nama berkasnya berbeda di folder aset.
abstract final class HomeAssets {
  static const String logo = 'assets/images/logo_wts.png';
  static const String anonAvatar = 'assets/images/avatar_anonim.png';
  static const String shareThumb = 'assets/images/share_thumb.png';
  static const String whatsapp = 'assets/images/ic_whatsapp.png';
  static const String instagram = 'assets/images/ic_instagram.png';
  static const String facebook = 'assets/images/ic_facebook.png';
  static const String telegram = 'assets/images/ic_telegram.png';
}

abstract final class HomeText {
  static TextStyle s(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = HomeColors.ink,
    double? height,
  }) => GoogleFonts.plusJakartaSans(
    fontSize: AppType.scale(size),
    fontWeight: weight,
    color: color.textTone,
    height: height ?? AppType.bodyHeight,
  );
}

/// Tombol bulat putih berbayang (kembali, filter, dsb).
class HomeCircleButton extends StatelessWidget {
  const HomeCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = AppType.iconButton,
    this.iconSize = 22,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: PressScale(
        child: LiquidGlass(
          child: SizedBox(
            width: size,
            height: size,
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Center(
                  child: WIcon(icon, size: iconSize, color: HomeColors.ink.textTone),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatar bulat. [anonymous] = lingkaran biru dengan ilustrasi anonim.
class HomeAvatar extends StatelessWidget {
  const HomeAvatar({
    super.key,
    required this.initials,
    this.imagePath,
    this.size = 44,
    this.anonymous = false,
    this.username,
    this.background = HomeColors.blue,
    this.foreground = Colors.white,
  });

  /// Gaya lembut (komentar): latar biru muda, huruf biru.
  const HomeAvatar.soft({
    super.key,
    required this.initials,
    this.imagePath,
    this.size = 32,
    this.anonymous = false,
    this.username,
  }) : background = HomeColors.softBlue,
       foreground = HomeColors.blue;

  final String initials;
  final String? imagePath;
  final double size;
  final bool anonymous;

  /// Username pemilik avatar. Bila diisi, avatar tanpa foto memakai warna
  /// username (sama dengan di profil & chat) dengan huruf putih.
  final String? username;
  final Color background;
  final Color foreground;

  Widget _photo(String path, Widget fallback) {
    Widget err(BuildContext c, Object e, StackTrace? s) => fallback;
    if (kIsWeb || path.startsWith('http')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: err,
      );
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      width: size,
      height: size,
      errorBuilder: err,
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = username;
    final useUserColor = u != null && !anonymous;
    final fg = useUserColor ? Colors.white : foreground;
    final Widget initialsText = Center(
      child: Text(
        initials,
        style: HomeText.s(size * 0.34, weight: FontWeight.w700, color: fg),
      ),
    );

    Widget child;
    Color bg = useUserColor ? AvatarStyle.colorFor(u) : background;
    if (anonymous) {
      bg = HomeColors.blue;
      child = Center(
        child: Image.asset(
          HomeAssets.anonAvatar,
          width: size,
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) => WIcon(
            Icons.person_search_rounded,
            size: size * 0.5,
            color: Colors.white.textTone,
          ),
        ),
      );
    } else if (imagePath != null) {
      child = _photo(imagePath!, initialsText);
    } else {
      child = initialsText;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
      child: ClipOval(child: child),
    );
  }
}

/// Lencana kategori (pil).
class HomePill extends StatelessWidget {
  const HomePill({
    super.key,
    required this.label,
    this.solid = true,
    this.icon,
    this.fontSize = 13,
    this.accent,
    this.compact = false,
  });

  final String label;

  /// true = warna pekat, teks putih. false = warna lembut, teks berwarna.
  final bool solid;

  /// Warna kustom (mis. warna kategori). Bila null memakai biru bawaan.
  final Color? accent;
  final IconData? icon;
  final double fontSize;

  /// Mode ramping untuk tag pada header kartu postingan.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fg = solid ? Colors.white : (accent ?? HomeColors.blue);
    final bg = accent == null
        ? (solid ? HomeColors.blueDeep : HomeColors.softBlue)
        : (solid ? accent! : accent!.withValues(alpha: 0.14));
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : (solid ? 12 : 10),
        vertical: compact ? 4 : (solid ? 6 : 4),
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            WIcon(icon, size: compact ? fontSize + 1 : fontSize, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: HomeText.s(
              fontSize,
              weight: FontWeight.w600,
              color: fg,
              height: compact ? 1.15 : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip pilihan (filter, kategori). Terpilih: garis & teks biru.
class HomeChoiceChip extends StatelessWidget {
  const HomeChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final c = accent ?? HomeColors.blue;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          decoration: BoxDecoration(
            color: accent == null
                ? (selected ? HomeColors.tint : Colors.white)
                : (selected
                      ? c
                      : Color.alphaBlend(
                          c.withValues(alpha: 0.14),
                          Colors.white,
                        )),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: selected
                  ? c
                  : (accent == null
                        ? HomeColors.line.lineTone
                        : c.withValues(alpha: 0.6)),
              width: selected ? 2 : 1.2,
            ),
          ),
          child: Text(
            label,
            style: HomeText.s(
              15,
              weight: selected ? FontWeight.w600 : FontWeight.w500,
              color: accent != null && selected
                  ? Colors.white.textTone
                  : (selected ? c : (accent == null ? HomeColors.ink.textTone : c)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol utama bergradien biru.
class HomeGradientButton extends StatelessWidget {
  const HomeGradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.loading = false,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            gradient: const LinearGradient(
              colors: [HomeColors.blueGradA, HomeColors.blueGradB],
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(100),
            onTap: enabled ? onTap : null,
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white.textTone,
                      ),
                    )
                  : Text(
                      label,
                      style: HomeText.s(
                        16,
                        weight: FontWeight.w700,
                        color: Colors.white.textTone,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol garis biru (Batal, Atur Ulang, Lihat).
class HomeOutlineButton extends StatelessWidget {
  const HomeOutlineButton({
    super.key,
    required this.label,
    required this.onTap,
    this.height = 52,
    this.fontSize = 16,
  });

  final String label;
  final VoidCallback? onTap;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: HomeColors.blue.textTone,
          side: BorderSide(color: HomeColors.blue.lineTone, width: 1.2),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 22),
        ),
        child: Text(
          label,
          style: HomeText.s(
            fontSize,
            weight: FontWeight.w700,
            color: HomeColors.blue.textTone,
          ),
        ),
      ),
    );
  }
}

/// Latar gambar contoh: gradien biru-merah muda dengan ikon gambar di
/// lingkaran putih (sesuai desain).
class HomeImagePlaceholder extends StatelessWidget {
  const HomeImagePlaceholder({super.key, this.tone});

  final List<Color>? tone;

  @override
  Widget build(BuildContext context) {
    final colors =
        tone ?? const [Color(0xFFB9C9FA), Color(0xFFD9D2F3), Color(0xFFEBCFE6)];
    final market = tone != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final shortest = c.biggest.shortestSide;
          final circle = (shortest * 0.42).clamp(20.0, 64.0);
          return Center(
            child: Container(
              width: circle,
              height: circle,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: market
                    ? Colors.transparent
                    : Colors.white.withValues(alpha: 0.78),
              ),
              child: WIcon(
                Icons.image_outlined,
                size: circle * 0.5,
                color: market ? HomeColors.orange.textTone : HomeColors.blue.textTone,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Lembar bawah
// ---------------------------------------------------------------------------

/// Bottom sheet frosted glass dengan pegangan abu-abu (grabber).
Future<T?> showHomeSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: kWtsBarrierColor,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: GlassSurface(
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 52,
                height: 5,
                decoration: BoxDecoration(
                  color: Color(0xFFD3D9E8).surfaceTone,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Flexible(
                child: Material(
                  type: MaterialType.transparency,
                  child: builder(ctx),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Popover (menu titik tiga)
// ---------------------------------------------------------------------------

/// Menyimpan posisi tombol yang baru diketuk supaya popover bisa muncul di
/// dekatnya tanpa mengubah tanda tangan callback yang sudah ada.
class HomeAnchorData {
  const HomeAnchorData(this.rect, {this.rowRect, this.highlight});

  final Rect rect;
  final Rect? rowRect;
  final Widget? highlight;
}

abstract final class HomeAnchor {
  static HomeAnchorData? _data;
  static DateTime? _at;

  static Rect? rectOf(BuildContext? context) {
    final box = context?.findRenderObject();
    if (box is RenderBox && box.attached) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    return null;
  }

  static void mark(
    BuildContext context, {
    BuildContext? row,
    Widget? highlight,
  }) {
    final rect = rectOf(context);
    if (rect == null) {
      return;
    }
    _data = HomeAnchorData(rect, rowRect: rectOf(row), highlight: highlight);
    _at = DateTime.now();
  }

  static HomeAnchorData? take() {
    final d = _data;
    final at = _at;
    _data = null;
    _at = null;
    if (d == null || at == null) {
      return null;
    }
    return DateTime.now().difference(at) < const Duration(seconds: 2)
        ? d
        : null;
  }
}

/// Kartu menu membulat bergaya Liquid Glass dengan refraction halus di tepi.
class HomeMenuCard extends StatelessWidget {
  const HomeMenuCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      highlight: 1,
      borderRadius: BorderRadius.circular(24),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }
}

/// Satu baris menu. [tinted] = ikon di kotak berwarna (menu postingan);
/// kalau tidak, ikon polos (menu komentar).
class HomeMenuItem extends StatelessWidget {
  const HomeMenuItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = HomeColors.blue,
    this.labelColor = Colors.black,
    this.tintBackground,
    this.divider = false,
    this.enabled = true,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color labelColor;
  final bool compact;
  final Color? tintBackground;
  final bool divider;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final danger = color == HomeColors.danger;
    final dark = DarkModeScope.of(context);
    final iconColor = danger
        ? HomeColors.danger.textTone
        : (dark ? AppDark.text : HomeColors.blue);
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          WIcon(icon, size: 24, color: iconColor),
          const SizedBox(width: 18),
          Expanded(
            child: Text(
              label,
              style: HomeText.s(
                15,
                weight: FontWeight.w700,
                color: danger ? HomeColors.danger.textTone : (dark ? AppDark.text : Colors.black),
              ),
            ),
          ),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: enabled ? 1 : 0.4,
          child: InkWell(onTap: enabled ? onTap : null, child: content),
        ),
        if (divider)
          Divider(
            height: 1,
            thickness: 1,
            indent: 14,
            endIndent: 14,
            color: Color(0xFFE5E9F2).lineTone,
          ),
      ],
    );
  }
}

final Animatable<double> _kPopoverBounceScale = TweenSequence<double>([
  TweenSequenceItem(
    tween: Tween(
      begin: 0.68,
      end: 1.05,
    ).chain(CurveTween(curve: Curves.easeOutCubic)),
    weight: 52,
  ),
  TweenSequenceItem(
    tween: Tween(
      begin: 1.05,
      end: 0.985,
    ).chain(CurveTween(curve: Curves.easeInOut)),
    weight: 26,
  ),
  TweenSequenceItem(
    tween: Tween(
      begin: 0.985,
      end: 1.0,
    ).chain(CurveTween(curve: Curves.easeOut)),
    weight: 22,
  ),
]);

/// Menampilkan [menu] sebagai popover yang memantul halus dari [anchor]
/// (tombol titik tiga), rata kanan di bawahnya atau di atasnya bila ruang
/// bawah kurang.
Future<T?> showHomePopover<T>(
  BuildContext context, {
  required Widget menu,
  required double menuHeight,
  Rect? anchor,
  Widget? highlight,
  Rect? highlightRect,
  double width = 232,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup menu',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 280),
    transitionBuilder: (_, _, _, child) => child,
    pageBuilder: (ctx, animation, _) {
      final mq = MediaQuery.of(ctx);
      final size = mq.size;
      final a =
          anchor ?? Rect.fromLTWH(size.width - 56, mq.padding.top + 90, 40, 40);
      final bottomLimit = size.height - mq.padding.bottom - 12;

      final minTop = mq.padding.top + 8;
      final double maxMenuH = math.max(80.0, bottomLimit - minTop);
      final double shownH = math.min(menuHeight, maxMenuH);
      double top = a.bottom + 4;
      if (top + shownH > bottomLimit) {
        top = a.top - shownH - 4;
      }
      final maxTop = bottomLimit - shownH;
      top = math.min(math.max(top, minTop), math.max(minTop, maxTop));
      final double maxLeft = math.max(12.0, size.width - width - 12);
      final double left = math.min(math.max(a.right - width, 12.0), maxLeft);

      final bool opensDown = (top + shownH / 2) >= a.center.dy;
      final double pivotX = (((a.center.dx - left) / width) * 2 - 1).clamp(
        -1.0,
        1.0,
      );
      final Alignment origin = Alignment(pivotX, opensDown ? -1.0 : 1.0);
      final Widget menuContent = shownH < menuHeight
          ? ConstrainedBox(
              constraints: BoxConstraints(maxHeight: shownH),
              child: SingleChildScrollView(child: menu),
            )
          : menu;

      return Stack(
        children: [
          if (highlight != null && highlightRect != null)
            Positioned(
              left: highlightRect.left,
              top: highlightRect.top,
              width: highlightRect.width,
              child: AnimatedBuilder(
                animation: animation,
                builder: (_, child) {
                  final t = animation.value;
                  final isRev = animation.status == AnimationStatus.reverse;
                  final eased = isRev
                      ? 1.0 - Curves.easeIn.transform(1.0 - t)
                      : Curves.easeOutCubic.transform(t);
                  return Opacity(
                    opacity: eased.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 0.97 + 0.03 * eased,
                      child: child,
                    ),
                  );
                },
                child: Material(
                  color: Colors.white.surfaceTone,
                  borderRadius: BorderRadius.circular(14),
                  elevation: 6,
                  shadowColor: Colors.black.withValues(alpha: 0.14),
                  child: highlight,
                ),
              ),
            ),
          Positioned(
            left: left,
            top: top,
            width: width,
            child: AnimatedBuilder(
              animation: animation,
              builder: (_, child) {
                final t = animation.value;
                final isRev = animation.status == AnimationStatus.reverse;
                final double scale = isRev
                    ? 1.0 - 0.18 * Curves.easeInCubic.transform(1.0 - t)
                    : _kPopoverBounceScale.transform(t);
                final double slideT = isRev
                    ? 1.0 - Curves.easeInCubic.transform(1.0 - t)
                    : Curves.easeOutCubic.transform(t);
                final double opacity = isRev
                    ? 1.0 - Curves.easeIn.transform(1.0 - t)
                    : const Interval(
                        0.0,
                        0.45,
                        curve: Curves.easeOut,
                      ).transform(t);
                final double dy = (opensDown ? -12.0 : 12.0) * (1.0 - slideT);

                return Transform.translate(
                  offset: Offset(0, dy),
                  child: Transform.scale(
                    scale: scale,
                    alignment: origin,
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                );
              },
              child: menuContent,
            ),
          ),
        ],
      );
    },
  );
}

/// Ketuk nama/foto seseorang: membuka halaman profilnya
/// (`openUserProfile`, features/profile/presentation/profile_navigation.dart).
/// Penulis anonim tidak punya username, jadi tidak ada yang dibuka.
void openAuthorProfile(BuildContext context, String username) {
  final name = username.trim().replaceFirst('@', '');
  if (name.isEmpty) {
    return;
  }
  openUserProfile(context, name);
}

/// Tampilan "fitur belum ada" untuk penampung fitur milik tim lain.
class HomeFeaturePlaceholder extends StatelessWidget {
  const HomeFeaturePlaceholder({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: HomeColors.tint.surfaceTone,
              ),
              child: WIcon(icon, size: 34, color: HomeColors.blue.textTone),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: HomeText.s(17, weight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: HomeText.s(14, color: HomeColors.muted.textTone, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
