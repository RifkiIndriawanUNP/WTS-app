import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart';
import 'package:wts/core/theme/dark_filter.dart';

/// Logo WTS resmi. Logo lengkap maupun logo mark punya aset tersendiri untuk
/// mode terang dan mode gelap.
class WtsLogo extends StatelessWidget {
  const WtsLogo({super.key, this.width, this.height, this.mark = false});

  final double? width;
  final double? height;
  final bool mark;

  static const String markAsset = 'assets/images/logo_mark.webp';
  static const String markDarkAsset = 'assets/images/logo_mark_dark.webp';
  static const String lightAsset = 'assets/images/logo_wts_light.webp';
  static const String darkAsset = 'assets/images/logo_wts_dark.webp';

  @override
  Widget build(BuildContext context) {
    final dark = DarkModeScope.of(context);
    final asset = mark
        ? (dark ? markDarkAsset : markAsset)
        : (dark ? darkAsset : lightAsset);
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
        color: Color(0xFF2563EB).textTone,
      ),
    );

    return image;
  }

  static Future<void> warmUp() async {}
}