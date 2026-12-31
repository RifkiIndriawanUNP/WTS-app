import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/core/l10n/tr_text.dart';
import 'package:wts/features/chat/presentation/chat_ui.dart'
    show ChatColors, kChatFont;
import 'package:wts/shared/widgets/liquid_glass.dart';

/// Tab bar bersama (Chat, Transaksi, Favorit). Pil biru Liquid Glass mengikuti
/// posisi geser PageView (bisa pecahan saat digeser), jadi ikut bergerak mulus.
class SwipeSegmented extends StatelessWidget {
  const SwipeSegmented({
    super.key,
    required this.listenable,
    required this.position,
    required this.labels,
    required this.onChanged,
  });

  final Listenable listenable;
  final double Function() position;
  final List<String> labels;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      borderRadius: BorderRadius.circular(25),
      padding: const EdgeInsets.all(3),
      shadow: false,
      elastic: false,
      child: SizedBox(
        height: 44,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth / labels.length;
            return ListenableBuilder(
              listenable: listenable,
              builder: (context, _) {
                final pos = position().clamp(0.0, labels.length - 1.0);
                final active = pos.round();
                return Stack(
                  children: [
                    Positioned(
                      left: w * pos,
                      top: 0,
                      bottom: 0,
                      width: w,
                      child: LiquidGlass(
                        borderRadius: BorderRadius.circular(22),
                        tintColor: ChatColors.segBlue.surfaceTone,
                        tintOpacity: 0.78,
                        shadow: false,
                        elastic: false,
                        child: const SizedBox.expand(),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < labels.length; i++)
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onChanged(i),
                              child: Center(
                                child: Text(
                                  labels[i],
                                  style: TextStyle(
                                    fontFamily: kChatFont,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color:
                                        (i == active
                                                ? Colors.white.textTone
                                                : ChatColors.ink.textTone)
                                            .textTone,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
