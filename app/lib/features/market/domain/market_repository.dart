import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/domain/product_query.dart';

/// Kontrak data Market. Implementasi palsu: data/fake_market_repository.dart.
/// Implementasi online: data/supabase_market_repository.dart (view
/// products_public + RPC create_product / extend_product / delete_product /
/// mark_sold).
abstract class MarketRepository {
  /// Produk yang sudah dimuat/diketahui repo (cache). Dipakai layar yang hanya
  /// butuh "yang sudah ada" (saran pencarian, kartu produk di chat). Daftar
  /// utama memakai [fetchPage].
  Stream<List<Product>> watchProducts();

  /// Cari di cache (sinkron). Untuk produk yang belum dimuat pakai [fetchProduct].
  Product? findById(String id);

  /// Satu halaman produk; filter, urutan, dan batas halaman diterapkan di server.
  Future<ProductPage> fetchPage(ProductQuery query);

  /// Satu produk dari server (null = tidak ada / tidak boleh dilihat).
  Future<Product?> fetchProduct(String id);

  /// Id produk yang kusimpan. null = repo tidak mengelola simpanan (repo palsu:
  /// simpanan ada di provider lokal).
  Future<Set<String>?> fetchSavedIds();

  /// Simpan / batal simpan produk (tabel saved_products).
  Future<void> setSaved(String id, bool saved);

  Future<Product> createProduct(NewProductInput input);

  Future<void> extendProduct(String id);

  Future<void> deleteProduct(String id);

  /// Dipakai chat market (dipesan / terjual / tersedia lagi) dan
  /// "terjual di luar WTS". Repo Supabase: hanya [ProductStatus.sold] (RPC
  /// mark_sold); status lain diatur server lewat penawaran. DIHAPUS di tahap 7
  /// saat chat market online.
  Future<void> setStatus(String id, ProductStatus status);
}
