import 'package:wts/shared/widgets/glass_surface.dart';
import 'package:wts/shared/widgets/wts_back_button.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_filter_sheet.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/features/market/presentation/product_card.dart';
import 'package:wts/shared/widgets/common_widgets.dart';
import 'package:wts/core/l10n/tr_text.dart';

const _kTabs = <String>['Semua', 'Dijual', 'Disewakan', 'Gratis'];

int _tabOf(MarketFilter f) {
  if (f.onlyFree) return 3;
  if (f.type == ListingType.sell) return 1;
  if (f.type == ListingType.rent) return 2;
  return 0;
}

/// Pencarian Market: riwayat & populer -> saran saat mengetik -> hasil.
class MarketSearchPage extends ConsumerStatefulWidget {
  const MarketSearchPage({
    super.key,
    this.initialQuery = '',
    this.initialFilter,
  });

  final String initialQuery;

  /// Filter awal (mis. dari ketukan kondisi/kategori/titik COD di detail produk).
  final MarketFilter? initialFilter;

  @override
  ConsumerState<MarketSearchPage> createState() => _MarketSearchPageState();
}

class _MarketSearchPageState extends ConsumerState<MarketSearchPage> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    Future.microtask(() {
      if (!mounted) return;
      ref
          .read(searchFilterProvider.notifier)
          .replace(widget.initialFilter ?? const MarketFilter());
      if (widget.initialQuery.isNotEmpty) {
        _controller.text = widget.initialQuery;
        _submit(widget.initialQuery);
      } else if (widget.initialFilter != null) {
        setState(() => _submitted = true);
      } else {
        _focus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final q = raw.trim();
    if (q.isEmpty) return;
    _controller.value = TextEditingValue(
      text: q,
      selection: TextSelection.collapsed(offset: q.length),
    );
    ref.read(recentSearchesProvider.notifier).add(q);
    ref.read(searchFilterProvider.notifier).setQuery(q);
    _focus.unfocus();
    setState(() => _submitted = true);
  }

  /// Buka sheet filter; setelah "Terapkan" hasil langsung ditampilkan.
  Future<void> _openFilter() async {
    await showMarketFilterSheet(context, searchFilterProvider);
    if (!mounted) return;
    final f = ref.read(searchFilterProvider);
    final q = _controller.text.trim();
    ref.read(searchFilterProvider.notifier).setQuery(q);
    if (q.isNotEmpty || _chipCount(f) > 0) {
      _focus.unfocus();
      setState(() => _submitted = true);
    }
  }

  void _fill(String text) {
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() => _submitted = false);
    _focus.requestFocus();
  }

  void _clear() {
    _controller.clear();
    setState(() => _submitted = false);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final typing = _focus.hasFocus || !_submitted;
    final text = _controller.text;
    final showResults = _submitted && !_focus.hasFocus;

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: MarketBackdrop(
        style: MarketBackdropStyle.cool,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _topBar(showFilter: !(typing && text.isNotEmpty)),
              Expanded(
                child: showResults
                    ? _Results(query: text.trim())
                    : _Panel(
                        child: text.trim().isEmpty
                            ? _Idle(onPick: (q) => _submit(q))
                            : _Suggestions(
                                query: text.trim(),
                                onSubmit: _submit,
                                onFill: _fill,
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar({required bool showFilter}) {
    final hasText = _controller.text.isNotEmpty;
    final filterCount = ref.watch(searchFilterProvider).activeCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Row(
        children: [
          WtsBackButton(onTap: () => context.pop()),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 50,
              padding: const EdgeInsets.only(left: 16, right: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .95),
                borderRadius: BorderRadius.circular(25),
                boxShadow: softShadow(.10, 16),
              ),
              child: Row(
                children: [
                  const AppIcon(FeatureIcons.search, size: 22, color: MC.ink),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      textInputAction: TextInputAction.search,
                      cursorColor: MC.blue,
                      onChanged: (_) => setState(() => _submitted = false),
                      onSubmitted: _submit,
                      style: mt(
                        size: 14,
                        weight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: 'Cari barang, buku, alat praktik',
                        hintStyle: mt(
                          size: 14,
                          weight: FontWeight.w500,
                          color: MC.slate,
                        ),
                      ),
                    ),
                  ),
                  if (hasText && _focus.hasFocus)
                    GestureDetector(
                      onTap: _clear,
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: AppIcon(
                          FeatureIcons.circleX,
                          size: 24,
                          color: MC.ink,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (showFilter) ...[
            const SizedBox(width: 10),
            Stack(
              clipBehavior: Clip.none,
              children: [
                RoundIconButton(
                  icon: FeatureIcons.filter,
                  size: 48,
                  iconSize: 24,
                  onTap: _openFilter,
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
          ],
        ],
      ),
    );
  }
}

/// Panel putih berujung membulat di bawah bilah pencarian.
class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

class _Idle extends ConsumerWidget {
  const _Idle({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentSearchesProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
      children: [
        if (recent.isNotEmpty) ...[
          Row(
            children: [
              Text(
                'Pencarian terakhir',
                style: mt(
                  size: 15,
                  weight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => ref.read(recentSearchesProvider.notifier).clear(),
                child: Text(
                  'Hapus semua',
                  style: mt(size: 13, weight: FontWeight.w700, color: MC.blue),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final q in recent)
            InkWell(
              onTap: () => onPick(q),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEEF1F6),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: const AppIcon(
                          FeatureIcons.clock,
                          size: 16,
                          color: MC.slate,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        q,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: mt(
                          size: 14,
                          weight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          ref.read(recentSearchesProvider.notifier).remove(q),
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: AppIcon(
                          FeatureIcons.close,
                          size: 18,
                          color: MC.slateLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
        ],
        Text(
          'Pencarian populer',
          style: mt(size: 15, weight: FontWeight.w800, color: AppColors.ink),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 12,
          children: [
            for (final q in const [
              'IoT',
              'Buku',
              'Elektronik',
              'Kos',
              'Perabot',
              'Keyboard',
            ])
              GestureDetector(
                onTap: () => onPick(q),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F1FE),
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: const Color(0xFFD3E1F8)),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      q,
                      style: mt(
                        size: 13,
                        weight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Suggestions extends ConsumerWidget {
  const _Suggestions({
    required this.query,
    required this.onSubmit,
    required this.onFill,
  });

  final String query;
  final ValueChanged<String> onSubmit;
  final ValueChanged<String> onFill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    final items = searchSuggestions(query, products);
    final q = query.toLowerCase();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        for (final s in items)
          InkWell(
            onTap: () => onSubmit(s),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEFF2F8),
                      shape: BoxShape.circle,
                    ),
                    child: const AppIcon(
                      FeatureIcons.search,
                      size: 24,
                      color: Color(0xFF5B6B8C),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: s.toLowerCase().startsWith(q)
                                ? s.substring(0, q.length)
                                : '',
                            style: mt(
                              size: 14,
                              weight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          TextSpan(
                            text: s.toLowerCase().startsWith(q)
                                ? s.substring(q.length)
                                : s,
                            style: mt(
                              size: 14,
                              weight: FontWeight.w500,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => onFill(s),
                    behavior: HitTestBehavior.opaque,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: AppIcon(
                        FeatureIcons.arrowUpLeft,
                        size: 20,
                        color: MC.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(searchFilterProvider);
    final results = ref.watch(searchResultsProvider);
    final tab = _tabOf(filter);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: PillSegmented(
            labels: _kTabs,
            index: tab,
            height: 44,
            fontSize: 14,
            selectedColor: MC.orangeDeep,
            onChanged: (i) =>
                ref.read(searchFilterProvider.notifier).setKind(i),
          ),
        ),
        const _ActiveFilterChips(),
        Expanded(
          child: results.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                ErrorState(onRetry: () => ref.invalidate(productsProvider)),
            data: (list) {
              if (list.isEmpty) {
                return EmptyState(
                  mascot: EmptyMascots.search,
                  title: 'Pencarian Tidak Ditemukan',
                  message:
                      'Coba gunakan kata kunci lain atau hapus filter yang sedang aktif.',
                  actionLabel: 'Hapus filter',
                  outlined: true,
                  onAction: () {
                    final q = ref.read(searchFilterProvider).query;
                    ref
                        .read(searchFilterProvider.notifier)
                        .replace(MarketFilter(query: q));
                  },
                );
              }
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: Text(
                        '${list.length} barang',
                        style: mt(
                          size: 13,
                          weight: FontWeight.w500,
                          color: MC.slate,
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 24 + bottom),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                            mainAxisExtent: kCardExtentPlain,
                          ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => ProductCard(
                          product: list[i],
                          highlight: query,
                          onTap: () =>
                              context.push('/market/product/${list[i].id}'),
                        ),
                        childCount: list.length,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Jumlah chip filter aktif (jenis dikelola tab Semua/Jual/Sewa, jadi tidak dihitung).
int _chipCount(MarketFilter f) => _chipsOf(f, (_) {}).length;

class _ChipData {
  const _ChipData(this.label, this.onRemove);
  final String label;
  final VoidCallback onRemove;
}

List<_ChipData> _chipsOf(
  MarketFilter f,
  void Function(MarketFilter Function(MarketFilter)) upd,
) {
  return [
    if (f.category != null)
      _ChipData(f.category!, () => upd((d) => d.copyWith(category: null))),
    if (f.condition != null)
      _ChipData(
        f.condition == ItemCondition.brandNew ? 'Baru' : 'Second',
        () => upd((d) => d.copyWith(condition: null)),
      ),
    if (f.meetingPoint != null)
      _ChipData(
        'COD: ${f.meetingPoint}',
        () => upd((d) => d.copyWith(meetingPoint: null)),
      ),
    if (f.minPrice != null)
      _ChipData(
        'Min ${formatRp(f.minPrice!)}',
        () => upd((d) => d.copyWith(minPrice: null)),
      ),
    if (f.maxPrice != null)
      _ChipData(
        'Maks ${formatRp(f.maxPrice!)}',
        () => upd((d) => d.copyWith(maxPrice: null)),
      ),
    if (f.onlyAvailable)
      _ChipData('Tersedia', () => upd((d) => d.copyWith(onlyAvailable: false))),
    if (f.onlyNegotiable)
      _ChipData(
        'Bisa nego',
        () => upd((d) => d.copyWith(onlyNegotiable: false)),
      ),
    if (f.onlyFixedPrice)
      _ChipData(
        'Harga pas',
        () => upd((d) => d.copyWith(onlyFixedPrice: false)),
      ),
    if (f.handover != null)
      _ChipData(f.handover!, () => upd((d) => d.copyWith(handover: null))),
    if (f.onlyMine)
      _ChipData('Produk saya', () => upd((d) => d.copyWith(onlyMine: false))),
    if (f.sort != MarketSort.newest)
      _ChipData(
        f.sort.label,
        () => upd((d) => d.copyWith(sort: MarketSort.newest)),
      ),
  ];
}

/// Indikator filter aktif: chip yang bisa dihapus satu-satu + "Hapus semua".
class _ActiveFilterChips extends ConsumerWidget {
  const _ActiveFilterChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(searchFilterProvider);
    void upd(MarketFilter Function(MarketFilter) f) => ref
        .read(searchFilterProvider.notifier)
        .replace(f(ref.read(searchFilterProvider)));

    final chips = _chipsOf(filter, upd);
    if (chips.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
        children: [
          for (final c in chips) ...[
            _FilterChip(label: c.label, onRemove: c.onRemove),
            const SizedBox(width: 8),
          ],
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => upd(
              (d) => d.copyWith(
                category: null,
                condition: null,
                meetingPoint: null,
                minPrice: null,
                maxPrice: null,
                onlyAvailable: false,
                onlyNegotiable: false,
                onlyFixedPrice: false,
                handover: null,
                onlyMine: false,
                sort: MarketSort.newest,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(
                child: Text(
                  'Hapus semua',
                  style: mt(size: 14, weight: FontWeight.w700, color: MC.blue),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onRemove,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 16, right: 12),
        decoration: BoxDecoration(
          color: MC.blueSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFDCE5FB)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: mt(size: 14, weight: FontWeight.w600, color: MC.ink),
            ),
            const SizedBox(width: 8),
            const XMark(size: 11, color: MC.blue),
          ],
        ),
      ),
    );
  }
}
