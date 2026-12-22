import 'package:flutter_test/flutter_test.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/chat/data/fake_dm_repository.dart';
import 'package:wts/shared/models/app_user.dart';

void main() {
  group('AppUserRegistry.remember', () {
    test('pengguna yang diingat bisa dicari lewat id dan username', () {
      const u = AppUser(id: 'uuid-1', name: 'budi_x', username: 'budi_x');
      AppUserRegistry.remember(u);
      expect(userById('uuid-1').username, 'budi_x');
      expect(userByUsername('budi_x')?.id, 'uuid-1');
      expect(AppUserRegistry.all().any((x) => x.id == 'uuid-1'), isTrue);
    });

    test('id tak dikenal tetap memberi pengguna cadangan', () {
      expect(userById('tidak-ada').name, 'Pengguna');
      expect(userByUsername('tidak_ada_sama_sekali'), isNull);
    });
  });

  group('FakeDmRepository (kontrak baru)', () {
    final dir = DummyDirectory.instance;
    final me = dir.byUsername(kPreviewUsernameForTest)!.id;

    test('findUserId menemukan username yang ada saja', () async {
      final repo = FakeDmRepository(meId: me);
      expect(await repo.findUserId(kPreviewUsernameForTest), me);
      expect(await repo.findUserId('tidak_ada_sama_sekali'), isNull);
    });

    test('searchUsers menyaring username dan tidak memuat diri sendiri', () async {
      final repo = FakeDmRepository(meId: me);
      final all = await repo.searchUsers('');
      expect(all.any((u) => u.id == me), isFalse);
      final hit = await repo.searchUsers(all.first.username.substring(0, 3));
      expect(hit.any((u) => u.id == all.first.id), isTrue);
    });

    test('privasi DM bisa dimuat dan disimpan', () async {
      final repo = FakeDmRepository(meId: me);
      expect(await repo.loadDmEnabled(), isTrue);
      await repo.setDmEnabled(false);
      expect(await repo.loadDmEnabled(), isFalse);
    });
  });
}

const kPreviewUsernameForTest = 'preview_user';
