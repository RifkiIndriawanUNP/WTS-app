/// Kartu produk + progres transaksi yang menempel di atas chat market.
library;

import 'package:flutter/material.dart';
import 'package:wts/features/chat/domain/chat_models.dart';
import 'package:wts/features/chat/domain/market_chat.dart';
import 'package:wts/features/chat/presentation/chat_ui.dart';
import 'package:wts/features/chat/presentation/market_chat_widgets.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/shared/widgets/product_image.dart';

/// Nama berkas maskot (taruh di assets/images/).
const List<String> kStageMascots = [
  'assets/images/maskot_sepakat.png',
  'assets/images/maskot-berangkat.png',
  'assets/images/maskot-sampai.png',
  'assets/images/maskot-diterima.png',
];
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
    final fill = Paint()..color = _grayFill;
    final line = Paint()
      ..color = _grayLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(c, r, fill);
    canvas.drawCircle(c, r, line);
    if (fraction <= 0) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * fraction, size.height));
    canvas.drawCircle(c, r, Paint()..color = _blueFill);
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
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction;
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
    Widget img = Image.asset(
      kStageMascots[stage],
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) =>
          const Icon(Icons.local_shipping_outlined, color: ChatColors.hint),
    );
    if (fraction <= 0) img = ColorFiltered(colorFilter: _gray, child: img);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(fraction),
          child: Padding(padding: EdgeInsets.all(size * 0.16), child: img),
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
  });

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
      trailing = StageMascot(
        stage: st.shown,
        fraction: st.current > 3 ? 1 : st.fractions[st.shown],
        size: 58,
        onTap: () => onStageTap(st.shown),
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
    const size = 46.0;
    return Column(
      children: [
        Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: size / 2 - 1,
              child: LayoutBuilder(
                builder: (_, box) => Padding(
                  padding: EdgeInsets.symmetric(horizontal: box.maxWidth / 8),
                  child: Container(height: 2, color: const Color(0xFFDDE2EE)),
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < 4; i++)
                  Expanded(
                    child: Center(
                      child: StageMascot(
                        stage: i,
                        fraction: stage.fractions[i],
                        size: size,
                        onTap: () => onTap(i),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Column(
                  children: [
                    Text(
                      kStageLabels[i],
                      style: TextStyle(
                        fontSize: 11.5,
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
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: ChatColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Kartu aksi yang bisa diperkecil; animasinya mengecil ke kanan atas, ke arah
/// maskot tahap aktif.
class MinimizableCard extends StatelessWidget {
  const MinimizableCard({
    super.key,
    required this.open,
    required this.onMinimize,
    required this.child,
  });

  final bool open;
  final VoidCallback onMinimize;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const d = Duration(milliseconds: 280);
    final maxH = MediaQuery.sizeOf(context).height * 0.42;
    return IgnorePointer(
      ignoring: !open,
      child: ClipRect(
        child: AnimatedAlign(
          duration: d,
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topRight,
          heightFactor: open ? 1 : 0,
          child: AnimatedScale(
            duration: d,
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topRight,
            scale: open ? 1 : 0.15,
            child: AnimatedOpacity(
              duration: d,
              opacity: open ? 1 : 0,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxH),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap: onMinimize,
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(
                          padding: EdgeInsets.fromLTRB(12, 6, 4, 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Perkecil',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: ChatColors.muted,
                                ),
                              ),
                              Icon(
                                Icons.keyboard_arrow_up_rounded,
                                size: 18,
                                color: ChatColors.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      child,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
