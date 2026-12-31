/// Kartu aksi chat market yang "diperkecil" ke maskot tahap, dengan animasi
/// seperti membuka/menutup aplikasi di iOS.
library;

import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/shared/widgets/feature_icons.dart';

class AppWindowCard extends StatefulWidget {
  const AppWindowCard({
    super.key,
    required this.open,
    required this.onMinimize,
    required this.iconKey,
    required this.icon,
    required this.child,
  });

  final bool open;
  final VoidCallback onMinimize;

  /// Widget tujuan (maskot di header).
  final GlobalKey iconKey;

  /// Tampilan "ikon aplikasi" di ujung animasi.
  final Widget icon;
  final Widget child;

  @override
  State<AppWindowCard> createState() => _AppWindowCardState();
}

class _AppWindowCardState extends State<AppWindowCard>
    with SingleTickerProviderStateMixin {
  static const _curve = Cubic(0.32, 0.72, 0, 1);

  /// 0 = kartu terbuka penuh, 1 = menjadi ikon.
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: widget.open ? 0 : 1,
  );
  final _cardKey = GlobalKey();
  OverlayEntry? _flight;

  /// Kartu memakan tempat di daftar chat.
  late bool _space = widget.open;

  /// Kartu asli terlihat (false selama animasi).
  late bool _visible = widget.open;

  /// Nomor animasi terbaru; animasi lama yang terpotong diabaikan.
  int _run = 0;

  @override
  void didUpdateWidget(covariant AppWindowCard old) {
    super.didUpdateWidget(old);
    if (old.open == widget.open) return;
    // Posisi baru bisa diukur dan overlay baru bisa disisipkan setelah frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.open ? _expand() : _minimize();
    });
  }

  @override
  void dispose() {
    _removeFlight();
    _anim.dispose();
    super.dispose();
  }

  void _removeFlight() {
    _flight?.remove();
    _flight?.dispose();
    _flight = null;
  }

  Rect? _rectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    final overlay = Overlay.of(context).context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || overlay is! RenderBox) return null;
    return box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  }

  Future<void> _minimize() async {
    final run = ++_run;
    _removeFlight();
    final from = _rectOf(_cardKey);
    final to = _rectOf(widget.iconKey);
    if (from != null && to != null && !MediaQuery.disableAnimationsOf(context)) {
      _startFlight(from, to, opening: false);
      setState(() => _visible = false);
      await _anim.forward();
      if (!mounted || run != _run) return;
      _removeFlight();
    }
    _anim.value = 1;
    setState(() {
      _visible = false;
      _space = false;
    });
  }

  Future<void> _expand() async {
    final run = ++_run;
    _removeFlight();
    setState(() {
      _space = true;
      _visible = false;
    });
    // Beri AnimatedSize waktu mencapai tinggi penuh sebelum menggulir.
    await Future<void>.delayed(const Duration(milliseconds: 34));
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || run != _run) return;
    final card = _cardKey.currentContext;
    if (card != null && card.mounted) {
      await Scrollable.ensureVisible(card, alignment: .5);
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted || run != _run) return;
    final to = _rectOf(widget.iconKey);
    final from = _rectOf(_cardKey);
    if (from != null && to != null && !MediaQuery.disableAnimationsOf(context)) {
      _startFlight(from, to, opening: true);
      await _anim.reverse();
      if (!mounted || run != _run) return;
      _removeFlight();
    }
    _anim.value = 0;
    setState(() => _visible = true);
  }

  void _startFlight(Rect card, Rect icon, {required bool opening}) {
    final content = widget.child;
    final iconWidget = widget.icon;
    final entry = OverlayEntry(
      builder: (_) => AnimatedBuilder(
        animation: _anim,
        builder: (_, _) {
          final v = _anim.value;
          final t = opening
              ? 1 - _curve.transform(1 - v)
              : _curve.transform(v);
          final fade = ((t - .5) / .4).clamp(0.0, 1.0).toDouble();
          return Positioned.fromRect(
            rect: Rect.lerp(card, icon, t)!,
            child: IgnorePointer(
              child: Material(
                type: MaterialType.transparency,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Opacity(
                      opacity: 1 - fade,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          lerpDouble(24, icon.width / 2, t)!,
                        ),
                        child: ColoredBox(
                          color: Colors.white.surfaceTone,
                          child: FittedBox(
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            clipBehavior: Clip.hardEdge,
                            child: SizedBox(
                              width: card.width,
                              height: card.height,
                              child: content,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Opacity(
                      opacity: fade,
                      child: FittedBox(child: iconWidget),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    _flight = entry;
    Overlay.of(context).insert(entry);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: Duration(milliseconds: widget.open ? 1 : 260),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: !_space
          ? const SizedBox(width: double.infinity)
          : Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: .92,
                child: Visibility(
                  visible: _visible,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: Stack(
                    children: [
                      KeyedSubtree(key: _cardKey, child: widget.child),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Semantics(
                          button: true,
                          label: 'Perkecil kartu',
                          child: GestureDetector(
                            onTap: widget.onMinimize,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: 32,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white.surfaceTone,
                                shape: BoxShape.circle,
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x33000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: AppIcon(
                                FeatureIcons.minus,
                                size: 20,
                                color: const Color(0xFF475569).textTone,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
