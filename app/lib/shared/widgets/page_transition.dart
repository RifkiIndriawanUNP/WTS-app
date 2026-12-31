import 'package:flutter/material.dart';

/// Animasi masuk-keluar sederhana: geser dari kanan sambil memudar.
/// Saat kembali, animasinya diputar terbalik.
class SlideFadeTransitions extends PageTransitionsBuilder {
  const SlideFadeTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0.18, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
