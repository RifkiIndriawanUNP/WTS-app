import 'package:flutter_test/flutter_test.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/market/data/fake_market_repository.dart';
import 'package:wts/features/market/domain/product.dart';

void main() {
  setUp(DummyDirectory.reset);

  group('MarketRepository.markSold (terjual di luar WTS)', () {
    test('menandai produk sebagai terjual', () async {
      final repo = FakeMarketRepository(meId: () => 'u_preview');
      final items = await repo.watchProducts().first;
      final target = items.firstWhere((p) => p.status == ProductStatus.available);
      await repo.markSold(target.id);
      expect(repo.findById(target.id)?.status, ProductStatus.sold);
    });
  });
}
