import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/liquid_glass.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/shared/widgets/app_icons.dart';

/// Ukuran baku header: semua halaman utama memakai angka yang sama.
const double kWtsHeaderHeight = 44;
const double kWtsLogoSize = 40;
const double kWtsTitleSize = 20;
const EdgeInsets kWtsHeaderPadding = EdgeInsets.fromLTRB(16, 10, 16, 10);
BorderSide get kWtsButtonBorder =>
    BorderSide(color: Color(0xFFDDE3F3).lineTone);

TextStyle wtsTitleStyle(Color color) => TextStyle(
  fontSize: kWtsTitleSize,
  fontWeight: FontWeight.w800,
  color: color.textTone,
  height: 1.2,
);

/// Tombol bulat di header (pengaturan, cari, tutup).
class WtsHeaderButton extends StatelessWidget {
  const WtsHeaderButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: LiquidGlass(
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: kWtsHeaderHeight,
              height: kWtsHeaderHeight,
              child: Center(
                child: WIcon(icon, size: 22, color: Color(0xFF1E293B).textTone),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
