import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../../../core/theme/home_ui.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/models/app_user.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/soft_ui.dart' show MC, ProductMedia;
import '../../../market/domain/product.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Kartu produk Market yang muncul di linimasa Home (desain WTS Share):
/// penjual + waktu, foto di kiri, label jenis, judul, harga, kategori · kondisi.
class FeedProductCard extends StatelessWidget {
  const FeedProductCard({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final seller = userById(p.sellerId);
    final kindBg = p.isFree
        ? const Color(0xFFD9F5E8)
        : (p.isRent ? const Color(0xFFE3EDFF) : const Color(0xFFFFEBD9));
    final kindFg = p.isFree
        ? const Color(0xFF15803D)
        : (p.isRent ? MC.blue : MC.orangeDeep);

    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () => context.push('/market/product/${p.id}'),
        child: Container(
          decoration: const BoxDecoration(
            border: Border.symmetric(
              horizontal: BorderSide(color: Color(0xFFE5E9F0)),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppUserAvatar(user: seller, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          seller.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HomeText.s(15, weight: FontWeight.w700),
                        ),
                        Text(
                          [
                            if (seller.major != null) seller.major!,
                            timeAgo(p.createdAt),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HomeText.s(13, color: HomeColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.more_horiz_rounded,
                    size: 22,
                    color: HomeColors.muted,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 126,
                      height: 126,
                      child: ProductMedia(product: p, circle: 44, iconSize: 26),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: kindBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: kindFg.withValues(alpha: .25),
                            ),
                          ),
                          child: Text(
                            p.kindLabel.toUpperCase(),
                            style: HomeText.s(
                              12,
                              weight: FontWeight.w800,
                              color: kindFg,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          p.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: HomeText.s(16, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          p.priceLabel,
                          style: HomeText.s(
                            18,
                            weight: FontWeight.w800,
                            color: p.isFree
                                ? const Color(0xFF15803D)
                                : MC.orangeDeep,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${p.categoryLabel} · ${p.isUsed ? 'Second' : 'Baru'}',
                          style: HomeText.s(
                            13,
                            weight: FontWeight.w600,
                            color: HomeColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
