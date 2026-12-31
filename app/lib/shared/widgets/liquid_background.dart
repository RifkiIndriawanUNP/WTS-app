import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart';

import 'offline_gate.dart';

/// Latar "liquid": gradien lembut + gumpalan warna yang bergerak pelan.
/// Dipasang sekali di MaterialApp.builder, sehingga kaca (blur) pada semua
/// layar punya sesuatu yang bisa diburamkan.
class LiquidBackground extends StatelessWidget {
  const LiquidBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? const [AppDark.page, AppDark.page, AppDark.page]
                  : const [
                      Color(0xFFCDE8FF),
                      Color(0xFFE3F3FF),
                      Color(0xFFD2ECFF),
                    ],
            ),
          ),
        ),
        OfflineGate(child: child),
      ],
    );
  }
}
