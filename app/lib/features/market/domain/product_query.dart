import 'package:wts/features/market/domain/product.dart';

/// Urutan daftar produk.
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

  /// "Harga pas": hanya barang yang tidak bisa nego.
  final bool onlyFixedPrice;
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
      onlySaved: onlySaved ?? this.onlySaved,
      onlyMine: onlyMine ?? this.onlyMine,
      sort: sort ?? this.sort,
    );
  }
}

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
    if (f.category != null && p.category != f.category) return false;
    if (f.type != null && p.listingType != f.type) return false;
    if (f.condition != null && p.condition != f.condition) return false;
    if (f.meetingPoint != null && p.meetingPoint != f.meetingPoint) {
      return false;
    }
    if (f.minPrice != null && p.price < f.minPrice!) return false;
    if (f.maxPrice != null && p.price > f.maxPrice!) return false;
    if (f.onlyAvailable && p.status != ProductStatus.available) return false;
    if (f.onlyNegotiable && !p.negotiable) return false;
    if (f.onlyFixedPrice && p.negotiable) return false;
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

/// Satu permintaan daftar produk (satu halaman). Dipakai [MarketRepository.fetchPage].
/// Repo Supabase menerjemahkannya jadi filter/urutan/range di server; repo palsu
/// memakai [applyMarketFilter].
class ProductQuery {
  const ProductQuery({
    this.filter = const MarketFilter(),
    this.sellerUsername,
    this.offset = 0,
    this.limit = 20,
    this.savedIds = const {},
    this.meId = '',
  });

  final MarketFilter filter;

  /// Hanya produk milik username ini (tab Barang di profil).
  final String? sellerUsername;
  final int offset;
  final int limit;

  /// Hanya dipakai repo palsu (di Supabase, simpanan dibaca dari server).
  final Set<String> savedIds;
  final String meId;

  ProductQuery nextPage(int loaded) => ProductQuery(
    filter: filter,
    sellerUsername: sellerUsername,
    offset: loaded,
    limit: limit,
    savedIds: savedIds,
    meId: meId,
  );
}

/// Satu halaman hasil. [hasMore] = masih ada halaman berikutnya.
class ProductPage {
  const ProductPage({required this.items, required this.hasMore});

  final List<Product> items;
  final bool hasMore;
}
