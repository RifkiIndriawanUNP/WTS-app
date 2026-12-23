import 'package:wts/shared/widgets/wts_back_button.dart';
import 'package:flutter/material.dart' hide Text;

import 'auth_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Header langkah: tombol kembali + bar progres + "1/2".
class StepProgressHeader extends StatelessWidget {
  const StepProgressHeader({
    super.key,
    required this.current,
    required this.total,
    required this.onBack,
  });

  final int current;
  final int total;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final done = current >= total;

    return Row(
      children: [
        WtsBackButton(onTap: onBack),
        const SizedBox(width: 12),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final fill = box.maxWidth * current / total;
              return SizedBox(
                height: 8,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AuthColors.track,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: done ? box.maxWidth : fill - 4,
                      decoration: BoxDecoration(
                        color: AuthColors.blue,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    if (!done)
                      const Positioned(
                        right: 4,
                        top: 1,
                        child: SizedBox(
                          width: 6,
                          height: 6,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AuthColors.blue,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$current/$total',
          style: authText(
            size: 14,
            weight: FontWeight.w800,
            color: AuthColors.blue,
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}
