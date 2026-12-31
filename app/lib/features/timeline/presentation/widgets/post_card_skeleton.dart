import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/home_ui.dart';

/// Kerangka kartu saat linimasa pertama kali dimuat (diselaraskan dengan
/// header avatar + tag di kanan, judul, galeri membulat, dan baris aksi).
class PostCardSkeleton extends StatelessWidget {
  const PostCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bar(double? width, double height, {double radius = 8}) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: HomeColors.chipBg.surfaceTone,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    return Container(
      color: Colors.white.surfaceTone,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: HomeColors.chipBg.surfaceTone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(190, 14),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        bar(74, 20, radius: 100),
                        const SizedBox(width: 6),
                        bar(64, 20, radius: 100),
                      ],
                    ),
                  ],
                ),
              ),
              bar(26, 12, radius: 6),
            ],
          ),
          const SizedBox(height: 12),
          bar(double.infinity, 18),
          const SizedBox(height: 6),
          bar(220, 18),
          const SizedBox(height: 12),
          bar(double.infinity, 220, radius: 18),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  bar(78, 22),
                  const SizedBox(width: 16),
                  bar(54, 22),
                ],
              ),
              bar(24, 24, radius: 6),
            ],
          ),
        ],
      ),
    );
  }
}
