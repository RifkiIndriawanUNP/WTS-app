import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/auth/presentation/providers/auth_providers.dart';
import 'package:wts/features/market/data/fake_market_repository.dart';
import 'package:wts/features/market/domain/market_repository.dart';
import 'package:wts/features/market/domain/product.dart';

/// Sementara memakai repository palsu. Nanti diganti implementasi Supabase.
///
/// Repo dibuat sekali (tidak bergantung akun) supaya barang, status terjual,
/// dan takedown moderator tetap ada saat berganti akun; akun yang aktif dibaca
/// lewat closure.
final marketRepositoryProvider = Provider<MarketRepository>(
  (ref) => FakeMarketRepository(
    meId: () => ref.read(authControllerProvider).user?.id ?? '',
  ),
);

final productsProvider = StreamProvider<List<Product>>((ref) {
  // Dibaca ulang saat akun berganti (mis. daftar "milikku").
  ref.watch(currentUserIdProvider);
  return ref.watch(marketRepositoryProvider).watchProducts();
});

final productByIdProvider =
    Provider.family<AsyncValue<Product?>, String>((ref, id) {
  return ref.watch(productsProvider).whenData(
        (list) => list.where((p) => p.id == id).firstOrNull,
      );
});

enum MarketSort { newest, priceAsc, priceDesc, endingSoon }

extension MarketSortLabel on MarketSort {
  String get label {
    switch (this) {
      case MarketSort.newest:
        return 'Terbaru';
      case MarketSort.priceAsc:
        return 'Harga terendah';
      case MarketSort.priceDesc:
        return 'Harga tertinggi';
      case MarketSort.endingSoon:
        return 'Segera berakhir';
    }
  }
}

const _unset = Object();

class MarketFilter {
  const MarketFilter({
    this.query = '',
    this.category,
    this.type,
    this.condition,
    this.meetingPoint,
    this.minPrice,
    this.maxPrice,
    this.onlyAvailable = false,
    this.onlyNegotiable = false,
    this.onlyFixedPrice = false,
    this.onlyFree = false,
    this.handover,
    this.onlySaved = false,
    this.onlyMine = false,
    this.sort = MarketSort.newest,
  });

  final String query;
  final String? category;
  final ListingType? type;
  final ItemCondition? condition;
  final String? meetingPoint;
  final int? minPrice;
  final int? maxPrice;
  final bool onlyAvailable;
  final bool onlyNegotiable;

  /// "Harga pas": hanya barang yang tidak bisa ditawar.
  final bool onlyFixedPrice;

  /// "Gratis": barang yang dibagikan (harga 0).
  final bool onlyFree;

  /// Serah terima: 'COD kampus' atau 'Barang besar' (null = semua).
  final String? handover;
  final bool onlySaved;
  final bool onlyMine;
  final MarketSort sort;

  /// Jumlah filter lanjutan yang aktif (untuk badge tombol filter).
  int get advancedCount =>
      (type != null ? 1 : 0) +
      (condition != null ? 1 : 0) +
      (meetingPoint != null ? 1 : 0) +
      (minPrice != null ? 1 : 0) +
      (maxPrice != null ? 1 : 0) +
      (onlyAvailable ? 1 : 0) +
      (onlyNegotiable ? 1 : 0) +
      (onlyFixedPrice ? 1 : 0) +
      (onlyFree ? 1 : 0) +
      (handover != null ? 1 : 0) +
      (sort != MarketSort.newest ? 1 : 0);

  /// Jumlah semua filter aktif (untuk badge tombol filter).
  int get activeCount =>
      advancedCount +
      (category != null ? 1 : 0) +
      (onlySaved ? 1 : 0) +
      (onlyMine ? 1 : 0);

  MarketFilter copyWith({
    String? query,
    Object? category = _unset,
    Object? type = _unset,
    Object? condition = _unset,
    Object? meetingPoint = _unset,
    Object? minPrice = _unset,
    Object? maxPrice = _unset,
    bool? onlyAvailable,
    bool? onlyNegotiable,
    bool? onlyFixedPrice,
    bool? onlyFree,
    Object? handover = _unset,
    bool? onlySaved,
    bool? onlyMine,
    MarketSort? sort,
  }) {
    return MarketFilter(
      query: query ?? this.query,
      category: identical(category, _unset)
          ? this.category
          : category as String?,
      type: identical(type, _unset) ? this.type : type as ListingType?,
      condition: identical(condition, _unset)
          ? this.condition
          : condition as ItemCondition?,
      meetingPoint: identical(meetingPoint, _unset)
          ? this.meetingPoint
          : meetingPoint as String?,
      minPrice:
          identical(minPrice, _unset) ? this.minPrice : minPrice as int?,
      maxPrice:
          identical(maxPrice, _unset) ? this.maxPrice : maxPrice as int?,
      onlyAvailable: onlyAvailable ?? this.onlyAvailable,
      onlyNegotiable: onlyNegotiable ?? this.onlyNegotiable,
      onlyFixedPrice: onlyFixedPrice ?? this.onlyFixedPrice,
      onlyFree: onlyFree ?? this.onlyFree,
      handover:
          identical(handover, _unset) ? this.handover : handover as String?,
      onlySaved: onlySaved ?? this.onlySaved,
      onlyMine: onlyMine ?? this.onlyMine,
      sort: sort ?? this.sort,
    );
  }
}

class MarketFilterNotifier extends Notifier<MarketFilter> {
  @override
  MarketFilter build() => const MarketFilter();

  void setQuery(String query) => state = state.copyWith(query: query);

  void setCategory(String? category) =>
      state = state.copyWith(category: category);

  void toggleSaved() => state = state.copyWith(onlySaved: !state.onlySaved);

  void toggleMine() => state = state.copyWith(onlyMine: !state.onlyMine);

  void setType(ListingType? type) =>
      state = state.copyWith(type: type, onlyFree: false);

  /// Tab jenis di hasil pencarian: 0 Semua, 1 Dijual, 2 Disewakan, 3 Gratis.
  void setKind(int kind) {
    switch (kind) {
      case 1:
        state = state.copyWith(type: ListingType.sell, onlyFree: false);
      case 2:
        state = state.copyWith(type: ListingType.rent, onlyFree: false);
      case 3:
        state = state.copyWith(type: null, onlyFree: true);
      default:
        state = state.copyWith(type: null, onlyFree: false);
    }
  }

  void setSort(MarketSort sort) => state = state.copyWith(sort: sort);

  void replace(MarketFilter next) => state = next;
}

final marketFilterProvider =
    NotifierProvider<MarketFilterNotifier, MarketFilter>(
  MarketFilterNotifier.new,
);

/// Produk yang disimpan (lokal). Nanti terhubung ke tabel saved_products
/// lewat fitur `saved` milik anggota tim lain.
class SavedProductIds extends Notifier<Set<String>> {
  /// Favorit awal tiap akun diambil dari data contoh terpusat.
  @override
  Set<String> build() {
    final profile = ref.watch(currentProfileProvider);
    final ids = kDummyFavorites[profile?.username] ?? const <String>[];
    return {...ids};
  }

  void toggle(String id) {
    final next = {...state};
    if (!next.remove(id)) next.add(id);
    state = next;
  }

  void remove(String id) {
    if (!state.contains(id)) return;
    state = {...state}..remove(id);
  }
}

final savedProductIdsProvider =
    NotifierProvider<SavedProductIds, Set<String>>(SavedProductIds.new);

List<Product> applyMarketFilter(
  List<Product> input,
  MarketFilter f, {
  required Set<String> saved,
  required String meId,
}) {
  final q = f.query.toLowerCase();
  final out = input.where((p) {
    if (f.onlyMine && p.sellerId != meId) return false;
    if (f.onlySaved && !saved.contains(p.id)) return false;
    if (q.isNotEmpty &&
        !'${p.title} ${p.description} ${p.category}'
            .toLowerCase()
            .contains(q)) {
      return false;
    }
    if (f.category != null && p.categoryLabel != f.category) return false;
    if (f.type != null && p.listingType != f.type) return false;
    if (f.type == ListingType.sell && p.isFree) return false;
    if (f.onlyFree && !p.isFree) return false;
    if (f.onlyFixedPrice && p.negotiable) return false;
    if (f.handover == 'COD kampus' && p.meetingPoint == 'Luar Kampus') {
      return false;
    }
    if (f.handover == 'Barang besar' && p.meetingPoint != 'Luar Kampus') {
      return false;
    }
    if (f.condition != null && p.condition != f.condition) return false;
    if (f.meetingPoint != null && p.meetingPoint != f.meetingPoint) {
      return false;
    }
    if (f.minPrice != null && p.price < f.minPrice!) return false;
    if (f.maxPrice != null && p.price > f.maxPrice!) return false;
    if (f.onlyAvailable && p.status != ProductStatus.available) return false;
    if (f.onlyNegotiable && !p.negotiable) return false;
    return true;
  }).toList();

  switch (f.sort) {
    case MarketSort.newest:
      out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    case MarketSort.priceAsc:
      out.sort((a, b) => a.price.compareTo(b.price));
    case MarketSort.priceDesc:
      out.sort((a, b) => b.price.compareTo(a.price));
    case MarketSort.endingSoon:
      out.sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
  }
  return out;
}

final visibleProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final filter = ref.watch(marketFilterProvider);
  final saved = ref.watch(savedProductIdsProvider);
  final meId = ref.watch(currentUserProvider).id;
  return ref.watch(productsProvider).whenData(
        (list) => applyMarketFilter(list, filter, saved: saved, meId: meId),
      );
});

// ------------------------------------------------------------ Tambahan UI
// Semua di bawah ini hanya turunan dari data yang sudah ada (tanpa field baru).

/// Filter halaman pencarian (terpisah dari beranda Market).
final searchFilterProvider =
    NotifierProvider<MarketFilterNotifier, MarketFilter>(
  MarketFilterNotifier.new,
);

final searchResultsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final filter = ref.watch(searchFilterProvider);
  final saved = ref.watch(savedProductIdsProvider);
  final meId = ref.watch(currentUserProvider).id;
  return ref.watch(productsProvider).whenData(
        (list) => applyMarketFilter(list, filter, saved: saved, meId: meId),
      );
});

/// Produk yang disimpan pengguna (halaman Favorit). Produk yang sudah
/// terjual tetap tampil agar pengguna tahu barangnya tidak tersedia lagi.
final favoriteProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final saved = ref.watch(savedProductIdsProvider);
  return ref.watch(productsProvider).whenData(
        (list) => list.where((p) => saved.contains(p.id)).toList(),
      );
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