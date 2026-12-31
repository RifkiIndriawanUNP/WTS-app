import 'package:flutter/material.dart';

import 'liquid_glass.dart';

/// Permukaan sheet/overlay (mis. hanya sudut atas yang membulat).
/// Tampilannya mengikuti [LiquidGlass].
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.vertical(top: Radius.circular(28)),
    this.constraints,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final BoxConstraints? constraints;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      borderRadius: borderRadius,
      tintOpacity: LiquidGlassStyle.panelTintOpacity,
      child: constraints == null
          ? child
          : ConstrainedBox(constraints: constraints!, child: child),
    );
  }
}
