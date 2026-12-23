import 'package:flutter/material.dart';
import 'package:wts/core/theme/dark_filter.dart';

/// Progres 4 tahap COD (Disepakati > Dikirim > Sampai > Diterima), memakai
/// gambar utuh dari paket desain (satu gambar per keadaan).
///
/// [reached] = jumlah tahap yang sudah dilalui (0..4).
class TxProgressStrip extends StatelessWidget {
  const TxProgressStrip({
    super.key,
    required this.reached,
    required this.isSeller,
    this.cancelled = false,
    this.hadAgreement = false,
  });

  final int reached;

  /// Tidak lagi memengaruhi gambar (label sama untuk penjual dan pembeli).
  final bool isSeller;

  /// Dibatalkan/ditutup: tahap ke-2 tampil merah "Dibatalkan".
  final bool cancelled;

  /// Pada transaksi batal: apakah kesepakatan sempat terjadi (tahap 1 aktif).
  final bool hadAgreement;

  static const _states = [
    'tx_0_belum',
    'tx_1_disepakati',
    'tx_2_dikirim',
    'tx_3_sampai',
    'tx_4_selesai',
  ];

  String get _asset {
    if (cancelled) {
      return hadAgreement ? 'tx_batal' : _states[0];
    }
    return _states[reached.clamp(0, 4)];
  }

  @override
  Widget build(BuildContext context) {
    return Undarken(
      child: Image.asset(
        'assets/images/$_asset.webp',
        width: double.infinity,
        fit: BoxFit.fitWidth,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => const SizedBox(height: 70),
      ),
    );
  }
}
