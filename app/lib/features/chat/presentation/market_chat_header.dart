/// Kartu produk + progres transaksi yang menempel di atas chat market.
library;

import 'package:flutter/material.dart';
import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/features/chat/domain/chat_models.dart';
import 'package:wts/features/chat/domain/market_chat.dart';
import 'package:wts/features/chat/presentation/chat_ui.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/shared/widgets/product_image.dart';

/// Berkas maskot tiap tahap di assets/images/. Dicoba berurutan sampai ada
/// yang termuat; cadangan terakhir tetap maskot, bukan ikon.
const List<List<String>> kStageMascots = [
  ['assets/images/maskot-sepakat.png', 'assets/images/maskot_sepakat.png'],
  ['assets/images/maskot-berangkat.png', 'assets/images/maskot_berangkat.png'],
  ['assets/images/maskot-sampai.png', 'assets/images/maskot_sampai.png'],
  ['assets/images/maskot-diterima.png', 'assets/images/maskot_diterima.png'],
];
const String _kFallbackMascot = 'assets/images/mascot_transaksi_kosong.webp';

Widget _mascotImage(List<String> paths, int cacheWidth, [int i = 0]) {
  final path = i < paths.length ? paths[i] : _kFallbackMascot;
  return Image.asset(
    path,
    fit: BoxFit.contain,
    cacheWidth: cacheWidth,
    gaplessPlayback: true,
    errorBuilder: (_, error, _) {
      debugPrint('Maskot gagal dimuat: $path ($error)');
      return i < paths.length
          ? _mascotImage(paths, cacheWidth, i + 1)
          : const SizedBox.shrink();
    },
  );
}
const List<String> kStageLabels = ['Sepakat', 'Berangkat', 'Sampai', 'Terjual'];

/// Posisi transaksi: tahap aktif (0-3, 4 = semua selesai) dan isian tiap tahap
/// (0, 0.5, atau 1).
class DealStage {
  const DealStage(this.current, this.fractions);

  final int current;
  final List<double> fractions;

  factory DealStage.of(MarketChat c) {
    final finished = c.status == MarketChatStatus.sold ||
        (c.status == MarketChatStatus.closed && c.soldAt != null);
    final int cur;
    switch (c.status) {
      case MarketChatStatus.negotiating:
      case MarketChatStatus.cancelled:
        cur = 0;
      case MarketChatStatus.agreed:
      case MarketChatStatus.onTheWay:
        cur = 1;
      case MarketChatStatus.arrived:
        cur = c.bothArrived ? 3 : 2;
      case MarketChatStatus.sold:
      case MarketChatStatus.closed:
        cur = finished ? 4 : 0;
    }
    double f(int stage, double own) => stage < cur ? 1 : (stage == cur ? own : 0);
    final fr = <double>[
      f(0, c.pendingOffer != null ? 0.5 : 0),
      f(1, (c.departed.length / 2).clamp(0, 1).toDouble()),
      f(2, (c.arrived.length / 2).clamp(0, 1).toDouble()),
      f(3, 0),
    ];
    return DealStage(cur, fr);
  }

  /// Sudah ada yang sepakat -> maskot ditampilkan di samping kartu produk.
  bool get showMascot => current > 0 || fractions[0] > 0;

  int get shown => current.clamp(0, 3);

  String? sub(int i) {
    if (i > 2) return null;
    final n = (fractions[i] * 2).round();
    return '$n/2';
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction);

  final double fraction;
  static const _blue = ChatColors.blue;
  static const _blueFill = Color(0xFFCFE0FF);
  static const _grayLine = Color(0xFFCBD2E0);
  static const _grayFill = Color(0xFFEEF1F6);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.5;
    final c = size.center(Offset.zero);
    final r = size.width / 2 - stroke / 2;
    final fill = Paint()..color = _grayFill.surfaceTone;
    final line = Paint()
      ..color = _grayLine.lineTone
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(c, r, fill);
    canvas.drawCircle(c, r, line);
    if (fraction <= 0) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * fraction, size.height));
    canvas.drawCircle(c, r, Paint()..color = _blueFill.surfaceTone);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = _blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingPainter old) => true; // warna ikut tema
}

const ColorFilter _gray = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 0.55, 0,
]);

/// Lingkaran tahap berisi maskot. 0 = abu-abu, 0.5 = setengah biru, 1 = biru.
class StageMascot extends StatelessWidget {
  const StageMascot({
    super.key,
    required this.stage,
    required this.fraction,
    this.size = 56,
    this.onTap,
  });

  final int stage;
  final double fraction;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cacheWidth =
        (size * MediaQuery.devicePixelRatioOf(context)).round();
    Widget img = _mascotImage(kStageMascots[stage], cacheWidth);
    if (fraction <= 0) img = ColorFiltered(colorFilter: _gray, child: img);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(fraction),
          child: Padding(padding: EdgeInsets.all(size * 0.09), child: img),
        ),
      ),
    );
  }
}

/// Kartu produk + progres. Dilipat = hanya produk dan status/maskot.
class DealHeader extends StatelessWidget {
  const DealHeader({
    super.key,
    required this.product,
    required this.chat,
    required this.expanded,
    required this.onToggle,
    required this.onProduct,
    required this.onStageTap,
    this.mascotKey,
  });

  /// Posisi maskot di header: tujuan animasi saat kartu aksi diperkecil.
  final Key? mascotKey;

  final Product? product;
  final MarketChat chat;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onProduct;

  /// Dipanggil dengan nomor tahap (0-3) yang diketuk.
  final ValueChanged<int> onStageTap;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final st = DealStage.of(chat);
    final cancelled = chat.status == MarketChatStatus.cancelled ||
        (chat.status == MarketChatStatus.closed && chat.soldAt == null);
    final showSteps = !cancelled;

    Widget trailing;
    if (st.showMascot && !cancelled) {
      trailing = KeyedSubtree(
        key: mascotKey,
        child: StageMascot(
          stage: st.shown,
          fraction: st.current > 3 ? 1 : st.fractions[st.shown],
          size: 70,
          onTap: () => onStageTap(st.shown),
        ),
      );
    } else {
      final tone = cancelled ? ChatTone.muted : ChatTone.warning;
      final colors = tone == ChatTone.warning
          ? (bg: ChatColors.amberBg, fg: const Color(0xFFC2570C))
          : toneColors(tone);
      trailing = ChatPill(
        label: marketStatusLabel(chat.status),
        background: colors.bg,
        foreground: colors.fg,
        fontSize: 12.5,
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: chatCardDecoration(radius: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: p == null ? null : onProduct,
                child: SizedBox(
                  width: 54,
                  height: 54,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ProductImage(productId: chat.productId, iconSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: p == null ? null : onProduct,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p?.title ?? 'Produk tidak tersedia',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: ChatColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p == null ? '-' : chatRp(p.price),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: ChatColors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              trailing,
              if (showSteps)
                IconButton(
                  onPressed: onToggle,
                  tooltip: expanded ? 'Tutup progres' : 'Lihat progres',
                  visualDensity: VisualDensity.compact,
                  icon: AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: ChatColors.ink,
                    ),
                  ),
                )
              else
                const SizedBox(width: 8),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: (expanded && showSteps)
                ? Padding(
                    padding: const EdgeInsets.only(top: 14, right: 8),
                    child: _Steps(stage: st, onTap: onStageTap),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.stage, required this.onTap});

  final DealStage stage;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return StageStepper(
      fractions: stage.fractions,
      onTap: onTap,
      label: (i) => Column(
        children: [
          Text(
            kStageLabels[i],
            style: TextStyle(
              fontSize: 12,
              fontWeight:
                  i == stage.shown ? FontWeight.w800 : FontWeight.w500,
              color: i <= stage.current && stage.fractions[i] > 0
                  ? ChatColors.ink
                  : ChatColors.hint,
            ),
          ),
          if (stage.sub(i) != null && i == stage.shown)
            Text(
              stage.sub(i)!,
              style: const TextStyle(fontSize: 11, color: ChatColors.muted),
            ),
        ],
      ),
    );
  }
}

/// Empat lingkaran maskot bergaris penghubung. Dipakai di chat market dan
/// halaman Transaksi; ukuran lingkaran mengikuti lebar kartu.
class StageStepper extends StatelessWidget {
  const StageStepper({
    super.key,
    required this.fractions,
    required this.label,
    this.onTap,
  });

  final List<double> fractions;
  final Widget Function(int index) label;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final col = box.maxWidth / 4;
        final size = (col - 6).clamp(44.0, 76.0).toDouble();
        return Column(
          children: [
            SizedBox(
              height: size,
              child: Stack(
                children: [
                  for (var i = 0; i < 3; i++)
                    Positioned(
                      left: col * i + (col + size) / 2,
                      width: (col - size).clamp(0.0, col).toDouble(),
                      top: size / 2 - 1.5,
                      height: 3,
                      child: ColoredBox(
                        color: fractions[i] >= 1
                            ? ChatColors.blue
                            : const Color(0xFFDDE2EE).lineTone,
                      ),
                    ),
                  Row(
                    children: [
                      for (var i = 0; i < 4; i++)
                        Expanded(
                          child: Center(
                            child: StageMascot(
                              stage: i,
                              fraction: fractions[i],
                              size: size,
                              onTap:
                                  onTap == null ? null : () => onTap!(i),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < 4; i++)
                  Expanded(child: Center(child: label(i))),
              ],
            ),
          ],
        );
      },
    );
  }
}
