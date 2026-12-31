import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart';

/// Skeleton loading bersama untuk semua halaman.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});

  /// Daftar baris: chat, notifikasi, komentar, transaksi, dsb.
  Skeleton.list({super.key, int count = 6})
    : child = _pad(Column(children: [for (var i = 0; i < count; i++) _row()]));

  /// Grid produk dua kolom.
  Skeleton.grid({super.key, int rows = 3})
    : child = _pad(
        Column(
          children: [
            for (var i = 0; i < rows; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: const [
                    Expanded(child: SkeletonBox(height: 210)),
                    SizedBox(width: 12),
                    Expanded(child: SkeletonBox(height: 210)),
                  ],
                ),
              ),
          ],
        ),
      );

  /// Detail produk: foto, judul, harga, deskripsi, penjual.
  Skeleton.product({super.key})
    : child = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(height: 320, radius: 0),
          _pad(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBox(width: 220, height: 22),
                const SizedBox(height: 12),
                const SkeletonBox(width: 120, height: 20),
                const SizedBox(height: 20),
                const SkeletonBox(height: 80),
                const SizedBox(height: 16),
                _row(),
              ],
            ),
          ),
        ],
      );

  /// Profil: sampul, avatar, nama, tab, daftar.
  Skeleton.profile({super.key})
    : child = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ukuran mengikuti header profil asli (avatar di kiri).
          Builder(
            builder: (context) {
              final coverH = MediaQuery.paddingOf(context).top + 200;
              return SizedBox(
                height: coverH + 46,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: SkeletonBox(height: coverH, radius: 0),
                    ),
                    Positioned(
                      left: 20,
                      top: coverH - 38,
                      child: const SkeletonBox(
                        width: 84,
                        height: 84,
                        radius: 42,
                      ),
                    ),
                    Positioned(
                      right: 20,
                      top: coverH + 6,
                      child: const SkeletonBox(
                        width: 108,
                        height: 34,
                        radius: 17,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 160, height: 22),
                SizedBox(height: 8),
                SkeletonBox(width: 220, height: 14),
              ],
            ),
          ),
          _pad(
            Column(children: [const SkeletonBox(height: 40), _row(), _row()]),
          ),
        ],
      );

  /// Ruang chat: gelembung kiri dan kanan.
  Skeleton.bubbles({super.key})
    : child = _pad(
        Column(
          children: [
            for (var i = 0; i < 7; i++)
              Align(
                alignment: i.isEven
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SkeletonBox(
                    width: 150.0 + (i % 3) * 40,
                    height: 42,
                    radius: 18,
                  ),
                ),
              ),
          ],
        ),
      );

  final Widget child;

  static Widget _pad(Widget child) =>
      Padding(padding: const EdgeInsets.all(16), child: child);

  static Widget _row() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(width: 44, height: 44, radius: 22),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 140, height: 14),
              SizedBox(height: 8),
              SkeletonBox(height: 12),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
      // Aman di dalam daftar maupun sebagai isi halaman penuh.
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        primary: false,
        child: widget.child,
      ),
    );
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 10,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Color(0xFFE6E9F2).surfaceTone,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// Satu kartu produk di grid Market: foto, nama, harga, penjual.
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const _Shine(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: SkeletonBox(width: double.infinity, radius: 16)),
          SizedBox(height: 10),
          SkeletonBox(width: 120, height: 13),
          SizedBox(height: 8),
          SkeletonBox(width: 80, height: 15),
          SizedBox(height: 8),
          SkeletonBox(width: 100, height: 11),
          SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Detail produk lengkap dengan tombol kembali dan bar aksi bawah.
class ProductDetailSkeleton extends StatelessWidget {
  const ProductDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(child: Skeleton.product()),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircleAvatar(
                    radius: 23,
                    backgroundColor: Colors.white.surfaceTone,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: _Shine(
              child: Row(
                children: [
                  SkeletonBox(width: 52, height: 52, radius: 26),
                  SizedBox(width: 12),
                  Expanded(child: SkeletonBox(height: 52, radius: 26)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Ruang chat: header, (info barang), gelembung pesan, dan kolom ketik.
class ChatRoomSkeleton extends StatelessWidget {
  const ChatRoomSkeleton({super.key, this.market = false});

  final bool market;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _Shine(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                SkeletonBox(width: 44, height: 44, radius: 22),
                SizedBox(width: 10),
                SkeletonBox(width: 40, height: 40, radius: 20),
                SizedBox(width: 10),
                SkeletonBox(width: 130, height: 16),
              ],
            ),
          ),
        ),
        if (market)
          const _Shine(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: SkeletonBox(
                width: double.infinity,
                height: 72,
                radius: 16,
              ),
            ),
          ),
        Expanded(child: Skeleton.bubbles()),
        const SafeArea(
          top: false,
          child: _Shine(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SkeletonBox(
                width: double.infinity,
                height: 52,
                radius: 26,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Denyut tanpa scroll, untuk bagian berukuran tetap.
class _Shine extends StatefulWidget {
  const _Shine({required this.child});

  final Widget child;

  @override
  State<_Shine> createState() => _ShineState();
}

class _ShineState extends State<_Shine> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
    child: widget.child,
  );
}
