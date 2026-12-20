import 'package:flutter_test/flutter_test.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/market/data/fake_market_repository.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/domain/product_query.dart';

void main() {
  setUp(DummyDirectory.reset);

  FakeMarketRepository repo() => FakeMarketRepository(meId: () => 'u_preview');

  group('Daftar Market berhalaman', () {
    test('halaman 1 berisi sesuai batas dan masih ada halaman berikutnya', () async {
      final page = await repo().fetchPage(const ProductQuery(limit: 5));
      expect(page.items.length, 5);
      expect(page.hasMore, isTrue);
    });

    test('halaman berikutnya tidak mengulang halaman sebelumnya', () async {
      final r = repo();
      final p1 = await r.fetchPage(const ProductQuery(limit: 5));
      final p2 = await r.fetchPage(const ProductQuery(limit: 5, offset: 5));
      final ids1 = p1.items.map((p) => p.id).toSet();
      expect(p2.items.any((p) => ids1.contains(p.id)), isFalse);
    });

    test('semua halaman bersama = seluruh produk yang tampil', () async {
      final r = repo();
      final all = await r.watchProducts().first;
      var offset = 0;
      final seen = <String>[];
      while (true) {
        final page = await r.fetchPage(ProductQuery(limit: 7, offset: offset));
        seen.addAll(page.items.map((p) => p.id));
        offset += page.items.length;
        if (!page.hasMore) break;
      }
      expect(seen.length, all.length);
      expect(seen.toSet().length, seen.length);
    });

    test('filter jenis diterapkan', () async {
      final page = await repo().fetchPage(
        const ProductQuery(filter: MarketFilter(type: ListingType.rent), limit: 50),
      );
      expect(page.items, isNotEmpty);
      expect(page.items.every((p) => p.listingType == ListingType.rent), isTrue);
    });

    test('fetchProduct: produk disembunyikan moderator tidak ditemukan', () async {
      final r = repo();
      expect(await r.fetchProduct('m7'), isNull);
      expect(await r.fetchProduct('m1'), isNotNull);
    });
  });

  group('Produk gratis', () {
    test('label harga gratis', () {
      final p = Product(
        id: 'x',
        title: 'Kardus',
        description: 'Ambil saja',
        price: 0,
        listingType: ListingType.free,
        condition: ItemCondition.used,
        category: 'Lainnya',
        meetingPoint: 'Kantin',
        sellerId: 's',
        createdAt: DateTime(2026),
        expiresAt: DateTime(2027),
      );
      expect(p.isFree, isTrue);
      expect(p.priceLabel, 'Gratis');
    });

    test('kategori dan titik temu mengikuti database', () {
      expect(kProductCategories, contains('ATK'));
      expect(kProductCategories, contains('Jasa'));
      expect(kMeetingPoints, contains('Dekat Pos Satpam'));
      expect(kMeetingPoints.length, 5);
    });
  });
}
