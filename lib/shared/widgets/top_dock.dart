import 'package:flutter/material.dart' hide Text;
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// DOCK TOMBOL TOP BAR (gaya menu Market).
///
/// Tombol di header (cari, filter, favorit, ...) ikut ter-scroll. Begitu
/// header tergulir keluar, tombol itu "terbang" ke kapsul vertikal di tepi
/// kanan layar dan menempel di sana; saat scroll kembali ke atas ia terbang
/// pulang. Cara pakai (lihat Market dan Home):
///  1. buat satu [DockAnchor] per tombol dan bungkus tombol header dengan
///     [DockAnchorBox];
///  2. di layar yang sama, tumpuk di atas daftar: satu [DockCapsule] di
///     `Positioned(right: kDockRight, top: dockTop)` dan satu [DockButton]
///     per tombol (mask bit menentukan siapa yang `docked`);
///  3. ukur posisi anchor setelah layout (`anchor.rect`, koordinat konten)
///     dan hitung mask dari offset scroll.

class DockAnchor {
  DockAnchor(this.index);

  /// Urutan tombol (0..n-1); menentukan bit pada mask dock.
  final int index;
  final GlobalKey key = GlobalKey();

  /// true selama tombol melayang (tombol asli di header disembunyikan).
  final ValueNotifier<bool> active = ValueNotifier(false);

  /// Posisi & ukuran di koordinat konten scroll (diukur setelah layout).
  Rect? rect;

  int get bit => 1 << index;
}

int dockPopcount(int v) {
  var n = 0;
  while (v != 0) {
    n += v & 1;
    v >>= 1;
  }
  return n;
}

/// Pembungkus tombol header: disembunyikan saat versi melayangnya aktif.
class DockAnchorBox extends StatelessWidget {
  const DockAnchorBox({super.key, required this.anchor, required this.child});

  final DockAnchor anchor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: anchor.active,
      builder: (context, on, child) => IgnorePointer(
        ignoring: on,
        child: Opacity(opacity: on ? 0 : 1, child: child),
      ),
      child: KeyedSubtree(key: anchor.key, child: child),
    );
  }
}

const double kDockBtn = 46;
const double kDockPadV = 4;
const double kDockWidth = 50;
const double kDockRight = 14;

/// Latar kapsul dock: tingginya mengikuti jumlah tombol yang menempel.
class DockCapsule extends StatelessWidget {
  const DockCapsule({super.key, required this.count, this.slots = 4});

  final int count;

  /// Jumlah tombol maksimum (menentukan garis pemisah).
  final int slots;

  @override
  Widget build(BuildContext context) {
    const ms = Duration(milliseconds: 360);
    return IgnorePointer(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: count > 0 ? 1 : 0,
        child: AnimatedContainer(
          duration: ms,
          curve: Curves.easeInOutCubic,
          width: kDockWidth,
          height: count == 0 ? 0 : count * kDockBtn + kDockPadV * 2,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: MC.peachButton.withValues(alpha: .97),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white),
            boxShadow: softShadow(.14, 18),
          ),
          child: Stack(
            children: [
              for (var i = 1; i < slots; i++)
                Positioned(
                  left: 14,
                  right: 14,
                  top: kDockPadV + i * kDockBtn - .5,
                  child: AnimatedOpacity(
                    duration: ms,
                    opacity: i < count ? 1 : 0,
                    child: Container(
                      height: 1,
                      color: MC.orange.withValues(alpha: .18),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu tombol dock. Saat [docked] false ia mengikuti posisi aslinya di header
/// (ikut ter-scroll); saat true ia terbang ke slot di tepi kanan, mengecil
/// dari bentuk aslinya (kotak pencarian -> lingkaran) menjadi ikon polos.
class DockButton extends StatefulWidget {
  const DockButton({
    super.key,
    required this.anchor,
    required this.scroll,
    required this.docked,
    required this.slot,
    required this.dockLeft,
    required this.dockTop,
    required this.topInset,
    required this.icon,
    required this.onTap,
    this.hint,
    this.showDot = false,
  });

  final DockAnchor anchor;
  final ScrollController scroll;
  final bool docked;

  /// Urutan slot di antara tombol yang menempel (0 = paling atas).
  final int slot;
  final double dockLeft;
  final double dockTop;
  final double topInset;
  final WtsIcon icon;
  final VoidCallback onTap;
  final String? hint;
  final bool showDot;

  @override
  State<DockButton> createState() => DockButtonState();
}

class DockButtonState extends State<DockButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  )..addListener(_sync);

  void _sync() {
    final on = _c.value > 0 || widget.docked;
    if (widget.anchor.active.value != on) widget.anchor.active.value = on;
  }

  /// Slot terakhir saat masih menempel: tombol yang collapse memudar di sini
  /// (tidak bergerak keluar kolom dock).
  int _lastSlot = 0;

  @override
  void didUpdateWidget(covariant DockButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.docked != oldWidget.docked) {
      widget.docked ? _c.forward() : _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.docked) _lastSlot = widget.slot;
    final slotY = widget.dockTop + kDockPadV + _lastSlot * kDockBtn;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: slotY),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeInOutCubic,
      builder: (context, y, _) {
        return AnimatedBuilder(
          animation: Listenable.merge([_c, widget.scroll]),
          builder: (context, _) => _frame(y),
        );
      },
    );
  }

  Widget _frame(double slotY) {
    final r = widget.anchor.rect;
    if (r == null || _c.value == 0) return const SizedBox.shrink();
    final raw = Curves.easeInOutCubic.transform(_c.value);
    final offset = widget.scroll.hasClients ? widget.scroll.offset : 0.0;
    final originY = r.top - offset;
    final originTop = originY < widget.topInset ? widget.topInset : originY;
    // Asal masih terlihat di layar -> terbang antara header <-> dock.
    // Asal sudah di luar layar (mis. favorit/filter saat dock jadi 2 tombol)
    // -> tidak terbang: diam di slotnya, hanya memudar masuk/keluar.
    final originVisible = originY + r.height * .5 > widget.topInset;
    final t = originVisible ? raw : 1.0;
    final opacity = originVisible ? 1.0 : Curves.easeIn.transform(_c.value);

    final w = r.width + (kDockBtn - r.width) * t;
    final h = r.height + (kDockBtn - r.height) * t;
    final left = r.left + (widget.dockLeft - r.left) * t;
    final top = originTop + (slotY - originTop) * t;
    final isBox = widget.hint != null;

    return Positioned(
      left: left,
      top: top,
      width: w,
      height: h,
      child: Opacity(
        opacity: opacity,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Color.lerp(
              Colors.white.withValues(alpha: .92),
              Colors.white.withValues(alpha: 0),
              t,
            ),
            borderRadius: BorderRadius.circular(h / 2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: .10 * (1 - t)),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onTap,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (isBox)
                    // Lebar isi dikunci ke lebar asli kotak lalu dipotong,
                    // supaya Row tidak overflow saat kotak mengecil.
                    ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.centerLeft,
                        minWidth: 0,
                        maxWidth: r.width,
                        child: SizedBox(
                          width: r.width,
                          height: h,
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: 18 + (12 - 18) * t,
                              right: 8,
                            ),
                            child: Row(
                              children: [
                                AppIcon(
                                  widget.icon,
                                  size: 22,
                                  color: Color.lerp(MC.slate, MC.ink, t),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Opacity(
                                    opacity: (1 - t * 2).clamp(0.0, 1.0),
                                    child: Text(
                                      widget.hint!,
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.clip,
                                      style: mt(
                                        size: 14,
                                        weight: FontWeight.w500,
                                        color: MC.slateLight,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    AppIcon(widget.icon, size: 22, color: MC.ink),
                  if (widget.showDot)
                    Positioned(
                      right: 9,
                      top: 8,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: MC.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
