import 'package:flutter/material.dart' hide Text;
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/shared/models/app_user.dart';
import 'package:wts/shared/widgets/common_widgets.dart';
import 'package:wts/core/l10n/tr_text.dart';

const _kTabs = <String>['Semua', 'Dijual', 'Disewakan', 'Gratis'];

/// Halaman "Favorit": daftar produk yang disimpan, geser untuk menghapus.
class FavoritesPage extends ConsumerStatefulWidget {
  const FavoritesPage({super.key});

  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends ConsumerState<FavoritesPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(favoriteProductsProvider);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: MC.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MarketTitleBar(title: 'Favorit', onBack: () => context.pop()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: PillSegmented(
                labels: _kTabs,
                index: _tab,
                height: 44,
                onChanged: (i) => setState(() => _tab = i),
              ),
            ),
            Expanded(
              child: async.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) =>
                    ErrorState(onRetry: () => ref.invalidate(productsProvider)),
                data: (all) {
                  final list = switch (_tab) {
                    1 => all
                        .where((p) => !p.isRent && !p.isFree)
                        .toList(),
                    2 => all.where((p) => p.isRent).toList(),
                    3 => all.where((p) => p.isFree).toList(),
                    _ => all,
                  };
                  if (list.isEmpty) {
                    return EmptyState(
                      mascot: EmptyMascots.noFavorite,
                      title: 'Belum Ada\nProduk yang Disukai',
                      message:
                          'Yuk, jelajahi produk menarik dan tandai favoritmu',
                      actionLabel: 'Jelajahi market',
                      onAction: () => context.go('/market'),
                    );
                  }
                  return ListView(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                        child: Text(
                          '${list.length} Barang',
                          style: mt(
                            size: 12,
                            weight: FontWeight.w700,
                            color: MC.slate,
                          ),
                        ),
                      ),
                      for (final p in list)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Dismissible(
                            key: ValueKey('fav_${p.id}'),
                            direction: DismissDirection.endToStart,
                            dismissThresholds: const {
                              DismissDirection.endToStart: .55,
                            },
                            onDismissed: (_) => ref
                                .read(savedProductIdsProvider.notifier)
                                .remove(p.id),
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 22),
                              decoration: BoxDecoration(
                                color: MC.red,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const AppIcon(
                                FeatureIcons.trash,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                            child: _FavoriteTile(
                              product: p,
                              onTap: () =>
                                  context.push('/market/product/${p.id}'),
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                      const _SwipeHint(),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final sold = p.isSold;
    final seller = userById(p.sellerId);

    // Tag memakai status & jenis asli: JUAL / SEWA, atau status produk.
    final Color tagBg;
    final Color tagFg;
    final String tag;
    if (sold) {
      tagBg = const Color(0xFFE5E9EF);
      tagFg = const Color(0xFF475569);
      tag = p.statusLabel.toUpperCase();
    } else if (p.status == ProductStatus.booked) {
      tagBg = AppColors.warning.withValues(alpha: .14);
      tagFg = AppColors.warning;
      tag = p.statusLabel.toUpperCase();
    } else {
      if (p.isFree) {
        tagBg = const Color(0xFFD9F5E8);
        tagFg = const Color(0xFF15803D);
      } else if (p.isRent) {
        tagBg = const Color(0xFFE3EDFF);
        tagFg = MC.blue;
      } else {
        tagBg = const Color(0xFFFFEBD9);
        tagFg = MC.orangeDeep;
      }
      tag = p.kindLabel.toUpperCase();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0F2F6)),
        boxShadow: softShadow(.05, 12),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 78,
                    height: 78,
                    child: ColorFiltered(
                      colorFilter: sold
                          ? const ColorFilter.mode(
                              Colors.grey,
                              BlendMode.saturation,
                            )
                          : const ColorFilter.mode(
                              Colors.transparent,
                              BlendMode.dst,
                            ),
                      child: ProductMedia(product: p, circle: 34, iconSize: 22),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              p.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: mt(
                                size: 14,
                                weight: FontWeight.w700,
                                color: AppColors.ink,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: tagBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              tag,
                              style: mt(
                                size: 10.5,
                                weight: FontWeight.w700,
                                color: tagFg,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.priceLabel,
                        style: mt(
                          size: 14,
                          weight: FontWeight.w800,
                          color: sold
                              ? MC.slateLight
                              : (p.isFree
                                  ? const Color(0xFF15803D)
                                  : MC.orange),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sold ? 'Sudah tidak tersedia' : seller.name,
                        style: mt(
                          size: 12,
                          weight: FontWeight.w500,
                          color: MC.slateLight,
                        ),
                      ),
                    ],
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

class _SwipeHint extends StatelessWidget {
  const _SwipeHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFE5EDFC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: AppIcon(FeatureIcons.chevronLeft, size: 18, color: MC.blue),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Geser ke kiri untuk menghapus dari Favorit. Geser sampai habis untuk langsung menghapus.',
              style: mt(
                size: 12,
                weight: FontWeight.w600,
                color: MC.blue,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
