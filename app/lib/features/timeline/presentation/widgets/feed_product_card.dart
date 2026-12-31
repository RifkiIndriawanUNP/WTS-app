import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/motion.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../../../core/theme/home_ui.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/models/app_user.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/soft_ui.dart' show MC, ProductMedia;
import '../../../market/domain/product.dart';
import 'package:wts/core/l10n/tr_text.dart';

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

    return TapOrigin(
      child: Material(
        color: Colors.white.surfaceTone,
        child: InkWell(
          onTap: () => context.push('/market/product/${p.id}'),
          child: Container(
            decoration: BoxDecoration(
              border: Border.symmetric(
                horizontal: BorderSide(color: Color(0xFFE5E9F0).lineTone),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppUserAvatar(user: seller, size: 42),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            seller.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: HomeText.s(14.5, weight: FontWeight.w700),
                          ),
                          Text(
                            [
                              if (seller.major != null) seller.major!,
                              timeAgo(p.createdAt),
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: HomeText.s(12, color: HomeColors.muted.textTone),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.more_horiz_rounded,
                      size: 20,
                      color: HomeColors.muted.textTone,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 120,
                        height: 120,
                        child: ProductMedia(
                          product: p,
                          circle: 42,
                          iconSize: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: kindBg.surfaceTone,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: kindFg.withValues(alpha: .25).lineTone,
                              ),
                            ),
                            child: Text(
                              p.kindLabel.toUpperCase(),
                              style: HomeText.s(
                                11,
                                weight: FontWeight.w800,
                                color: kindFg,
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            p.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: HomeText.s(15.5, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            p.priceLabel,
                            style: HomeText.s(
                              17,
                              weight: FontWeight.w800,
                              color: p.isFree
                                  ? Color(0xFF15803D).textTone
                                  : MC.orangeDeep.textTone,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${p.categoryLabel} · ${p.isUsed ? 'Second' : 'Baru'}',
                            style: HomeText.s(
                              12.5,
                              weight: FontWeight.w600,
                              color: HomeColors.muted.textTone,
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
      ),
    );
  }
}
