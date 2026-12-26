import 'package:flutter_test/flutter_test.dart';
import 'package:wts/features/profile/data/fake_block_repository.dart';
import 'package:wts/features/profile/data/supabase_block_repository.dart';

void main() {
  group('FakeBlockRepository', () {
    test('blokir lalu buka blokir', () async {
      final repo = FakeBlockRepository();
      expect(await repo.fetchBlocked(), isEmpty);
      await repo.block('budi');
      await repo.block('budi'); // dobel tidak menggandakan
      await repo.block('sari');
      final list = await repo.fetchBlocked();
      expect([for (final b in list) b.username], ['sari', 'budi']);
      await repo.unblock('budi');
      expect([for (final b in await repo.fetchBlocked()) b.username], ['sari']);
    });
  });

  group('blockedUsersFromRows', () {
    test('urutan mengikuti baris blocks, profil hilang dilewati', () {
      final list = blockedUsersFromRows(
        [
          {'blocked_id': 'b', 'created_at': '2026-12-02T00:00:00Z'},
          {'blocked_id': 'x', 'created_at': '2026-12-01T00:00:00Z'},
          {'blocked_id': 'a', 'created_at': '2026-11-30T00:00:00Z'},
        ],
        [
          {'id': 'a', 'username': 'ani', 'avatar_path': null},
          {'id': 'b', 'username': 'budi', 'avatar_path': 'p/a.jpg'},
        ],
      );
      expect([for (final b in list) b.username], ['budi', 'ani']);
      expect(list.first.avatarPath, 'p/a.jpg');
      expect(list.first.blockedAt, isNotNull);
    });
  });
}
