import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart';

import 'liquid_glass.dart';
import 'press_scale.dart';

/// Tombol halaman berbahan Liquid Glass. [page] dimulai dari 0.
class GlassPagination extends StatelessWidget {
  const GlassPagination({
    super.key,
    required this.page,
    required this.pageCount,
    required this.onChanged,
    this.accent = const Color(0xFF2563EB),
  });

  final int page;
  final int pageCount;
  final ValueChanged<int> onChanged;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    // Halaman pertama, terakhir, dan tetangga halaman aktif; sisanya "…".
    final shown = <int>{
      0,
      page - 1,
      page,
      page + 1,
      pageCount - 1,
    }.where((i) => i >= 0 && i < pageCount).toList()..sort();
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        _button(
          const Icon(Icons.chevron_left_rounded, size: 22),
          'Sebelumnya',
          page > 0 ? () => onChanged(page - 1) : null,
        ),
        for (var n = 0; n < shown.length; n++) ...[
          if (n > 0 && shown[n] - shown[n - 1] > 1) const Text('…'),
          _button(
            Text(
              '${shown[n] + 1}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color:
                    (shown[n] == page ? Colors.white.textTone : Colors.black87.textTone).textTone,
              ),
            ),
            'Halaman ${shown[n] + 1}',
            () => onChanged(shown[n]),
            selected: shown[n] == page,
          ),
        ],
        _button(
          const Icon(Icons.chevron_right_rounded, size: 22),
          'Berikutnya',
          page < pageCount - 1 ? () => onChanged(page + 1) : null,
        ),
      ],
    );
  }

  Widget _button(
    Widget child,
    String label,
    VoidCallback? onTap, {
    bool selected = false,
  }) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: PressScale(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: selected ? null : onTap,
          child: LiquidGlass(
            tintColor: selected ? accent.surfaceTone : null,
            tintOpacity: selected ? 0.78 : null,
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              child: Opacity(opacity: onTap == null ? 0.3 : 1, child: child),
            ),
          ),
        ),
      ),
    );
  }
}
