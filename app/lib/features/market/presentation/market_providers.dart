import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/audio/sfx.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/supabase/supabase_providers.dart';
import 'package:wts/features/auth/presentation/providers/auth_providers.dart';
import 'package:wts/features/market/data/supabase_market_repository.dart';
import 'package:wts/features/market/domain/market_repository.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/domain/product_query.dart';
import 'package:wts/shared/models/app_user.dart';

// Filter, urutan, dan ProductQuery ada di domain; diekspor agar layar tetap
// cukup mengimpor file ini.
export 'package:wts/features/market/domain/product_query.dart';

/// Market online (Supabase). Repo dibuat ulang saat akun berganti supaya cache
/// produk tidak terbawa ke akun lain.
final marketRepositoryProvider = Provider<MarketRepository>((ref) {
  ref.watch(currentUserIdProvider);
  return SupabaseMarketRepository(
    ref.watch(supabaseProvider),
    me: () {
      final p = ref.read(authControllerProvider).user;
      return p == null ? null : AppUser.fromProfile(p);
    },
  );
});

/// Produk yang sudah dimuat repo (cache), BUKAN seluruh Market. Untuk daftar
/// utama pakai [marketFeedProvider] / [searchFeedProvider].
final productsProvider = StreamProvider<List<Product>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(marketRepositoryProvider).watchProducts();
});

final _productFetchProvider = FutureProvider.family<Product?, String>((ref, id) {
  return ref.watch(marketRepositoryProvider).fetchProduct(id);
});

/// Satu produk: dari cache bila sudah dimuat, kalau belum diambil dari server.
final productByIdProvider =
    Provider.family<AsyncValue<Product?>, String>((ref, id) {
  final cached = ref
      .watch(productsProvider)
      .value
      ?.where((p) => p.id == id)
      .firstOrNull;
  if (cached != null) return AsyncData(cached);
  return ref.watch(_productFetchProvider(id));
});

class MarketFilterNotifier extends Notifier<MarketFilter> {
  @override
  MarketFilter build() => const MarketFilter();

  void setQuery(String query) => state = state.copyWith(query: query);

  void setCategory(String? category) =>
      state = state.copyWith(category: category);

  void toggleSaved() => state = state.copyWith(onlySaved: !state.onlySaved);

  void toggleMine() => state = state.copyWith(onlyMine: !state.onlyMine);

  void setType(ListingType? type) => state = state.copyWith(type: type);

  void setSort(MarketSort sort) => state = state.copyWith(sort: sort);

  void replace(MarketFilter next) => state = next;
}

final marketFilterProvider =
    NotifierProvider<MarketFilterNotifier, MarketFilter>(
  MarketFilterNotifier.new,
);

/// Produk yang disimpan. Online: dimuat dari tabel saved_products dan setiap
/// perubahan ditulis ke sana (dibatalkan bila gagal).
class SavedProductIds extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(currentProfileProvider);
    unawaited(_load());
    return <String>{};
  }

  Future<void> _load() async {
    try {
      final ids = await ref.read(marketRepositoryProvider).fetchSavedIds();
      if (ids != null && ref.mounted) state = ids;
    } catch (_) {} // tetap pakai isi sementara
  }

  void toggle(String id) {
    final next = {...state};
    final nowSaved = !next.remove(id);
    if (nowSaved) {
      next.add(id);
      SfxPlayer.play(Sfx.love);
    }
    state = next;
    unawaited(_persist(id, nowSaved));
  }

  void add(String id) {
    if (state.contains(id)) return;
    state = {...state, id};
    unawaited(_persist(id, true));
  }

  void remove(String id) {
    if (!state.contains(id)) return;
    state = {...state}..remove(id);
    unawaited(_persist(id, false));
  }

  Future<void> _persist(String id, bool saved) async {
    try {
      await ref.read(marketRepositoryProvider).setSaved(id, saved);
    } catch (_) {
      if (!ref.mounted) return;
      final back = {...state};
      if (saved) {
        back.remove(id);
      } else {
        back.add(id);
      }
      state = back; // gagal disimpan: kembalikan
    }
  }
}

final savedProductIdsProvider =
    NotifierProvider<SavedProductIds, Set<String>>(SavedProductIds.new);

// ------------------------------------------------------------ Daftar berhalaman

/// Isi satu daftar berhalaman (20 per halaman; filter & urutan di server).
class MarketFeedState {
  const MarketFeedState({
    this.items = const [],
    this.hasMore = false,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<Product> items;
  final bool hasMore;
  final bool loadingMore;
  final bool loadMoreFailed;

  MarketFeedState copyWith({
    List<Product>? items,
    bool? loadingMore,
    bool? loadMoreFailed,
  }) => MarketFeedState(
    items: items ?? this.items,
    hasMore: hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
  );
}

/// Daftar produk menurut satu filter. Berubah filter / akun -> dimuat ulang dari
/// halaman pertama. [loadMore] mengambil halaman berikutnya.
class MarketFeedNotifier extends AsyncNotifier<MarketFeedState> {
  MarketFeedNotifier(this._filter);

  final NotifierProvider<MarketFilterNotifier, MarketFilter> _filter;

  ProductQuery _query(int offset) => ProductQuery(
    filter: ref.read(_filter),
    offset: offset,
    savedIds: ref.read(savedProductIdsProvider),
    meId: ref.read(currentUserIdProvider),
  );

  @override
  Future<MarketFeedState> build() async {
    ref.watch(_filter);
    ref.watch(currentUserIdProvider);
    final repo = ref.watch(marketRepositoryProvider);
    // Perubahan produk (diperpanjang, terjual, dihapus, takedown) -> sesuaikan
    // baris yang sudah tampil tanpa memuat ulang.
    ref.listen(productsProvider, (_, next) => _sync(next.value));
    final page = await repo.fetchPage(_query(0));
    return MarketFeedState(items: page.items, hasMore: page.hasMore);
  }

  void _sync(List<Product>? cache) {
    final cur = state.value;
    if (cache == null || cur == null || cur.loadingMore) return;
    final byId = {for (final p in cache) p.id: p};
    final next = [
      for (final p in cur.items)
        if (byId[p.id] != null) byId[p.id]!,
    ];
    state = AsyncData(cur.copyWith(items: next));
  }

  Future<void> loadMore() async {
    final cur = state.value;
    if (cur == null || !cur.hasMore || cur.loadingMore) return;
    state = AsyncData(cur.copyWith(loadingMore: true, loadMoreFailed: false));
    try {
      final page = await ref
          .read(marketRepositoryProvider)
          .fetchPage(_query(cur.items.length));
      state = AsyncData(
        MarketFeedState(
          items: [...cur.items, ...page.items],
          hasMore: page.hasMore,
        ),
      );
    } catch (_) {
      state = AsyncData(cur.copyWith(loadingMore: false, loadMoreFailed: true));
    }
  }
}

/// Daftar utama tab Market.
final marketFeedProvider =
    AsyncNotifierProvider<MarketFeedNotifier, MarketFeedState>(
      () => MarketFeedNotifier(marketFilterProvider),
    );

final visibleProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  return ref.watch(marketFeedProvider).whenData((s) => s.items);
});

// ------------------------------------------------------------ Tambahan UI
// Semua di bawah ini hanya turunan dari data yang sudah ada (tanpa field baru).

/// Filter halaman pencarian (terpisah dari beranda Market).
final searchFilterProvider =
    NotifierProvider<MarketFilterNotifier, MarketFilter>(
  MarketFilterNotifier.new,
);

/// Hasil pencarian berhalaman (filter = [searchFilterProvider]).
final searchFeedProvider =
    AsyncNotifierProvider<MarketFeedNotifier, MarketFeedState>(
      () => MarketFeedNotifier(searchFilterProvider),
    );

final searchResultsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  return ref.watch(searchFeedProvider).whenData((s) => s.items);
});

/// Produk simpananku dari server (dimuat tiap halaman Favorit dibuka, maks. 100).
final favoritesLoadProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) async {
  final repo = ref.watch(marketRepositoryProvider);
  final meId = ref.read(currentUserIdProvider);
  final saved = ref.read(savedProductIdsProvider);
  final out = <Product>[];
  while (out.length < 100) {
    final page = await repo.fetchPage(
      ProductQuery(
        filter: const MarketFilter(onlySaved: true),
        offset: out.length,
        limit: 50,
        savedIds: saved,
        meId: meId,
      ),
    );
    out.addAll(page.items);
    if (!page.hasMore) break;
  }
  return out;
});

/// Produk yang disimpan pengguna (halaman Favorit). Produk yang sudah
/// terjual tetap tampil agar pengguna tahu barangnya tidak tersedia lagi.
/// Membatalkan simpanan langsung menghilangkan barisnya.
final favoriteProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final saved = ref.watch(savedProductIdsProvider);
  return ref
      .watch(favoritesLoadProvider)
      .whenData((list) => list.where((p) => saved.contains(p.id)).toList());
});

/// Barang milik satu penjual (tab Barang di profil).
final sellerProductsProvider = FutureProvider.autoDispose
    .family<List<Product>, String>((ref, username) async {
  final page = await ref
      .watch(marketRepositoryProvider)
      .fetchPage(ProductQuery(sellerUsername: username, limit: 50));
  return page.items;
});

/// Saran pencarian: judul produk & kategori yang cocok dengan [query].
List<String> searchSuggestions(String query, List<Product> products) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  final pool = <String>{
    for (final c in kProductCategories) c.toLowerCase(),
    for (final p in products) p.title.toLowerCase(),
  };
  final out = <String>[q];
  final starts = pool.where((s) => s != q && s.startsWith(q)).toList()
    ..sort((a, b) => a.length.compareTo(b.length));
  out.addAll(starts);
  if (out.length < 5) {
    final contains = pool
        .where((s) => s != q && !s.startsWith(q) && s.contains(q))
        .toList()
      ..sort((a, b) => a.length.compareTo(b.length));
    out.addAll(contains);
  }
  return out.take(5).toList();
}

/// Filter awal untuk halaman pencarian (diisi dari detail produk, lalu
/// dibaca & dikosongkan oleh MarketSearchPage). Tidak bergantung pada route.
class SearchSeed extends Notifier<MarketFilter?> {
  @override
  MarketFilter? build() => null;

  void set(MarketFilter? filter) => state = filter;
}

final searchSeedProvider =
    NotifierProvider<SearchSeed, MarketFilter?>(SearchSeed.new);

/// Riwayat pencarian (lokal, hanya di perangkat).
class RecentSearches extends Notifier<List<String>> {
  @override
  List<String> build() => const [];

  void add(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    state = [
      q,
      ...state.where((e) => e.toLowerCase() != q.toLowerCase()),
    ].take(8).toList();
  }

  void remove(String query) => state = state.where((e) => e != query).toList();

  void clear() => state = const [];
}

final recentSearchesProvider =
    NotifierProvider<RecentSearches, List<String>>(RecentSearches.new);
/// Hasil Market untuk pencarian global (tab Semua / Market di pencarian
/// postingan). Diambil dari server, maks. 20 barang.
final marketSearchProvider = FutureProvider.autoDispose
    .family<List<Product>, String>((ref, query) async {
  final q = query.trim();
  if (q.isEmpty) return const [];
  final page = await ref.watch(marketRepositoryProvider).fetchPage(
    ProductQuery(
      filter: MarketFilter(query: q),
      limit: 20,
      savedIds: ref.read(savedProductIdsProvider),
      meId: ref.read(currentUserIdProvider),
    ),
  );
  return page.items;
});

/// Barang tersedia terbaru yang diselipkan di feed Home (maks. 12, dari server).
final homeFeedProductsProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) async {
  ref.watch(currentUserIdProvider);
  final page = await ref.watch(marketRepositoryProvider).fetchPage(
    ProductQuery(
      filter: const MarketFilter(onlyAvailable: true),
      limit: 12,
      savedIds: ref.read(savedProductIdsProvider),
      meId: ref.read(currentUserIdProvider),
    ),
  );
  return page.items;
});
