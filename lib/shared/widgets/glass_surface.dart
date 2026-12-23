import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// Permukaan "frosted glass" untuk sheet/overlay berbentuk bebas (mis. hanya
/// sudut atas yang membulat), sesuai aturan dokum: "Overlay/button sheet
/// gunakan frosted glass". Untuk kartu persegi biasa pakai GlassContainer.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.vertical(top: Radius.circular(28)),
    this.blur = 24,
    this.opacity = .86,
    this.constraints,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double blur;
  final double opacity;
  final BoxConstraints? constraints;

  @override
  Widget build(BuildContext context) {
    final body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: (opacity + .1).clamp(0, 1)),
            Colors.white.withValues(alpha: opacity),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: .85)),
      ),
      child: constraints == null
          ? child
          : ConstrainedBox(constraints: constraints!, child: child),
    );
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: body,
      ),
    );
  }
}
