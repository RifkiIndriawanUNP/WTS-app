import 'package:wts/core/theme/dark_palette.dart';
import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../../core/network/connectivity.dart';
import 'common_widgets.dart';

/// Menutup aplikasi dengan layar "Tidak ada koneksi" (desain #109) selama
/// perangkat offline, dan membukanya lagi otomatis begitu internet kembali.
/// Dipasang sekali di atas navigator (lewat LiquidBackground).
class OfflineGate extends StatefulWidget {
  const OfflineGate({super.key, required this.child});

  final Widget child;

  @override
  State<OfflineGate> createState() => _OfflineGateState();
}

class _OfflineGateState extends State<OfflineGate> {
  StreamSubscription<bool>? _sub;
  bool _offline = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    checkOnline().then(_set);
    _sub = onlineChanges().listen(_set);
  }

  void _set(bool online) {
    if (!mounted || _offline == !online) {
      return;
    }
    setState(() => _offline = !online);
  }

  Future<void> _retry() async {
    if (_checking) {
      return;
    }
    setState(() => _checking = true);
    final online = await checkOnline();
    if (!mounted) {
      return;
    }
    setState(() => _checking = false);
    _set(online);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_offline)
          Positioned.fill(
            child: Material(
              color: Colors.white.surfaceTone,
              child: SafeArea(child: ErrorState(onRetry: _retry)),
            ),
          ),
      ],
    );
  }
}
