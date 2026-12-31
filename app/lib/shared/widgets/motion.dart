import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'liquid_glass.dart';

const _duration = Duration(milliseconds: 380);

/// Halaman masuk dengan memudar sambil naik sedikit.
Widget _rise(
  BuildContext _,
  Animation<double> a,
  Animation<double> _,
  Widget c,
) {
  final t = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
  return FadeTransition(
    opacity: t,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.08),
        end: Offset.zero,
      ).animate(t),
      child: c,
    ),
  );
}

Route<T> riseRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: _duration,
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: _rise,
);

Page<void> risePage(GoRouterState s, Widget page) => CustomTransitionPage(
  key: s.pageKey,
  transitionDuration: _duration,
  child: page,
  transitionsBuilder: _rise,
);

/// Halaman membesar dari kartu yang diketuk, seperti membuka aplikasi di iOS.
Page<void> expandPage(GoRouterState s, Widget page) => CustomTransitionPage(
  key: s.pageKey,
  transitionDuration: _duration,
  reverseTransitionDuration: _duration,
  child: page,
  transitionsBuilder: (_, a, _, c) => _Expand(animation: a, child: c),
);

/// Bungkus kartu agar posisinya diingat saat disentuh.
class TapOrigin extends StatelessWidget {
  const TapOrigin({super.key, required this.child});

  static Rect? last;
  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) {
      final box = context.findRenderObject() as RenderBox;
      last = box.localToGlobal(Offset.zero) & box.size;
    },
    child: child,
  );
}

class _Expand extends StatefulWidget {
  const _Expand({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  State<_Expand> createState() => _ExpandState();
}

class _ExpandState extends State<_Expand> {
  late final Rect? _from = TapOrigin.last;

  @override
  void initState() {
    super.initState();
    _from;
    TapOrigin.last = null;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final full = Offset.zero & size;
    final from =
        _from ??
        Rect.fromCenter(
          center: full.center,
          width: size.width * 0.8,
          height: size.height * 0.8,
        );
    return AnimatedBuilder(
      animation: widget.animation,
      child: widget.child,
      builder: (_, child) {
        final t = Curves.easeInOutCubic.transform(widget.animation.value);
        final r = Rect.lerp(from, full, t)!;
        return Stack(
          children: [
            Positioned.fromRect(
              rect: r,
              child: Opacity(
                opacity: (t * 2.5).clamp(0.0, 1.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28 * (1 - t)),
                  child: FittedBox(
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    child: SizedBox.fromSize(size: size, child: child),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Kapsul kaca yang "berubah bentuk" saat berpindah halaman.
class Morph extends StatelessWidget {
  const Morph({
    super.key,
    required this.tag,
    required this.icon,
    required this.child,
  });

  final String tag;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Hero(
    tag: tag,
    flightShuttleBuilder: (_, _, _, _, _) => LiquidGlass(
      child: Center(
        child: Icon(icon, size: 22, color: Colors.black87.textTone),
      ),
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

/// Memantul setiap kali [value] berubah, atau setiap diketuk bila kosong.
class Pop extends StatefulWidget {
  const Pop({super.key, required this.child, this.value});

  final Widget child;
  final Object? value;

  @override
  State<Pop> createState() => _PopState();
}

class _PopState extends State<Pop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.35), weight: 40),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.35,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 60,
    ),
  ]).animate(_c);

  @override
  void didUpdateWidget(Pop old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = ScaleTransition(scale: _scale, child: widget.child);
    if (widget.value != null) return child;
    return Listener(onPointerUp: (_) => _c.forward(from: 0), child: child);
  }
}
