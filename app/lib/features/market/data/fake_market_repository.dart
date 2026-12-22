import 'package:wts/core/supabase/failure.dart';
import 'package:wts/core/utils/fake_store.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/auth/domain/user_profile.dart';
import 'package:wts/features/market/domain/market_repository.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/domain/product_query.dart';

/// Market palsu (memori). Barang contoh dari `lib/dummy/dummy_market.dart`:
/// penjualnya akun yang sama dengan Home & Profil. Status moderasi (bisu,
/// blokir) dibaca dari [DummyDirectory], jadi tindakan admin langsung
/// berlaku di sini.
class FakeMarketRepository implements MarketRepository {
  FakeMarketRepository({
    required String Function() meId,
    DummyDirectory? directory,
  }) : _meOf = meId,
       _dir = directory ?? DummyDirectory.instance {
    _items.addAll(_seed());
  }

  final String Function() _meOf;
  final DummyDirectory _dir;
  final List<Product> _items = [];
  final FakeStore _store = FakeStore();
  int _seq = 100;

  String get _meId => _meOf();

  /// Barang yang tampil (tanpa yang diturunkan moderator atau sudah kedaluwarsa).
  List<Product> _snapshot() {
    final now = DateTime.now();
    final list =
        _items
            .where((p) => !p.hidden && (p.isSold || p.expiresAt.isAfter(now)))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(list);
  }

  @override
  Stream<List<Product>> watchProducts() =>
      _store.watch(_snapshot, initialDelay: const Duration(milliseconds: 600));

  @override
  Future<ProductPage> fetchPage(ProductQuery q) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    var list = _snapshot();
    final seller = q.sellerUsername;
    if (seller != null) {
      final acc = _dir.byUsername(seller);
      list = [
        for (final p in list)
          if (acc != null && p.sellerId == acc.id) p,
      ];
    }
    final all = applyMarketFilter(
      list,
      q.filter,
      saved: q.savedIds,
      meId: q.meId,
    );
    final start = q.offset.clamp(0, all.length).toInt();
    final end = (q.offset + q.limit).clamp(0, all.length).toInt();
    return ProductPage(items: all.sublist(start, end), hasMore: end < all.length);
  }

  @override
  Future<Product?> fetchProduct(String id) async {
    final p = findById(id);
    return (p == null || p.hidden) ? null : p;
  }

  @override
  Future<Set<String>?> fetchSavedIds() async => null; // simpanan palsu: provider lokal

  @override
  Future<void> setSaved(String id, bool saved) async {}

  @override
  Product? findById(String id) {
    for (final p in _items) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<Product> createProduct(NewProductInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final muted = _dir.mutedUntilOf(_meId);
    if (muted != null) {
      throw const Failure(
        'muted',
        'Akunmu sedang dibisukan moderator, jadi belum bisa memposting barang.',
      );
    }
    final active = _items
        .where((p) => p.sellerId == _meId && p.status != ProductStatus.sold)
        .length;
    if (active >= 20) {
      throw const Failure('limit_reached', 'Maksimal 20 produk aktif.');
    }
    final now = DateTime.now();
    final count = input.photoBytesList.isNotEmpty
        ? input.photoBytesList.length
        : (input.imageUrls.isNotEmpty ? input.imageUrls.length : input.imageCount);
    final product = Product(
      id: 'm${_seq++}',
      title: input.title,
      description: input.description,
      price: input.price,
      listingType: input.listingType,
      condition: input.condition,
      category: input.category,
      meetingPoint: input.meetingPoint,
      sellerId: _meId,
      createdAt: now,
      expiresAt: now.add(const Duration(days: 30)),
      rentUnit: input.rentUnit,
      deposit: input.deposit,
      defectNote: input.defectNote,
      usageNote: input.usageNote,
      negotiable: input.negotiable,
      imageCount: count,
      imageUrls: input.imageUrls,
      photoBytesList: input.photoBytesList,
    );
    _items.add(product);
    _store.notify();
    return product;
  }

  Product _own(String id) {
    final p = findById(id);
    if (p == null) {
      throw const Failure('not_found', 'Produk tidak ditemukan.');
    }
    if (p.sellerId != _meId) {
      throw const Failure('forbidden', 'Kamu tidak punya akses.');
    }
    return p;
  }

  void _replace(Product next) {
    final i = _items.indexWhere((p) => p.id == next.id);
    if (i >= 0) _items[i] = next;
    _store.notify();
  }

  @override
  Future<void> extendProduct(String id) async {
    final p = _own(id);
    if (p.extensionCount >= 3) {
      throw const Failure('extension_limit', 'Perpanjangan maksimal 3 kali.');
    }
    _replace(
      p.copyWith(
        expiresAt: p.expiresAt.add(const Duration(days: 30)),
        extensionCount: p.extensionCount + 1,
      ),
    );
  }

  @override
  Future<void> deleteProduct(String id) async {
    _own(id);
    _items.removeWhere((p) => p.id == id);
    _store.notify();
  }

  @override
  Future<void> markSold(String id) => setStatus(id, ProductStatus.sold);

  /// Dipakai FakeMarketChatRepository (dipesan / terjual / tersedia lagi).
  Future<void> setStatus(String id, ProductStatus status) async {
    final p = findById(id);
    if (p == null) return;
    _replace(p.copyWith(status: status));
  }

  // ------------------------------------------------------------- moderasi

  /// Id akun penjual sebuah barang (untuk alat moderasi & laporan).
  String? sellerIdOf(String id) => findById(id)?.sellerId;

  /// Turunkan/pulihkan barang oleh moderator.
  void setModerationHidden(String id, {required bool hidden}) {
    final p = findById(id);
    if (p == null) return;
    _replace(p.copyWith(hidden: hidden));
  }

  /// Akun diblokir: semua barangnya disembunyikan.
  void hideAllProductsOf(String accountId) {
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].sellerId == accountId && !_items[i].hidden) {
        _items[i] = _items[i].copyWith(hidden: true);
      }
    }
    _store.notify();
  }

  // ----------------------------------------------------------------- seed

  List<Product> _seed() {
    final now = DateTime.now();
    final out = <Product>[];
    for (final d in kDummyProducts) {
      final seller = _dir.byUsername(d.seller);
      if (seller == null) continue;
      out.add(
        Product(
          id: d.id,
          title: d.title,
          description:
              d.description ??
              'Barang terawat dan siap COD di kampus. Silakan chat untuk info '
                  'lebih lanjut atau tawar harga.',
          price: d.price,
          listingType: d.type,
          condition: d.condition,
          category: d.category,
          meetingPoint: d.meetingPoint,
          sellerId: seller.id,
          createdAt: now.subtract(Duration(hours: d.ageHours)),
          expiresAt: now.add(Duration(days: 30, hours: -d.ageHours)),
          rentUnit: d.rentUnit,
          deposit: d.deposit,
          defectNote: d.defect,
          negotiable: d.negotiable,
          imageCount: d.imageUrls.isNotEmpty ? d.imageUrls.length : d.images,
          imageUrls: d.imageUrls,
          status: d.status,
          // Akun yang sudah diblokir: barangnya tidak tampil.
          hidden:
              d.hidden || _dir.statusOf(seller.id) == AccountStatus.banned,
        ),
      );
    }
    return out;
  }
}
