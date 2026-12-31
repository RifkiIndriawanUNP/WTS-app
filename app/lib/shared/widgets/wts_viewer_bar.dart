import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart';
import 'package:wts/shared/widgets/app_icons.dart';

/// Bilah atas penampil foto layar penuh: tutup, nomor halaman, aksi opsional.
class WtsViewerBar extends StatelessWidget {
  const WtsViewerBar({
    super.key,
    required this.index,
    required this.total,
    required this.onClose,
    this.trailing,
  });

  final int index;
  final int total;
  final VoidCallback onClose;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Row(
          children: [
            WtsViewerButton(
              icon: FeatureIcons.close,
              label: 'Tutup',
              onTap: onClose,
            ),
            const Spacer(),
            if (total > 1)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54.surfaceTone,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  '${index + 1}/$total',
                  style: TextStyle(
                    color: Colors.white.textTone,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Tombol bulat gelap transparan untuk di atas foto.
class WtsViewerButton extends StatelessWidget {
  const WtsViewerButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final WtsIcon icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.black54.surfaceTone,
            shape: BoxShape.circle,
          ),
          child: AppIcon(icon, color: Colors.white.textTone, size: 24),
        ),
      ),
    );
  }
}
