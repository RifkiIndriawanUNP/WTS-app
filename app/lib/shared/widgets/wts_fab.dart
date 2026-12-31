import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart';
import 'package:wts/core/router/nav_collapse.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/shared/widgets/liquid_glass.dart';

/// Tombol aksi melayang tunggal (Home, Market, Pesan): ukuran, warna, posisi,
/// dan animasi sama. Letakkan langsung sebagai anak [Stack].
class WtsFab extends StatelessWidget {
  const WtsFab({
    super.key,
    required this.icon,
    required this.label,
    required this.collapsed,
    required this.onTap,
    this.color = const Color(0xFF2563EB),
    this.loading = false,
  });

  final WtsIcon icon;
  final String label;
  final bool collapsed;
  final VoidCallback onTap;
  final Color color;

  /// Lingkaran loading yang melingkari tombol (unggahan sedang berjalan).
  final bool loading;

  static const double _ringGap = 6;

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeInOutCubic,
      right: collapsed ? kNavCollapsedLeft : kNavSideGap,
      bottom: navFabBottom(context, collapsed: collapsed, fabSize: kNavCircle),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Semantics(
            button: true,
            label: label,
            child: LiquidGlass(
              borderRadius: BorderRadius.circular(kNavCircle / 2),
              tintColor: color.surfaceTone,
              tintOpacity: 0.78,
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onTap,
                  child: SizedBox(
                    width: kNavCircle,
                    height: kNavCircle,
                    child: Center(
                      child: AppIcon(icon, size: 24, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (loading)
            Positioned(
              left: -_ringGap,
              top: -_ringGap,
              right: -_ringGap,
              bottom: -_ringGap,
              child: IgnorePointer(
                child: CircularProgressIndicator(
                  strokeWidth: 3.5,
                  color: color.textTone,
                  semanticsLabel: 'Mengunggah',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
