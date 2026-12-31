import 'package:wts/core/router/tab_reselect.dart';
import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/glass_sort_menu.dart';
import 'package:wts/shared/widgets/skeletons.dart';
import 'package:wts/shared/widgets/motion.dart';
import 'package:wts/shared/widgets/wts_header.dart';
import 'package:wts/shared/widgets/wts_fab.dart';
import 'package:wts/shared/widgets/wts_logo.dart';
import 'package:wts/shared/widgets/liquid_glass.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/router/nav_collapse.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_filter_sheet.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/features/market/presentation/product_card.dart';
import 'package:wts/shared/widgets/common_widgets.dart';
import 'package:wts/shared/widgets/top_dock.dart';
import 'package:wts/core/l10n/tr_text.dart';
import 'package:wts/core/services/upload_queue.dart';
import 'package:wts/core/utils/guard.dart';

/// Scroll melewati ambang ini -> navigasi menyusut & header jadi pil melayang.

enum DockId { favorite, orders, search, filter }

class MarketPage extends ConsumerStatefulWidget {
  const MarketPage({super.key});

  @override
  ConsumerState<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends ConsumerState<MarketPage> {
  final _scroll = ScrollController();
  final _refreshKey = GlobalKey<RefreshIndicatorState>();

  // --- Dock vertikal (tombol header yang pindah ke tepi saat scroll) ---
  final _anchors = [for (final id in DockId.values) DockAnchor(id.index)];
  int _dockMask = 0;
  final DockElastic _dockElastic = DockElastic();
  bool _compact = false;
  bool _scrollingDown = true;
  double _lastY = 0;
  double _acc = 0;
  double _favTrigger = double.infinity;
  double _searchTrigger = double.infinity;
  double _topInset = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onTick);
    _scroll.addListener(_maybeLoadMore);
  }

  /// Dekat dasar daftar -> muat halaman berikutnya (20 produk per halaman).
  void _maybeLoadMore() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 700) {
      ref.read(marketFeedProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _dockElastic.dispose();
    _scroll.removeListener(_maybeLoadMore);
    _scroll.removeListener(_onTick);
    _scroll.dispose();
    for (final a in _anchors) {
      a.active.dispose();
    }
    super.dispose();
  }

  /// Ukur posisi tombol header (koordinat konten) agar terbang dari titik asal.
  void _measure() {
    if (!mounted) return;
    final off = _scroll.hasClients ? _scroll.offset : 0.0;
    for (final a in _anchors) {
      final box = a.key.currentContext?.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) {
        final g = box.localToGlobal(Offset.zero);
        a.rect = Rect.fromLTWH(
          g.dx,
          g.dy + off,
          box.size.width,
          box.size.height,
        );
      }
    }
    final fav = _anchors[DockId.favorite.index].rect;
    final orders = _anchors[DockId.orders.index].rect;
    final search = _anchors[DockId.search.index].rect;
    if (fav != null && orders != null && search != null) {
      _favTrigger = (fav.top < orders.top ? fav.top : orders.top) - _topInset;
      _searchTrigger = search.top - _topInset;
    }
  }

  void _onTick() {
    if (!_scroll.hasClients) return;
    final y = _scroll.offset < 0 ? 0.0 : _scroll.offset;
    final d = y - _lastY;
    _lastY = y;
    if (d != 0) {
      if ((d > 0) != (_acc > 0)) _acc = 0;
      _acc += d;
      if (_acc.abs() > 12) _scrollingDown = _acc > 0;
    }

    // Histeresis kecil agar tidak berkedip di ambang.
    final favOut = y > _favTrigger - (_dockMask != 0 ? 8 : 0);
    final searchOut = y > _searchTrigger - (_dockMask & 4 != 0 ? 8 : 0);

    if (!searchOut || !_scrollingDown && _acc.abs() > 12) {
      _compact =
          false; // scroll ke atas / search kembali terlihat -> 4 / 2 awal
    } else if (_scrollingDown && y > _searchTrigger + 70) {
      _compact = true; // scroll terus ke bawah -> cukup cari + pesanan
    }

    final int mask;
    if (!favOut) {
      mask = 0;
    } else if (!searchOut) {
      mask = 3; // favorit + pesanan
    } else if (_compact) {
      mask = (1 << DockId.orders.index) | (1 << DockId.search.index);
    } else {
      mask = 7; // favorit, pesanan, cari
    }
    if (mask != _dockMask) setState(() => _dockMask = mask);
  }

  bool _onScroll(ScrollNotification n) {
    if (n is UserScrollNotification &&
        n.depth == 0 &&
        n.metrics.axis == Axis.vertical) {
      applyNavScrollDirection(ref, n.direction);
    }
    return false;
  }

  /// Ikon Market diketuk lagi: naik ke paling atas, lalu muat ulang.
  Future<void> _onReselect() async {
    await scrollToTop(_scroll);
    if (mounted) {
      await _refreshKey.currentState?.show();
    }
  }

  void _openSearch() => context.push('/market/search');
  void _openFavorites() => context.push('/market/favorites');
  void _openTransactions() => context.push('/market/transactions');
  void _openFilter() => showMarketFilterSheet(context, marketFilterProvider);

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(marketFilterProvider);
    final products = ref.watch(visibleProductsProvider);
    final loadingMore = ref.watch(
      marketFeedProvider.select((a) => a.value?.loadingMore ?? false),
    );
    final top = MediaQuery.paddingOf(context).top;
    // Status navigasi (menyusut/terbuka) dibagi dengan MainShell, sehingga
    // tombol `+` ikut naik saat lingkaran diketuk dan kapsul memanjang.
    final collapsed = ref.watch(navCollapsedProvider);
    _topInset = top;
    ref.listen(tabReselectProvider, (_, next) {
      if (next.tab == 1) _onReselect();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());

    return Scaffold(
      backgroundColor: MC.bg.surfaceTone,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: RefreshIndicator(
              key: _refreshKey,
              edgeOffset: top,
              onRefresh: () async {
                ref.invalidate(marketFeedProvider);
                await ref.read(marketFeedProvider.future);
              },
              child: CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _Header(
                      top: top,
                      filterCount: filter.activeCount,
                      category: filter.category,
                      onSearch: _openSearch,
                      onFilter: _openFilter,
                      onFavorites: _openFavorites,
                      onTransactions: _openTransactions,
                      anchors: _anchors,
                      docked: _dockMask & 3 != 0,
                      onAddProduct: () => context.push('/market/new'),
                      onCategory: (c) => ref
                          .read(marketFilterProvider.notifier)
                          .setCategory(c),
                    ),
                  ),
                  products.when(
                    loading: () => SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        12,
                        16,
                        12,
                        navFabSpace(context),
                      ),
                      sliver: _grid(
                        count: 6,
                        builder: (_, _) => const ProductCardSkeleton(),
                      ),
                    ),
                    error: (e, _) => SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: navSpace(context)),
                        child: ErrorState(
                          onRetry: () => ref.invalidate(marketFeedProvider),
                        ),
                      ),
                    ),
                    data: (list) {
                      if (list.isEmpty) {
                        return SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: navSpace(context)),
                            child: const EmptyState(
                              mascot: EmptyMascots.search,
                              title: 'Pencarian Tidak Ditemukan',
                              message:
                                  'Coba gunakan kata kunci lain atau hapus filter yang sedang aktif.',
                            ),
                          ),
                        );
                      }
                      return SliverMainAxisGroup(
                        slivers: [
                          SliverToBoxAdapter(
                            child: _CountRow(
                              count: list.length,
                              sort: filter.sort,
                              onSort: (s) => ref
                                  .read(marketFilterProvider.notifier)
                                  .setSort(s),
                            ),
                          ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              12,
                              4,
                              12,
                              navFabSpace(context),
                            ),
                            sliver: _grid(
                              count: list.length,
                              builder: (context, i) => ProductCard(
                                key: ValueKey(list[i].id),
                                product: list[i],
                                onTap: () => context.push(
                                  '/market/product/${list[i].id}',
                                ),
                              ),
                            ),
                          ),
                          if (loadingMore)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  bottom: navFabSpace(context),
                                ),
                                child: const Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Dock vertikal di tepi kanan (tombol header yang berpindah).
          ..._dockLayer(top, filter.activeCount > 0),

          // Tombol "+".
          Consumer(
            builder: (context, ref, _) {
              final uploading = ref.watch(
                uploadQueueProvider.select((u) => u.product),
              );
              return WtsFab(
                color: MC.orangeDeep,
                icon: FeatureIcons.plus,
                label: 'Tambah produk',
                collapsed: collapsed,
                loading: uploading,
                onTap: () {
                  if (uploading) {
                    showSnack(
                      context,
                      'Barang sebelumnya masih diunggah. Tunggu sebentar.',
                    );
                    return;
                  }
                  context.push('/market/new');
                },
              );
            },
          ),
        ],
      ),
    );
  }

  List<Widget> _dockLayer(double top, bool filterActive) {
    final width = MediaQuery.sizeOf(context).width;
    final dockLeft =
        width - kDockRight - kDockWidth + (kDockWidth - kDockBtn) / 2;
    final dockTop = top + 40;

    int slotOf(DockId id) {
      var n = 0;
      for (var i = 0; i < id.index; i++) {
        if (_dockMask & (1 << i) != 0) n++;
      }
      return n;
    }

    Widget btn(
      DockId id,
      WtsIcon icon,
      VoidCallback onTap, {
      String? hint,
      bool dot = false,
    }) {
      final a = _anchors[id.index];
      return DockButton(
        anchor: a,
        scroll: _scroll,
        docked: _dockMask & a.bit != 0,
        slot: slotOf(id),
        dockLeft: dockLeft,
        dockTop: dockTop,
        topInset: top,
        icon: icon,
        onTap: onTap,
        hint: hint,
        showDot: dot,
        elastic: _dockElastic,
      );
    }

    return [
      Positioned(
        right: kDockRight,
        top: dockTop,
        child: DockCapsule(
          count: dockPopcount(_dockMask),
          elastic: _dockElastic,
        ),
      ),
      btn(DockId.favorite, FeatureIcons.heart, _openFavorites),
      btn(DockId.orders, FeatureIcons.bag, _openTransactions),
      btn(
        DockId.search,
        FeatureIcons.search,
        _openSearch,
        hint: 'Cari buku, gawai, catatan kuliah',
      ),
    ];
  }

  SliverGrid _grid({
    required int count,
    required Widget Function(BuildContext, int) builder,
  }) {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        mainAxisExtent: kCardExtentPlain,
      ),
      delegate: SliverChildBuilderDelegate(builder, childCount: count),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.top,
    required this.filterCount,
    required this.category,
    required this.onSearch,
    required this.onFilter,
    required this.onFavorites,
    required this.onTransactions,
    required this.onCategory,
    required this.onAddProduct,
    required this.anchors,
    required this.docked,
  });

  final List<DockAnchor> anchors;
  final bool docked;
  final double top;
  final int filterCount;
  final String? category;
  final VoidCallback onSearch;
  final VoidCallback onFilter;
  final VoidCallback onFavorites;
  final VoidCallback onTransactions;
  final VoidCallback onAddProduct;
  final ValueChanged<String?> onCategory;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: top + kWtsHeaderPadding.top),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                height: kWtsHeaderHeight,
                child: Row(
                  children: [
                    const WtsLogo(
                      mark: true,
                      width: kWtsLogoSize,
                      height: kWtsLogoSize,
                    ),
                    const SizedBox(width: 10),
                    Text('Want to Sell', style: wtsTitleStyle(MC.orange)),
                    const Spacer(),
                    // Kapsul putih berisi Favorit + Transaksi (desain). Latarnya
                    // memudar saat tombol terbang ke dock kanan.
                    LiquidGlass(
                      visible: !docked,
                      clipContent: false,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DockAnchorBox(
                            anchor: anchors[DockId.favorite.index],
                            child: Pop(
                              child: RoundIconButton(
                                icon: FeatureIcons.heart,
                                size: 46,
                                shadow: false,
                                background: Colors.transparent,
                                onTap: onFavorites,
                                tooltip: 'Favorit',
                              ),
                            ),
                          ),
                          DockAnchorBox(
                            anchor: anchors[DockId.orders.index],
                            child: Pop(
                              child: RoundIconButton(
                                icon: FeatureIcons.bag,
                                size: 46,
                                shadow: false,
                                background: Colors.transparent,
                                onTap: onTransactions,
                                tooltip: 'Transaksi saya',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Semantics(
                button: true,
                label: 'Mulai jual',
                child: GestureDetector(
                  onTap: onAddProduct,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Align(
                          alignment: Alignment.center,
                          heightFactor: .62,
                          child: Image.asset(
                            'assets/images/banner_wtsell.webp',
                            width: double.infinity,
                            fit: BoxFit.fitWidth,
                            filterQuality: FilterQuality.high,
                            errorBuilder: (_, _, _) =>
                                const SizedBox(height: 120),
                          ),
                        ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: DockAnchorBox(
                anchor: anchors[DockId.search.index],
                child: Morph(
                  tag: 'market-search',
                  icon: Icons.search,
                  child: _SearchBox(onTap: onSearch),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _CategoryChip(
                    label: 'Semua',
                    selected: category == null,
                    onTap: () => onCategory(null),
                  ),
                  for (final c in kProductCategories) ...[
                    const SizedBox(width: 8),
                    _CategoryChip(
                      label: c,
                      selected: category == c,
                      onTap: () => onCategory(category == c ? null : c),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ],
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      child: SizedBox(
        height: 52,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(26),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  AppIcon(FeatureIcons.search, size: 22, color: MC.slate.textTone),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Cari buku, gawai, catatan kuliah, atau tar...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: mt(
                        size: 14,
                        weight: FontWeight.w500,
                        color: MC.slateLight.textTone,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: LiquidGlass(
        shadow: false,
        borderRadius: BorderRadius.circular(12),
        tintColor: selected ? MC.orangeDeep : null,
        tintOpacity: selected ? 0.78 : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          alignment: Alignment.center,
          child: Text(
            label,
            style: mt(
              size: 13,
              weight: FontWeight.w600,
              color: selected ? Colors.white.textTone : AppColors.ink.textTone,
            ),
          ),
        ),
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.count,
    required this.sort,
    required this.onSort,
  });

  final int count;
  final MarketSort sort;
  final ValueChanged<MarketSort> onSort;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 6, 24, 10),
      child: Row(
        children: [
          Text(
            '$count barang',
            style: mt(size: 13, weight: FontWeight.w500, color: MC.slate.textTone),
          ),
          const Spacer(),
          Builder(
            builder: (button) => InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () async {
                final picked = await showGlassSortMenu<MarketSort>(
                  button,
                  values: MarketSort.values,
                  selected: sort,
                  labelOf: (s) => s.label,
                  accent: MC.orangeDeep.textTone,
                );
                if (picked != null) onSort(picked);
              },
              child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  sort.label,
                  style: mt(size: 13, weight: FontWeight.w600, color: MC.ink.textTone),
                ),
                const SizedBox(width: 2),
                AppIcon(
                  FeatureIcons.chevronDown,
                  size: 20,
                  color: MC.ink.textTone,
                ),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================ Dock vertikal

/// Tombol yang bisa "terbang" dari posisi aslinya di header ke dock kanan.
/// Urutan id = urutan slot dari atas: favorit, pesanan, cari, filter.
