import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/features/auth/presentation/providers/auth_providers.dart';
import 'package:wts/shared/models/app_user.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/shared/widgets/avatar_style.dart';
import 'package:wts/shared/widgets/user_avatar.dart';
import 'package:wts/core/l10n/tr_text.dart';

const _tones = <List<Color>>[
  [Color(0xFF60A5FA), Color(0xFF2563EB)],
  [Color(0xFF34D399), Color(0xFF059669)],
  [Color(0xFFF472B6), Color(0xFFDB2777)],
  [Color(0xFFFBBF24), Color(0xFFD97706)],
  [Color(0xFFA78BFA), Color(0xFF7C3AED)],
  [Color(0xFF22D3EE), Color(0xFF0891B2)],
];

List<Color> toneFor(int seed) => _tones[seed.abs() % _tones.length];

int seedOf(String text) =>
    text.codeUnits.fold<int>(0, (sum, c) => sum + c);

class AppUserAvatar extends ConsumerWidget {
  const AppUserAvatar({
    super.key,
    required this.user,
    this.size = 44,
    this.showOnline = false,
  });

  final AppUser user;
  final double size;
  final bool showOnline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Akun yang sedang masuk: foto terbaru dari Edit Profil menang.
    final me = ref.watch(authControllerProvider.select((s) => s.user));
    final isMe = me?.username == user.username;
    final photo = isMe ? (me?.avatarPath ?? user.avatarPath) : user.avatarPath;

    // Foto profil (bila ada) selalu menang atas inisial. Tanpa foto: warna
    // dan inisial dari username, sama dengan di profil, linimasa, dan komentar.
    final avatar = UserAvatar(
      initials: AvatarStyle.initialsOf(user.username),
      imagePath: photo,
      size: size,
      glass: false,
      color: AvatarStyle.colorFor(user.username),
    );

    if (!(showOnline && user.online)) {
      return SizedBox(width: size, height: size, child: avatar);
    }
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * .28,
              height: size * .28,
              decoration: BoxDecoration(
                color: AppColors.success.surfaceTone,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.lineTone, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pengganti foto (belum ada image_picker / storage): gradien + ikon gambar.
class ImagePlaceholder extends StatelessWidget {
  const ImagePlaceholder({
    super.key,
    required this.seed,
    this.icon = FeatureIcons.image,
    this.iconSize = 36,
  });

  final int seed;
  final WtsIcon icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final tone = toneFor(seed);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tone[0].withValues(alpha: .55).surfaceTone,
            tone[1].withValues(alpha: .75).surfaceTone,
          ],
        ),
      ),
      child: Center(
        child: AppIcon(
          icon,
          size: iconSize,
          color: Colors.white.withValues(alpha: .9),
        ),
      ),
    );
  }
}

/// Logo WTS digambar langsung dengan CustomPainter (tas belanja + huruf W)
/// sesuai desain pada Dokumentasi WTS, bukan foto tempel.
class WtsLogoMark extends StatelessWidget {
  const WtsLogoMark({super.key, this.size = 30});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _WtsLogoPainter(
          primary: AppColors.primary,
          accent: Color(0xFF0F296B).textTone,
        ),
      ),
    );
  }
}

class _WtsLogoPainter extends CustomPainter {
  _WtsLogoPainter({required this.primary, required this.accent});

  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final handlePaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromLTWH(w * 0.31, h * 0.06, w * 0.38, h * 0.24),
      3.14,
      3.14,
      false,
      handlePaint,
    );

    final bagRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.12, h * 0.24, w * 0.76, h * 0.68),
      Radius.circular(w * 0.18),
    );

    final bagPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [primary.surfaceTone, accent.surfaceTone],
      ).createShader(bagRRect.outerRect);

    canvas.drawRRect(bagRRect, bagPaint);

    final wPath = Path()
      ..moveTo(w * 0.25, h * 0.43)
      ..lineTo(w * 0.35, h * 0.74)
      ..lineTo(w * 0.50, h * 0.54)
      ..lineTo(w * 0.65, h * 0.74)
      ..lineTo(w * 0.75, h * 0.43);

    final wPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(wPath, wPaint);
  }

  @override
  bool shouldRepaint(covariant _WtsLogoPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.accent != accent;
}

/// Visual foto produk lokal (in-memory / tanpa package eksternal & tanpa folder baru)
/// dengan ilustrasi barang sesuai judul/kategori dan sudut pandang foto.
class ProductPhotoView extends StatelessWidget {
  const ProductPhotoView({
    super.key,
    required this.seed,
    this.category,
    this.title,
    this.angleIndex = 0,
    this.iconSize = 38,
  });

  final int seed;
  final String? category;
  final String? title;
  final int angleIndex;
  final double iconSize;

  WtsIcon _iconForProduct() {
    final t = (title ?? '').toLowerCase();
    if (t.contains('kalkulator')) return FeatureIcons.calculator;
    if (t.contains('laptop') || t.contains('asus')) {
      return FeatureIcons.laptop;
    }
    if (t.contains('mouse')) return FeatureIcons.mouse;
    if (t.contains('proyektor')) return FeatureIcons.videocam;
    if (t.contains('esp32') || t.contains('breadboard') || category == 'IoT') {
      return FeatureIcons.memory;
    }
    if (t.contains('jas') || t.contains('almamater')) {
      return FeatureIcons.clothes;
    }
    if (t.contains('buku') ||
        t.contains('modul') ||
        category == 'Buku' ||
        category == 'Buku/Modul') {
      return FeatureIcons.fileText;
    }
    switch (category) {
      case 'Alat Praktikum':
        return FeatureIcons.science;
      case 'Jas Lab':
      case 'Pakaian/Almamater':
        return FeatureIcons.clothes;
      case 'Laptop & Aksesoris':
        return FeatureIcons.laptop;
      case 'Elektronik':
        return FeatureIcons.devices;
      case 'Alat Tulis/Gambar':
        return FeatureIcons.draw;
      case 'Perlengkapan Kos':
      case 'Perabot':
      case 'Kos':
        return FeatureIcons.chair;
      case 'Jasa':
        return FeatureIcons.science;
      default:
        return FeatureIcons.package;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tone = toneFor(seed + angleIndex);
    const angles = [
      'Foto Utama',
      'Detail Kondisi',
      'Kelengkapan',
      'Sisi Samping',
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tone[0].withValues(alpha: .82).surfaceTone,
            tone[1].withValues(alpha: .95).surfaceTone,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -14,
            bottom: -14,
            child: AppIcon(
              _iconForProduct(),
              size: iconSize * 2.1,
              color: Colors.white.withValues(alpha: .16),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .22).surfaceTone,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .45).lineTone,
                    ),
                  ),
                  child: AppIcon(
                    _iconForProduct(),
                    size: iconSize,
                    color: Colors.white.textTone,
                  ),
                ),
                if (iconSize >= 48) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .25).surfaceTone,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      angles[angleIndex % angles.length],
                      style: TextStyle(
                        color: Colors.white.textTone,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ToneStatusPill extends StatelessWidget {
  const ToneStatusPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          height: 1.15,
        ),
      ),
    );
  }
}

/// Maskot untuk tiap kondisi kosong/galat (aset dari paket desain).
abstract final class EmptyMascots {
  /// Lebar maskot yang SAMA di semua layar kosong (desain #109-#114).
  static const double width = 190;

  static const String notif = 'assets/images/mascot_notif_kosong.webp';
  static const String offline = 'assets/images/mascot_offline.webp';
  static const String product = 'assets/images/mascot_produk_tidak_ditemukan.webp';
  static const String post = 'assets/images/mascot_postingan_kosong.webp';
  static const String search = 'assets/images/mascot_pencarian_kosong.webp';
  static const String noSaved = 'assets/images/mascot_belum_tersimpan.webp';
  static const String noFavorite = 'assets/images/mascot_belum_favorit.webp';

  // Maskot buatan sendiri untuk kondisi yang tidak digambar di desain.
  static const String noPosts = 'assets/images/mascot_postingan_kosong.webp';
  static const String noComments = 'assets/images/mascot_komentar_kosong.webp';
  static const String noTransactions =
      'assets/images/mascot_transaksi_kosong.webp';
  static const String noChats = 'assets/images/mascot_chat_kosong.webp';
  static const String noReports = 'assets/images/mascot_laporan_kosong.webp';
  static const String noBlocked = 'assets/images/mascot_blokir_kosong.webp';
}

/// Satu komponen untuk semua kondisi kosong/galat (#108-#114): maskot di
/// tengah, judul tebal, penjelasan abu, dan satu tombol aksi.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon,
    this.mascot,
    required this.title,
    this.message,
    this.action,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
    this.outlined = false,
  });

  /// Cadangan bila [mascot] tidak diisi.
  final WtsIcon? icon;

  /// Path aset maskot (lihat [EmptyMascots]).
  final String? mascot;
  final String title;
  final String? message;

  /// Tombol kustom. Bila null dan [actionLabel] + [onAction] diisi, dibuat
  /// tombol pil biru standar desain.
  final Widget? action;
  final String? actionLabel;
  final VoidCallback? onAction;
  final WtsIcon? actionIcon;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    const mascotWidth = EmptyMascots.width;
    Widget? button = action;
    if (button == null && actionLabel != null && onAction != null) {
      button = _EmptyActionButton(
        label: actionLabel!,
        onTap: onAction!,
        icon: actionIcon,
        outlined: outlined,
      );
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (mascot != null)
              Image.asset(
                  mascot!,
                  width: mascotWidth,
                  fit: BoxFit.contain,
                  errorBuilder: (_, error, _) {
                  debugPrint('Maskot gagal dimuat: $mascot ($error)');
                  return const SizedBox.shrink();
                },
                )
            else if (icon != null)
              AppIcon(
                icon!,
                size: 56,
                color: AppColors.primary.withValues(alpha: .6),
              ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink.textTone,
                height: 1.25,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.muted.textTone,
                ),
              ),
            ],
            if (button != null) ...[const SizedBox(height: 22), button],
          ],
        ),
      ),
    );
  }
}

class _EmptyActionButton extends StatelessWidget {
  const _EmptyActionButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.outlined = false,
  });

  final String label;
  final VoidCallback onTap;
  final WtsIcon? icon;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? const Color(0xFF2744D4) : Colors.white;
    return Material(
      color: (outlined ? Colors.white : Colors.transparent).surfaceTone,
      shape: StadiumBorder(
        side: outlined
            ? BorderSide(color: Color(0xFF2744D4).lineTone, width: 1.2)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: outlined
            ? null
            : BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF2744D4).surfaceTone, Color(0xFF4470F8).surfaceTone],
                ),
              ),
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 46,
            constraints: const BoxConstraints(minWidth: 150),
            padding: const EdgeInsets.symmetric(horizontal: 28),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  AppIcon(icon!, size: 18, color: fg),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: fg.textTone,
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

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.onRetry, this.message});

  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      mascot: EmptyMascots.offline,
      title: 'Tidak ada koneksi',
      message: message ?? 'Periksa jaringan internet anda dan coba lagi',
      actionLabel: 'Coba lagi',
      actionIcon: FeatureIcons.refresh,
      onAction: onRetry,
    );
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.height, this.width, this.radius = 18});

  final double? height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Color(0xFFDCE4F5).surfaceTone,
      highlightColor: Color(0xFFF5F8FF).surfaceTone,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: Colors.white.surfaceTone,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

OutlineInputBorder _border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: color.lineTone, width: 1.2),
    );

/// Gaya kolom isian bergaya kaca (dipakai di seluruh fitur).
InputDecoration glassInput({
  String? hint,
  String? label,
  WtsIcon? prefix,
  String? prefixText,
  Widget? suffix,
  String? errorText,
}) {
  return InputDecoration(
    hintText: hint,
    labelText: label,
    prefixIcon: prefix == null ? null : AppIcon(prefix, size: 20),
    prefixText: prefixText,
    suffixIcon: suffix,
    errorText: errorText,
    filled: true,
    fillColor: Colors.white.withValues(alpha: .72).surfaceTone,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: _border(Colors.transparent),
    enabledBorder: _border(Colors.transparent),
    focusedBorder: _border(AppColors.primary),
    errorBorder: _border(AppColors.danger),
    focusedErrorBorder: _border(AppColors.danger),
  );
}

/// Kolom cari + tombol filter (dipakai Market dan Chat).
class GlassSearchField extends StatelessWidget {
  const GlassSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.onFilterTap,
    this.filterCount = 0,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onFilterTap;
  final int filterCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            decoration: glassInput(hint: hint, prefix: FeatureIcons.search),
          ),
        ),
        if (onFilterTap != null) ...[
          const SizedBox(width: 10),
          Badge(
            isLabelVisible: filterCount > 0,
            label: Text('$filterCount'),
            child: Material(
              color: Colors.white.withValues(alpha: .72).surfaceTone,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onFilterTap,
                child: SizedBox(
                  width: 50,
                  height: 50,
                  child: AppIcon(FeatureIcons.filter, color: AppColors.ink.textTone),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}