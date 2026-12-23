import 'package:wts/core/theme/dark_filter.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/shared/widgets/common_widgets.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

Color productStatusColor(ProductStatus s) {
  switch (s) {
    case ProductStatus.available:
      return AppColors.success;
    case ProductStatus.booked:
      return AppColors.warning;
    case ProductStatus.sold:
      return AppColors.danger;
  }
}

Widget buildProductMedia({
  required Product product,
  int index = 0,
  double iconSize = 36,
}) {
  if (index < product.photoBytesList.length) {
    return Undarken(child: Image.memory(
      product.photoBytesList[index],
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ImagePlaceholder(
        seed: product.seed + index,
        iconSize: iconSize,
      ),
    ));
  }
  if (index < product.imageUrls.length && product.imageUrls[index].isNotEmpty) {
    return Undarken(child: Image.network(
      product.imageUrls[index],
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const SkeletonBox(radius: 0);
      },
      errorBuilder: (_, _, _) => ImagePlaceholder(
        seed: product.seed + index,
        iconSize: iconSize,
      ),
    ));
  }
  return ImagePlaceholder(
    seed: product.seed + index,
    iconSize: iconSize,
  );
}

/// Tinggi tetap sel grid agar baris rapi (foto 142 + teks).
const double kCardExtentPlain = 228;
const double kCardExtentWithPill = 262;

/// Label tag foto (logika asli): Sewa / Second / Baru.
String productTagLabel(Product p) => p.isUsed ? 'Second' : 'Baru';

class ProductCard extends ConsumerWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.showTypePill = false,
    this.highlight = '',
  });

  final Product product;
  final VoidCallback onTap;

  /// Tampilkan pil jenis ("Jual"/"Sewa") di atas judul (hasil pencarian).
  final bool showTypePill;

  /// Kata kunci yang dicetak biru pada judul.
  final String highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(
      savedProductIdsProvider.select((s) => s.contains(product.id)),
    );
    final style = listingStyleOf(product.listingType);
    final titleStyle = mt(
      size: 13,
      weight: FontWeight.w600,
      color: AppColors.ink,
      height: 1.25,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: softShadow(.07, 14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 142,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ProductMedia(product: product, circle: 64, iconSize: 28),
                      if (product.status != ProductStatus.available)
                        Container(
                          color: Colors.black.withValues(alpha: .35),
                          alignment: Alignment.center,
                          child: Text(
                            product.statusLabel.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: _Tag(
                          label: productTagLabel(product),
                          kind: product.kindLabel,
                          rent: product.isRent,
                        ),
                      ),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: GestureDetector(
                          onTap: () => ref
                              .read(savedProductIdsProvider.notifier)
                              .toggle(product.id),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .9),
                              shape: BoxShape.circle,
                            ),
                            child: AppIcon(
                              saved
                                  ? FeatureIcons.heartFilled
                                  : FeatureIcons.heart,
                              size: 18,
                              color: saved ? AppColors.danger : AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showTypePill) ...[
                          ListingPill(type: product.listingType),
                          const SizedBox(height: 8),
                        ],
                        Text.rich(
                          highlightSpan(
                            product.title,
                            highlight,
                            base: titleStyle,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Spacer(),
                        Text(
                          product.priceLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: mt(
                            size: 14,
                            weight: FontWeight.w800,
                            color: style.price,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.kind, required this.rent});

  final String label;
  final String kind;
  final bool rent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          Container(
            width: 1,
            height: 9,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            color: const Color(0xFFCBD5E1),
          ),
          Text(
            kind,
            style: TextStyle(
              color: rent ? MC.blue : const Color(0xFF16A34A),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
