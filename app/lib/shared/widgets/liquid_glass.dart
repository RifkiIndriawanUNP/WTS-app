import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'rubber_band.dart';

/// Satu-satunya sumber tampilan Liquid Glass di aplikasi.
/// Ubah angka di sini untuk mengubah semua kapsul, tombol, menu, sheet,
/// dan dialog sekaligus.
abstract final class LiquidGlassStyle {
  /// Warna dasar kaca mode terang dan mode gelap.
  static const Color tintColor = Colors.white;
  static const Color darkTintColor = Color(0xFF151E31); // = AppDark.card

  /// Blur Gaussian murni (ringan, halus, tanpa artefak pixelated).
  static const double blurSigma = 4.0;

  /// Opasitas kapsul, chip, dan tombol (tidak terlalu bening).
  static const double tintOpacity = 0.54;
  static const double darkTintOpacity = 0.55;

  /// Opasitas menu, sheet, dan dialog agar teks tetap jelas dibaca.
  static const double panelTintOpacity = 0.75;
  static const double darkPanelTintOpacity = 0.78;

  /// Ketebalan rim cahaya luar tajam di bahu lengkung.
  static const double rimThickness = 1.2;
  static const double coloredRimThickness = 0.9;
  static const double darkRimThickness = 0.6;

  /// Pengali kilap: tegas di kaca putih mode terang, sedang di kaca berwarna
  /// (mode terang) dan tipis di mode gelap.
  static const double lightBoost = 2.0;
  static const double coloredLightBoost = 0.95;
  static const double darkBoost = 0.4;

  /// Kadar kilap rim cahaya (0 = tanpa cahaya sudut, 1 = paling tegas).
  static const double controlHighlight = 0.5;

  /// Intensitas efek cahaya putih statis yang meresap ke dalam sudut kiri atas
  /// (dan pantulan lembut kanan bawah).
  static const double innerGlowIntensity = 1.0;
}

/// Menghitung titik puncak lengkung sudut kiri-atas (~10:30) dan kanan-bawah
/// (~4:30) beserta radius sorotan agar berhenti bersih sebelum sudut lawan.
(Offset tlAnchor, Offset brAnchor, double rTL, double rBR)
_cornerLightGeometry(Size size, RRect outer) {
  // 1 - cos(45°) ≈ 0.2929 -> titik tengah lengkung sudut.
  const k = 0.2929;
  final tlAnchor = Offset(outer.tlRadiusX * k, outer.tlRadiusY * k);
  final brAnchor = Offset(
    size.width - outer.brRadiusX * k,
    size.height - outer.brRadiusY * k,
  );
  final tlCorner = math.max(outer.tlRadiusX, outer.tlRadiusY);
  final brCorner = math.max(outer.brRadiusX, outer.brRadiusY);
  final rTL = math.min(
    size.shortestSide * 0.70,
    math.max(tlCorner * 2.15, 28.0),
  );
  final rBR = math.min(
    size.shortestSide * 0.62,
    math.max(brCorner * 1.85, 24.0),
  );
  return (tlAnchor, brAnchor, rTL, rBR);
}

Shader _cornerArc(
  Offset center,
  double radius,
  double peak, {
  bool sharp = false,
}) {
  final p = peak.clamp(0.0, 1.0);
  return RadialGradient(
    colors: [
      Colors.white.withValues(alpha: p),
      Colors.white.withValues(alpha: p * (sharp ? 0.88 : 0.76)),
      Colors.white.withValues(alpha: p * (sharp ? 0.34 : 0.26)),
      Colors.white.withValues(alpha: 0.0),
    ],
    stops: sharp
        ? const [0.0, 0.38, 0.66, 1.0]
        : const [0.0, 0.32, 0.62, 1.0],
  ).createShader(Rect.fromCircle(center: center, radius: radius));
}

/// Permukaan kaca frosted ringan (murni BackdropFilter Gaussian blur + highlight
/// sudut statis yang tegas dan meresap rapi ke dalam tepi lengkung).
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.padding = EdgeInsets.zero,
    this.tintOpacity,
    this.tintColor,
    this.brightness,
    this.shadow = true,
    this.visible = true,
    this.clipContent = true,
    this.highlight = LiquidGlassStyle.controlHighlight,
    this.elastic = true,
  });

  /// Efek karet saat disentuh, lihat [RubberBand].
  final bool elastic;

  /// No-op agar pemanggil `await LiquidGlass.preload();` di `main()` tetap aman.
  static Future<void> preload() async {}

  final Widget child;

  /// Bawaan 999 = lingkaran / kapsul.
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  /// Null = otomatis mengikuti light/dark mode dan menyesuaikan ukuran
  /// (kapsul/tombol lebih ringan, menu/sheet otomatis lebih pekat).
  final double? tintOpacity;

  /// Opsional: paksa warna tint tertentu (mis. kapsul gelap di layar terang).
  final Color? tintColor;

  /// Opsional: paksa gaya kaca terang/gelap tanpa mengikuti tema global.
  final Brightness? brightness;

  final bool shadow;

  /// false = hanya isi, tanpa lapisan kaca. Struktur widget tetap sama,
  /// jadi state dan posisi isi tidak ter-reset.
  final bool visible;

  /// false bila isi boleh keluar dari bentuk kaca (mis. badge angka).
  final bool clipContent;

  /// Kadar kilap cahaya sudut, lihat [LiquidGlassStyle.controlHighlight].
  final double highlight;

  double _resolveTintOpacity(bool isDark) {
    final explicit = tintOpacity;
    if (explicit == null) {
      return isDark
          ? LiquidGlassStyle.darkTintOpacity
          : LiquidGlassStyle.tintOpacity;
    }
    if (isDark && explicit == LiquidGlassStyle.tintOpacity) {
      return LiquidGlassStyle.darkTintOpacity;
    }
    if (isDark && explicit == LiquidGlassStyle.panelTintOpacity) {
      return LiquidGlassStyle.darkPanelTintOpacity;
    }
    return explicit;
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        (brightness ?? Theme.of(context).brightness) == Brightness.dark;
    final effectiveTint = _resolveTintOpacity(isDark);
    final panelTint = isDark
        ? LiquidGlassStyle.darkPanelTintOpacity
        : LiquidGlassStyle.panelTintOpacity;
    final baseTint =
        tintColor ??
        (isDark ? LiquidGlassStyle.darkTintColor : LiquidGlassStyle.tintColor);

    final explicitTint = tintColor;
    final isColored =
        explicitTint != null &&
        !isWhiteFill(explicitTint) &&
        HSLColor.fromColor(explicitTint).saturation > 0.15;

    const blur = LiquidGlassStyle.blurSigma;
    final boost = isDark
        ? LiquidGlassStyle.darkBoost
        : (isColored
              ? LiquidGlassStyle.coloredLightBoost
              : LiquidGlassStyle.lightBoost);
    final glow = (highlight * boost).clamp(0.0, 1.0);

    return RubberBand(
      enabled: elastic && visible,
      child: CustomPaint(
      painter: visible && shadow
          ? _LiquidShadowPainter(borderRadius, isDark)
          : null,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (visible)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: borderRadius,
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: CustomPaint(
                    painter: _GlassFillPainter(
                      borderRadius: borderRadius,
                      tintColor: baseTint,
                      tintOpacity: effectiveTint,
                      panelTintOpacity: panelTint,
                      autoPanel: tintOpacity == null,
                      highlight: glow,
                      isDark: isDark,
                      isColored: isColored,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ClipRRect(
            key: const ValueKey('liquid_glass_content'),
            borderRadius: borderRadius,
            clipBehavior: visible && clipContent ? Clip.antiAlias : Clip.none,
            child: Padding(padding: padding, child: child),
          ),
          // Efek cahaya masuk & rim tegas di sudut kiri atas (dan pantulan kanan bawah)
          // di atas isi agar tidak tertutup latar child.
          if (visible)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _DirectionalRimPainter(
                    borderRadius,
                    glow,
                    isDark,
                    isColored: isColored,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
    );
  }
}

/// Indikator titik halaman di dalam kapsul kaca.
class LiquidGlassDots extends StatelessWidget {
  const LiquidGlassDots({
    super.key,
    required this.count,
    required this.currentIndex,
    this.dotSize = 6.0,
    this.activeWidth = 20.0,
    this.gap = 6.0,
  });

  final int count;
  final int currentIndex;
  final double dotSize;
  final double activeWidth;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      tintOpacity: 0.1,
      highlight: 0.1,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) SizedBox(width: gap),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: i == currentIndex ? activeWidth : dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                color: _white(i == currentIndex ? 1 : 0.68),
                borderRadius: BorderRadius.circular(999),
                boxShadow: i == currentIndex
                    ? const [
                        BoxShadow(
                          color: Color(0x29000000),
                          blurRadius: 3,
                          offset: Offset(0, 1),
                        ),
                      ]
                    : const [],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// true bila latar lama berupa putih (atau kosong), sehingga diganti kaca.
bool isWhiteFill(Color? color) =>
    color == null || (color.r == 1 && color.g == 1 && color.b == 1);

Color _white(double alpha) =>
    Colors.white.withValues(alpha: alpha.clamp(0.0, 1.0));

/// Mengisi warna frosted merata (otomatis lebih pekat pada menu/panel besar)
/// serta sheen cahaya statis yang lebih kontras dari sudut kiri atas.
class _GlassFillPainter extends CustomPainter {
  const _GlassFillPainter({
    required this.borderRadius,
    required this.tintColor,
    required this.tintOpacity,
    required this.panelTintOpacity,
    required this.autoPanel,
    required this.highlight,
    required this.isDark,
    this.isColored = false,
  });

  final BorderRadius borderRadius;
  final Color tintColor;
  final double tintOpacity;
  final double panelTintOpacity;
  final bool autoPanel;
  final double highlight;
  final bool isDark;
  final bool isColored;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final panelFactor = autoPanel
        ? ((size.shortestSide - 64.0) / 56.0).clamp(0.0, 1.0)
        : 0.0;
    final rawOpacity =
        ui.lerpDouble(tintOpacity, panelTintOpacity, panelFactor) ??
        tintOpacity;
    // Di light mode, kaca berwarna sedikit lebih pekat agar tidak tampak pucat.
    final opacity = (isColored && !isDark)
        ? (rawOpacity + 0.06).clamp(0.0, 0.90)
        : rawOpacity;

    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tintColor.withValues(
              alpha: (opacity + (isDark ? -0.02 : (isColored ? 0.03 : 0.05)))
                  .clamp(0.0, 1.0),
            ),
            tintColor.withValues(
              alpha: (opacity + (isDark ? 0.02 : (isColored ? -0.03 : -0.05)))
                  .clamp(0.0, 1.0),
            ),
            tintColor.withValues(
              alpha: (opacity + (isDark ? 0.00 : 0.01)).clamp(0.0, 1.0),
            ),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(rect),
    );

    // Sheen "cahaya masuk" di belakang isi agar sudut kiri atas terasa lebih hidup.
    // Dilewati pada kaca berwarna agar warna utama (biru/oranye) tidak tertutup
    // kabut putih; highlight sudutnya tetap digambar tajam di tepi rim.
    final h = highlight.clamp(0.0, 1.0);
    final glow = LiquidGlassStyle.innerGlowIntensity.clamp(0.0, 1.5);
    if (!isColored && h > 0.0 && glow > 0.0 && size.shortestSide >= 4) {
      final outer = borderRadius.toRRect(rect).scaleRadii();
      final (tlAnchor, brAnchor, rTL, rBR) = _cornerLightGeometry(size, outer);

      canvas.drawRect(
        rect,
        Paint()
          ..shader = _cornerArc(
            tlAnchor,
            rTL * 1.15,
            (isDark ? 0.26 : 0.34) * h * glow,
          ),
      );
      canvas.drawRect(
        rect,
        Paint()
          ..shader = _cornerArc(
            brAnchor,
            rBR * 1.05,
            (isDark ? 0.13 : 0.18) * h * glow,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GlassFillPainter old) =>
      old.borderRadius != borderRadius ||
      old.tintColor != tintColor ||
      old.tintOpacity != tintOpacity ||
      old.panelTintOpacity != panelTintOpacity ||
      old.autoPanel != autoPanel ||
      old.highlight != highlight ||
      old.isDark != isDark ||
      old.isColored != isColored;
}

/// Satu bayangan jatuh lembut di luar bentuk (agar kaca tidak menggelap di dalam).
class _LiquidShadowPainter extends CustomPainter {
  const _LiquidShadowPainter(this.borderRadius, this.isDark);

  final BorderRadius borderRadius;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).scaleRadii();
    final small = size.shortestSide <= 64;
    final offset = Offset(0, small ? 2.5 : 8.0);
    final sigma = small ? 6.5 : 16.0;

    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(rect.inflate(sigma * 3 + offset.dy + 4))
        ..addRRect(rrect),
    );
    canvas.drawRRect(
      rrect.shift(offset),
      Paint()
        ..color = Color(
          small
              ? (isDark ? 0x38000000 : 0x14000000)
              : (isDark ? 0x45000000 : 0x1A000000),
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidShadowPainter old) =>
      old.borderRadius != borderRadius || old.isDark != isDark;
}

/// Rim & kilau sudut khas [LiquidGlass] yang bisa dipasang di atas permukaan
/// kaca kustom (mis. navbar bawah) agar bentuk highlight-nya sama dengan tombol.
class LiquidGlassRim extends StatelessWidget {
  const LiquidGlassRim({
    super.key,
    required this.borderRadius,
    this.isDark = true,
    this.highlight = LiquidGlassStyle.controlHighlight,
  });

  final BorderRadius borderRadius;
  final bool isDark;
  final double highlight;

  @override
  Widget build(BuildContext context) {
    final glow =
        (highlight *
                (isDark
                    ? LiquidGlassStyle.darkBoost
                    : LiquidGlassStyle.lightBoost))
            .clamp(0.0, 1.0);
    return IgnorePointer(
      child: CustomPaint(
        painter: _DirectionalRimPainter(borderRadius, glow, isDark),
      ),
    );
  }
}

/// Menggambar pendar cahaya masuk statis di tepi dalam lengkung kiri atas
/// (utama) dan kanan bawah (pantulan lebih lembut), ditambah rim luar dua lapis
/// agar kilau tampak tegas tanpa membentuk border penuh 360°.
class _DirectionalRimPainter extends CustomPainter {
  const _DirectionalRimPainter(
    this.borderRadius,
    this.highlight,
    this.isDark, {
    this.isColored = false,
  });

  final BorderRadius borderRadius;
  final double highlight;
  final bool isDark;
  final bool isColored;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 4) return;
    final h = highlight.clamp(0.0, 1.0);
    final glow = LiquidGlassStyle.innerGlowIntensity.clamp(0.0, 1.5);
    final rect = Offset.zero & size;
    final outer = borderRadius.toRRect(rect).scaleRadii();
    final rimWidth = isDark
        ? LiquidGlassStyle.darkRimThickness
        : (isColored
              ? LiquidGlassStyle.coloredRimThickness
              : LiquidGlassStyle.rimThickness);
    final strokeRect = outer.deflate(rimWidth * 0.5);

    canvas.save();
    canvas.clipRRect(outer);

    // 1. Hairline pemisah tipis (sisi bawah saja di light mode, samar merata di dark mode).
    if (isDark) {
      canvas.drawRRect(
        outer.deflate(0.35),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.55
          ..color = Colors.white.withValues(alpha: 0.08),
      );
    } else {
      canvas.drawRRect(
        outer.deflate(0.3),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.55
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.transparent,
              const Color(0xFF0F172A).withValues(alpha: 0.06),
            ],
            stops: const [0.0, 0.50, 1.0],
          ).createShader(rect),
      );
    }

    if (h <= 0.0) {
      canvas.restore();
      return;
    }

    final (tlAnchor, brAnchor, rTL, rBR) = _cornerLightGeometry(size, outer);

    // 2. Cahaya masuk statis (setengah stroke terpotong clipRRect).
    // Pada kaca berwarna, dibuat jauh lebih rapat dan tipis agar tetap menempel
    // di pinggiran tanpa menyelimuti warna biru/oranye di bagian dalam.
    if (glow > 0.0 && !isDark) {
      final glowStroke = isColored
          ? (size.shortestSide * 0.065).clamp(1.6, 2.4)
          : (size.shortestSide * 0.14).clamp(3.6, 5.8);
      final glowSigma = isColored
          ? 0.7
          : (size.shortestSide * 0.05).clamp(1.2, 2.0);
      final blurFilter = MaskFilter.blur(BlurStyle.normal, glowSigma);
      final tlPeak = (isColored ? 0.50 : 1.0) * h * glow;
      final brPeak = (isColored ? 0.34 : 0.76) * h * glow;

      canvas.drawRRect(
        outer,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = glowStroke
          ..maskFilter = blurFilter
          ..shader = _cornerArc(tlAnchor, rTL, tlPeak, sharp: true),
      );
      canvas.drawRRect(
        outer,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = glowStroke * 0.88
          ..maskFilter = blurFilter
          ..shader = _cornerArc(brAnchor, rBR, brPeak, sharp: true),
      );
    }

    // 3. Rim spekular luar utama.
    canvas.drawRRect(
      strokeRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rimWidth
        ..shader = _cornerArc(
          tlAnchor,
          rTL,
          (isDark ? 0.94 : 1.0) * h,
          sharp: true,
        ),
    );
    canvas.drawRRect(
      strokeRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rimWidth
        ..shader = _cornerArc(
          brAnchor,
          rBR,
          (isDark ? 0.74 : 0.86) * h,
          sharp: true,
        ),
    );

    // 4. Inti kilau super tajam di tepi terluar puncak lengkung.
    final coreWidth = rimWidth * 0.55;
    final coreRect = outer.deflate(coreWidth * 0.5);
    canvas.drawRRect(
      coreRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = coreWidth
        ..shader = _cornerArc(tlAnchor, rTL * 0.82, 1.0 * h, sharp: true),
    );
    canvas.drawRRect(
      coreRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = coreWidth
        ..shader = _cornerArc(
          brAnchor,
          rBR * 0.80,
          (isDark ? 0.82 : 0.94) * h,
          sharp: true,
        ),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DirectionalRimPainter old) =>
      old.borderRadius != borderRadius ||
      old.highlight != highlight ||
      old.isDark != isDark ||
      old.isColored != isColored;
}
