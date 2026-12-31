import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Efek karet ringan: hanya aktif saat ditekan tahan (hold). Setelah ditahan,
/// elemen mengecil sedikit, bisa ditarik mengikuti jari, lalu kembali dengan
/// satu pantulan halus saat dilepas. Selama ditarik hanya [Transform] yang
/// diperbarui; isi widget tidak dibangun ulang.
///
/// Ketukan biasa ([onTap]) dan geseran cepat (scroll daftar induk) tetap
/// lewat normal tanpa terganggu efek karet.
class RubberBand extends StatefulWidget {
  const RubberBand({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  static const double maxPull = 8; // px tarikan maksimum
  static const Duration holdDuration = Duration(milliseconds: 250);

  @override
  State<RubberBand> createState() => _RubberBandState();
}

class _RubberBandState extends State<RubberBand>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<Offset> _pull = ValueNotifier(Offset.zero);
  late final AnimationController _back = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  )..addListener(() {
      _pull.value = _from * (1 - Curves.easeOutBack.transform(_back.value));
    });
  Offset _from = Offset.zero;
  Offset? _start;
  int? _pointer;
  Size _size = Size.zero;
  bool _pressed = false;

  bool _canPull() {
    if (!mounted || !widget.enabled) return false;
    final size = context.size;
    // Panel besar (sheet) tidak diberi efek dan tetap boleh di-scroll.
    return size != null && !size.isEmpty && size.height <= 480;
  }

  void _hold(int pointer, Offset position) {
    if (!_canPull()) return;
    final size = context.size!;
    _back.stop();
    _size = size;
    _pointer = pointer;
    _start = position;
    setState(() => _pressed = true);
  }

  // Makin jauh ditarik, makin berat.
  double _band(double d) => d * RubberBand.maxPull / (d.abs() + 60);

  void _move(PointerMoveEvent e) {
    final start = _start;
    if (start == null || e.pointer != _pointer) return;
    final d = e.position - start;
    _pull.value = Offset(_band(d.dx), _band(d.dy));
  }

  void _release([PointerEvent? e]) {
    if (e != null && _pointer != null && e.pointer != _pointer) return;
    if (_start == null) return;
    _start = null;
    _pointer = null;
    _from = _pull.value;
    _back.forward(from: 0);
    if (mounted) {
      setState(() => _pressed = false);
    }
  }

  @override
  void didUpdateWidget(covariant RubberBand oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      _release();
    }
  }

  @override
  void dispose() {
    _back.dispose();
    _pull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerMove: _move,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: RawGestureDetector(
        behavior: HitTestBehavior.translucent,
        gestures: <Type, GestureRecognizerFactory>{
          ElasticDragGuard:
              GestureRecognizerFactoryWithHandlers<ElasticDragGuard>(
            () => ElasticDragGuard(
              canClaim: _canPull,
              onHold: _hold,
              onCancel: _release,
            ),
            (instance) {
              instance.canClaim = _canPull;
              instance.onHold = _hold;
              instance.onCancel = _release;
            },
          ),
        },
        child: ValueListenableBuilder<Offset>(
          valueListenable: _pull,
          builder: (_, pull, child) {
            final w = _size.width < 40 ? 40.0 : _size.width;
            final h = _size.height < 40 ? 40.0 : _size.height;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..translateByDouble(pull.dx, pull.dy, 0, 1)
                ..scaleByDouble(
                  1 + pull.dx.abs() / w,
                  1 + pull.dy.abs() / h,
                  1,
                  1,
                ),
              child: child,
            );
          },
          child: AnimatedScale(
            scale: _pressed ? .97 : 1,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Menahan gesture drag dari scrollable induk dan membatalkan [onTap] hanya
/// setelah pengguna menekan tahan ([holdDuration]), sehingga ketukan biasa dan
/// geseran scroll tetap berjalan normal.
class ElasticDragGuard extends OneSequenceGestureRecognizer {
  ElasticDragGuard({
    required this.canClaim,
    this.holdDuration = RubberBand.holdDuration,
    this.onHold,
    this.onCancel,
  });

  bool Function() canClaim;
  Duration holdDuration;
  void Function(int pointer, Offset position)? onHold;
  VoidCallback? onCancel;

  int? _pointer;
  Offset? _origin;
  Offset? _latest;
  bool _accepted = false;
  bool _rejected = false;
  Timer? _timer;

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (!canClaim() || _pointer != null) return;
    _pointer = event.pointer;
    _origin = event.position;
    _latest = event.position;
    _accepted = false;
    _rejected = false;
    startTrackingPointer(event.pointer, event.transform);
    _timer = Timer(holdDuration, () {
      final pointer = _pointer;
      if (pointer == null || _rejected || _accepted) return;
      _accepted = true;
      resolve(GestureDisposition.accepted);
      onHold?.call(pointer, _latest ?? _origin!);
    });
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _pointer) return;
    if (event is PointerMoveEvent) {
      _latest = event.position;
      final origin = _origin;
      if (!_accepted &&
          origin != null &&
          (event.position - origin).distance > kTouchSlop) {
        _cancelTimer();
        _rejected = true;
        resolve(GestureDisposition.rejected);
        onCancel?.call();
        stopTrackingPointer(event.pointer);
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _cancelTimer();
      if (!_accepted && !_rejected) {
        _rejected = true;
        resolve(GestureDisposition.rejected);
      }
      onCancel?.call();
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void rejectGesture(int pointer) {
    if (pointer == _pointer) {
      _cancelTimer();
      _rejected = true;
      onCancel?.call();
      stopTrackingPointer(pointer);
    }
    super.rejectGesture(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _cancelTimer();
    _pointer = null;
    _origin = null;
    _latest = null;
    _accepted = false;
    _rejected = false;
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  @override
  String get debugDescription => 'elastic drag guard';
}
