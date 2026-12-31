import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/liquid_glass.dart';
import 'package:flutter/material.dart';
import 'package:wts/shared/widgets/app_icons.dart';

/// Tombol kembali tunggal untuk seluruh aplikasi: lingkaran putih dengan tepi
/// tipis dan ikon "<" yang selalu sama (ukuran dan ketebalan). Semua halaman
/// memakai ini supaya tidak ada lagi tombol kembali yang polos, lebih besar,
/// atau lebih tebal dari halaman lain.
class WtsBackButton extends StatelessWidget {
  const WtsBackButton({
    super.key,
    this.onTap,
    this.fill,
    this.size = kWtsBackButtonSize,
    this.color = const Color(0xFF1E293B),
  });

  /// Kosong = kembali ke halaman sebelumnya (`Navigator.maybePop`).
  final VoidCallback? onTap;

  /// Latar; isi dengan putih transparan bila tombol berada di atas foto.
  final Color? fill;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Kembali',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap ?? () => Navigator.of(context).maybePop(),
        child: _surface(
          SizedBox(
            width: size,
            height: size,
            child: Center(
              child: AppIcon(FeatureIcons.chevronLeft, size: 22, color: color),
            ),
          ),
        ),
      ),
    );
  }

  Widget _surface(Widget icon) => isWhiteFill(fill)
      ? LiquidGlass(child: icon)
      : DecoratedBox(
          decoration: BoxDecoration(
            color: fill.surfaceTone,
            shape: BoxShape.circle,
          ),
          child: icon,
        );
}

/// Ukuran baku tombol kembali.
const double kWtsBackButtonSize = 44;
