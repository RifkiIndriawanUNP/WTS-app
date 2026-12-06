import 'package:flutter/material.dart';

import '../../../../core/theme/home_ui.dart';

/// Kerangka kartu saat linimasa pertama kali dimuat (datar, ringan).
class PostCardSkeleton extends StatelessWidget {
  const PostCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bar(double? width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: HomeColors.chipBg,
        borderRadius: BorderRadius.circular(8),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: HomeColors.chipBg,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [bar(120, 14), const SizedBox(height: 8), bar(80, 11)],
              ),
            ],
          ),
          const SizedBox(height: 16),
          bar(90, 24),
          const SizedBox(height: 14),
          bar(double.infinity, 16),
          const SizedBox(height: 10),
          bar(double.infinity, 13),
          const SizedBox(height: 8),
          bar(180, 13),
          const SizedBox(height: 16),
          bar(110, 40),
        ],
      ),
    );
  }
}
