import 'package:flutter/material.dart';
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

/// Scroll melewati ambang ini -> navigasi menyusut & header jadi pil melayang.

/// Jarak antara tombol `+` dan kapsul navigasi di bawahnya.
const double _kFabGap = 12;

enum DockId { favorite, orders, search, filter }

class MarketPage extends ConsumerStatefulWidget {
  const MarketPage({super.key});

  @override
  ConsumerState<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends ConsumerState<MarketPage> {
  final _scroll = ScrollController();

  // --- Dock vertikal (tombol header yang pindah ke tepi saat scroll) ---
  final _anchors = [for (final id in DockId.values) DockAnchor(id.index)];
  int _dockMask = 0;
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
        a.rect = Rect.fromLTWH(g.dx, g.dy + off, box.size.width, box.size.height);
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
      _compact = false; // scroll ke atas / search kembali terlihat -> 4 / 2 awal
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
      mask = 15; // semua: favorit, pesanan, cari, filter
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());

    // FAB "+" : di atas kapsul saat penuh, sejajar lingkaran saat menyusut.
    final fabBottom = collapsed
        ? navCircleBottom(context)
        : navBottomGap(context) + kNavHeight + _kFabGap;

    return Scaffold(
      backgroundColor: MC.bg,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: RefreshIndicator(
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
                      onCategory: (c) => ref
                          .read(marketFilterProvider.notifier)
                          .setCategory(c),
                    ),
                  ),
                  products.when(
                    loading: () => SliverPadding(
                      padding: EdgeInsets.fromLTRB(12, 16, 12, navFabSpace(context)),
                      sliver: _grid(
                        count: 6,
                        builder: (_, _) => const SkeletonBox(radius: 16),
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
                            padding:
                                EdgeInsets.only(bottom: navSpace(context)),
                            child: const EmptyState(
                              icon: FeatureIcons.search,
                              title: 'Belum ada barang',
                              message:
                                  'Coba ubah filter, atau jadilah yang pertama memposting.',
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
                            padding:
                                EdgeInsets.fromLTRB(12, 4, 12, navFabSpace(context)),
                            sliver: _grid(
                              count: list.length,
                              builder: (context, i) => ProductCard(
                                product: list[i],
                                onTap: () => context
                                    .push('/market/product/${list[i].id}'),
                              ),
                            ),
                          ),
                          if (loadingMore)
                            const SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.only(bottom: 90),
                                child: Center(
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
          AnimatedPositioned(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeInOutCubic,
            right: collapsed ? kNavCollapsedLeft : kNavSideGap,
            bottom: fabBottom,
            child: _AddFab(onTap: () => context.push('/market/new')),
          ),
        ],
      ),
    );
  }

  List<Widget> _dockLayer(double top, bool filterActive) {
    final width = MediaQuery.sizeOf(context).width;
    final dockLeft = width - kDockRight - kDockWidth + (kDockWidth - kDockBtn) / 2;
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
      );
    }

    return [
      Positioned(
        right: kDockRight,
        top: dockTop,
        child: DockCapsule(count: dockPopcount(_dockMask)),
      ),
      btn(DockId.favorite, FeatureIcons.heart, _openFavorites),
      btn(DockId.orders, FeatureIcons.bag, _openTransactions),
      btn(
        DockId.search,
        FeatureIcons.search,
        _openSearch,
        hint: 'Cari buku, gawai, catatan kuliah',
      ),
      btn(
        DockId.filter,
        FeatureIcons.filter,
        _openFilter,
        dot: filterActive,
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
    required this.anchors,
  });

  final List<DockAnchor> anchors;
  final double top;
  final int filterCount;
  final String? category;
  final VoidCallback onSearch;
  final VoidCallback onFilter;
  final VoidCallback onFavorites;
  final VoidCallback onTransactions;
  final ValueChanged<String?> onCategory;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: WarmGlow()),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: top + 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/logo_wts.png',
                    width: 42,
                    height: 42,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const WtsLogoMark(size: 42),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Want to Sell',
                    style: mt(
                      size: 16,
                      weight: FontWeight.w800,
                      color: MC.orange,
                    ),
                  ),
                  const Spacer(),
                  DockAnchorBox(
                    anchor: anchors[DockId.favorite.index],
                    child: RoundIconButton(
                      icon: FeatureIcons.heart,
                      size: 44,
                      onTap: onFavorites,
                      tooltip: 'Favorit',
                    ),
                  ),
                  const SizedBox(width: 12),
                  DockAnchorBox(
                    anchor: anchors[DockId.orders.index],
                    child: RoundIconButton(
                      icon: FeatureIcons.bag,
                      size: 44,
                      onTap: onTransactions,
                      tooltip: 'Transaksi saya',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Cari apa\n',
                      style: mt(
                        size: 24,
                        weight: FontWeight.w800,
                        color: MC.ink,
                        height: 1.15,
                      ),
                    ),
                    TextSpan(
                      text: 'hari ini?',
                      style: mt(
                        size: 24,
                        weight: FontWeight.w800,
                        color: MC.orange,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Barang kuliah, kos, sampai jasa dari sesama\nmahasiswa Nusa Putra.',
                style: mt(
                  size: 13,
                  weight: FontWeight.w500,
                  color: MC.slate,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Row(
                children: [
                  Expanded(
                    child: DockAnchorBox(
                      anchor: anchors[DockId.search.index],
                      child: _SearchBox(onTap: onSearch),
                    ),
                  ),
                  const SizedBox(width: 14),
                  DockAnchorBox(
                    anchor: anchors[DockId.filter.index],
                    child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      RoundIconButton(
                        icon: FeatureIcons.filter,
                        size: 52,
                        iconSize: 24,
                        onTap: onFilter,
                        tooltip: 'Filter',
                      ),
                      if (filterCount > 0)
                        Positioned(
                          right: 2,
                          top: 2,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: MC.orange,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  _CategoryChip(
                    label: 'Semua',
                    selected: category == null,
                    onTap: () => onCategory(null),
                  ),
                  for (final c in kProductCategories) ...[
                    const SizedBox(width: 6),
                    _CategoryChip(
                      label: c,
                      selected: category == c,
                      onTap: () => onCategory(category == c ? null : c),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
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
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(26),
        boxShadow: softShadow(.10, 16),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                const AppIcon(FeatureIcons.search, size: 22, color: MC.slate),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Cari buku, gawai, catatan kuliah',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: mt(
                      size: 14,
                      weight: FontWeight.w500,
                      color: MC.slateLight,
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? MC.blue : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? MC.blue : MC.line),
        ),
        child: Text(
          label,
          style: mt(
            size: 13,
            weight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink,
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
            style: mt(size: 13, weight: FontWeight.w500, color: MC.slate),
          ),
          const Spacer(),
          PopupMenuButton<MarketSort>(
            onSelected: onSort,
            position: PopupMenuPosition.under,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            color: Colors.white,
            itemBuilder: (_) => [
              for (final s in MarketSort.values)
                PopupMenuItem(
                  value: s,
                  child: Text(
                    s.label,
                    style: mt(
                      size: 14,
                      weight: s == sort ? FontWeight.w700 : FontWeight.w500,
                      color: s == sort ? MC.blue : MC.text,
                    ),
                  ),
                ),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  sort.label,
                  style: mt(size: 13, weight: FontWeight.w600, color: MC.ink),
                ),
                const SizedBox(width: 2),
                const AppIcon(
                  FeatureIcons.chevronDown,
                  size: 20,
                  color: MC.ink,
                ),
              ],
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
class _AddFab extends StatelessWidget {
  const _AddFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: kNavCircle,
      height: kNavCircle,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: MC.blue,
        boxShadow: [
          BoxShadow(
            color: MC.blue.withValues(alpha: .42),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const AppIcon(FeatureIcons.plus, size: 30, color: Colors.white),
        ),
      ),
    );
  }
}