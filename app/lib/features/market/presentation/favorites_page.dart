import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/glass_sheet.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:wts/shared/widgets/swipe_segmented.dart';
import 'package:wts/shared/widgets/skeletons.dart';
import 'package:flutter/material.dart' hide Text;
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
  final PageController _pager = PageController();

  void _unlove(String id) {
    final saved = ref.read(savedProductIdsProvider.notifier);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        glassSnackBar(
          'Dihapus dari Favorit',
          actionLabel: 'Urungkan',
          onAction: () => saved.add(id),
        ),
      );
    saved.remove(id);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(favoriteProductsProvider);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: MC.bg.surfaceTone,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MarketTitleBar(title: 'Favorit', onBack: () => context.pop()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: SwipeSegmented(
                listenable: _pager,
                position: () =>
                    _pager.hasClients && _pager.page != null ? _pager.page! : 0,
                labels: _kTabs,
                onChanged: (i) => _pager.animateToPage(
                  i,
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pager,
                itemCount: _kTabs.length,
                scrollBehavior: ScrollConfiguration.of(context)
                    .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                itemBuilder: (context, tab) => async.when(
                  loading: () => Skeleton.list(),
                  error: (e, _) => ErrorState(
                    onRetry: () => ref.invalidate(favoritesLoadProvider),
                  ),
                  data: (all) {
                    final list = switch (tab) {
                      1 => all.where((p) => !p.isRent && !p.isFree).toList(),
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
                      key: PageStorageKey('fav_tab_$tab'),
                      padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                          child: Text(
                            '${list.length} Barang',
                            style: mt(
                              size: 12,
                              weight: FontWeight.w700,
                              color: MC.slate.textTone,
                            ),
                          ),
                        ),
                        for (final p in list)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _FavoriteTile(
                              key: ValueKey('fav_${p.id}'),
                              product: p,
                              onTap: () =>
                                  context.push('/market/product/${p.id}'),
                              onUnlove: () => _unlove(p.id),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({
    super.key,
    required this.product,
    required this.onTap,
    required this.onUnlove,
  });

  final VoidCallback onUnlove;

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
      tagBg = Color(0xFFE5E9EF).surfaceTone;
      tagFg = const Color(0xFF475569);
      tag = p.statusLabel.toUpperCase();
    } else if (p.status == ProductStatus.booked) {
      tagBg = AppColors.warning.withValues(alpha: .14);
      tagFg = AppColors.warning;
      tag = p.statusLabel.toUpperCase();
    } else {
      if (p.isFree) {
        tagBg = Color(0xFFD9F5E8).surfaceTone;
        tagFg = const Color(0xFF15803D);
      } else if (p.isRent) {
        tagBg = Color(0xFFE3EDFF).surfaceTone;
        tagFg = MC.blue;
      } else {
        tagBg = const Color(0xFFFFEBD9).surfaceTone;
        tagFg = MC.orangeDeep;
      }
      tag = p.kindLabel.toUpperCase();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.surfaceTone,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Color(0xFFF0F2F6).lineTone),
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
                      child: ProductMedia(
                        product: p,
                        circle: 34,
                        iconSize: 22,
                        thumb: true,
                      ),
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
                                color: AppColors.ink.textTone,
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
                              color: tagBg.surfaceTone,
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
                              ? MC.slateLight.textTone
                              : (p.isFree
                                    ? Color(0xFF15803D).textTone
                                    : MC.orange.textTone),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sold ? 'Sudah tidak tersedia' : seller.name,
                              style: mt(
                                size: 12,
                                weight: FontWeight.w500,
                                color: MC.slateLight.textTone,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: onUnlove,
                            tooltip: 'Hapus dari Favorit',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.favorite_rounded,
                              size: 22,
                              color: MC.red.textTone,
                            ),
                          ),
                        ],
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
