import 'package:flutter/material.dart';
import 'package:wts/core/theme/dark_filter.dart';

/// Logo WTS resmi. Logo mark untuk header Home dan Market selalu memakai
/// aset yang sama pada mode terang maupun gelap.
class WtsLogo extends StatelessWidget {
  const WtsLogo({super.key, this.width, this.height, this.mark = false});

  final double? width;
  final double? height;
  final bool mark;

  static const String markAsset = 'assets/images/logo_mark.webp';
  static const String lightAsset = 'assets/images/logo_wts_light.webp';
  static const String darkAsset = 'assets/images/logo_wts_dark.webp';

  // Invers presisi dari matriks kDarkFilter. Dipakai khusus logo mark agar
  // warna asli logo di header Home dan Market tidak berubah saat dark mode.
  static const ColorFilter _logoUndarkenFilter = ColorFilter.matrix(
    <double>[
      0.6260263, -1.60769925, -0.17593209, 0, 283.38171479,
      -0.46463744, -0.48349204, -0.17587027, 0, 275.15513814,
      -0.46466829, -1.60777048, 1.04538221, 0, 251.42344609,
      0, 0, 0, 1, 0,
    ],
  );

  @override
  Widget build(BuildContext context) {
    final dark = DarkModeScope.of(context);
    final asset = mark ? markAsset : (dark ? darkAsset : lightAsset);
    final image = Image.asset(
      asset,
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'WTS',
      errorBuilder: (_, _, _) => Icon(
        Icons.shopping_bag_rounded,
        size: width ?? height ?? 40,
        color: const Color(0xFF2563EB),
      ),
    );

    // Gunakan pembalik filter yang presisi untuk logo kecil di Home/Market.
    if (mark && dark) {
      return ColorFiltered(
        colorFilter: _logoUndarkenFilter,
        child: image,
      );
    }

    // Logo lengkap tetap mengikuti aset terang/gelap yang sudah ada.
    return Undarken(child: image);
  }

  static Future<void> warmUp() async {}
}
