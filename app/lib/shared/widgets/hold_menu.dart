import 'package:wts/core/theme/dark_palette.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../core/theme/home_ui.dart';

/// Posisi opsi. Opsi tidak pernah menutupi konten yang ditahan.
enum HoldPlacement {
  /// Di bawah, atau di atas bila ruang bawah kurang (bubble chat).
  vertical,

  /// Selalu di bawah; konten naik bila opsi terlalu panjang (komentar).
  below,

  /// Kanan/kiri bila muat, kalau tidak bawah/atas (card produk).
  side,

  /// Konten dibesarkan di tengah, opsi di bawahnya (gambar postingan).
  center,
}

class HoldAction<T> {
  const HoldAction(
    this.value,
    this.icon,
    this.label, {
    this.danger = false,
    this.enabled = true,
  });

  final T value;
  final IconData icon;
  final String label;
  final bool danger;
  final bool enabled;
}

/// Potret widget yang sedang ditahan, supaya aksi lama tidak perlu diubah.
class HoldSnapshot {
  const HoldSnapshot(this.rect, this.preview);

  final Rect rect;
  final Widget preview;

  static HoldSnapshot? _last;
  static DateTime? _at;

  /// [context] harus menunjuk ke sebuah [RepaintBoundary].
  static Future<HoldSnapshot?> of(BuildContext context) async {
    final box = context.findRenderObject();
    if (box is! RenderRepaintBoundary || !box.attached) return null;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    try {
      // toImage gagal bila widget belum selesai digambar ulang.
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted) return null;
      final image = await box.toImage(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
      return HoldSnapshot(rect, RawImage(image: image, fit: BoxFit.fill));
    } catch (_) {
      return null;
    }
  }

  static Future<void> mark(BuildContext context) async {
    _last = await of(context);
    _at = DateTime.now();
  }

  static HoldSnapshot? take() {
    final s = _last;
    final at = _at;
    _last = null;
    _at = null;
    if (at == null || DateTime.now().difference(at).inSeconds >= 2) return null;
    return s;
  }
}

/// Overlay blur + konten terangkat + kotak opsi Liquid Glass.
Future<T?> showHoldMenu<T>(
  BuildContext context, {
  required Rect target,
  required Widget preview,
  required List<HoldAction<T>> actions,
  HoldPlacement placement = HoldPlacement.vertical,
  double? aspect,
}) {
  HapticFeedback.vibrate();
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup menu',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: (_, _, _, child) => child,
    pageBuilder: (ctx, animation, _) {
      final mq = MediaQuery.of(ctx);
      final size = mq.size;
      final area = Rect.fromLTRB(
        12,
        mq.padding.top + 8,
        size.width - 12,
        size.height - math.max(mq.padding.bottom, mq.viewInsets.bottom) - 12,
      );
      const gap = 8.0;
      final center = placement == HoldPlacement.center;
      // Cukup lebar agar label tidak turun baris.
      final longest = actions.fold<int>(
        0,
        (m, a) => math.max(m, a.label.length),
      );
      final menuW = math.min(
        area.width,
        math.max(center ? 260.0 : 224.0, longest * 8.4 + 76),
      );
      // Semua opsi selalu terlihat; konten yang mengalah (dikecilkan).
      final menuH = math.min(actions.length * 45.0 + 12, area.height - 90);
      final maxH = area.height - menuH - gap;
      final alignRight = target.center.dx > size.width / 2;

      double clampY(double y, double h) =>
          math.max(area.top, math.min(y, area.bottom - h));
      double clampX(double x, double w) =>
          math.max(area.left, math.min(x, area.right - w));

      late Rect dest;
      late Offset menuAt;
      if (center) {
        final ratio = aspect ?? target.width / target.height;
        var w = area.width;
        var h = w / ratio;
        if (h > maxH) {
          h = maxH;
          w = h * ratio;
        }
        final top = area.top + (area.height - h - gap - menuH) / 2;
        dest = Rect.fromLTWH((size.width - w) / 2, top, w, h);
        menuAt = Offset((size.width - menuW) / 2, dest.bottom + gap);
      } else {
        final scale = math.min(1.0, maxH / target.height);
        final w = target.width * scale;
        final h = target.height * scale;
        final x = clampX(alignRight ? target.right - w : target.left, w);
        final fitsRight = area.right - target.right >= menuW + gap;
        final fitsLeft = target.left - area.left >= menuW + gap;

        if (placement == HoldPlacement.side &&
            target.height <= area.height &&
            (fitsRight || fitsLeft)) {
          dest = Rect.fromLTWH(
            target.left,
            clampY(target.top, target.height),
            target.width,
            target.height,
          );
          menuAt = Offset(
            fitsRight ? dest.right + gap : dest.left - gap - menuW,
            clampY(dest.top, menuH),
          );
        } else {
          final y = clampY(target.top, h);
          final below = y + h + gap + menuH <= area.bottom;
          final above = y - gap - menuH >= area.top;
          final useAbove = !below && above && placement != HoldPlacement.below;
          final top = below || useAbove
              ? y
              : math.max(area.top, area.bottom - menuH - gap - h);
          dest = Rect.fromLTWH(x, top, w, h);
          menuAt = Offset(
            clampX(alignRight ? dest.right - menuW : dest.left, menuW),
            useAbove ? dest.top - gap - menuH : dest.bottom + gap,
          );
        }
      }

      final card = HomeMenuCard(
        children: [
          for (var i = 0; i < actions.length; i++)
            HomeMenuItem(
              icon: actions[i].icon,
              label: actions[i].label,
              color: actions[i].danger ? HomeColors.danger : HomeColors.blue.textTone,
              labelColor: actions[i].danger ? HomeColors.danger.textTone : Colors.black.textTone,
              enabled: actions[i].enabled,
              divider: i < actions.length - 1,
              onTap: () => Navigator.of(ctx).pop(actions[i].value),
            ),
        ],
      );
      final content = IgnorePointer(
        child: Material(
          type: MaterialType.transparency,
          child: center
              ? preview
              : FittedBox(
                  fit: BoxFit.fill,
                  child: SizedBox.fromSize(size: target.size, child: preview),
                ),
        ),
      );

      return AnimatedBuilder(
        animation: animation,
        builder: (_, _) {
          final t = Curves.easeOutCubic.transform(animation.value);
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(ctx).pop(),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: .32 * t),
                    ),
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: Rect.lerp(target, dest, t)!,
                child: content,
              ),
              Positioned(
                left: menuAt.dx,
                top: menuAt.dy,
                width: menuW,
                height: menuH,
                child: Opacity(
                  opacity: animation.value,
                  child: Transform.scale(
                    scale: .95 + .05 * t,
                    alignment: Alignment.topCenter,
                    // Hanya mengecil di layar sangat pendek, tidak scroll.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topCenter,
                      child: SizedBox(width: menuW, child: card),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}
