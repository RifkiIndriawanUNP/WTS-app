import 'package:flutter_test/flutter_test.dart';
import 'package:wts/core/router/auth_guard.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/auth/presentation/providers/auth_providers.dart';
import 'package:wts/features/market/data/fake_market_repository.dart';
import 'package:wts/features/notifications/data/fake_notification_repository.dart';
import 'package:wts/features/notifications/domain/app_notification.dart';

void main() {
  setUp(DummyDirectory.reset);

  group('Data contoh terpusat (Home, Market, Chat, Notifikasi)', () {
    test('penjual, peserta chat, dan penerima notifikasi adalah akun nyata', () {
      final dir = DummyDirectory.instance;
      for (final p in kDummyProducts) {
        expect(dir.byUsername(p.seller), isNotNull, reason: p.id);
      }
      for (final t in kDummyDmThreads) {
        expect(dir.byUsername(t.requester), isNotNull, reason: t.id);
        expect(dir.byUsername(t.other), isNotNull, reason: t.id);
      }
      final ids = kDummyProducts.map((p) => p.id).toSet();
      for (final c in kDummyMarketChats) {
        expect(dir.byUsername(c.buyer), isNotNull, reason: c.id);
        expect(dir.byUsername(c.seller), isNotNull, reason: c.id);
        expect(ids, contains(c.productId), reason: c.id);
      }
      for (final n in kDummyNotifications) {
        if (!n.adminOnly) {
          expect(dir.byUsername(n.to), isNotNull, reason: n.id);
        }
      }
    });

    test('akun yang punya postingan di Home juga punya barang di Market', () {
      final authors = kDummyPosts
          .where((p) => !p.anonymous)
          .map((p) => p.author)
          .toSet();
      final sellers = kDummyProducts.map((p) => p.seller).toSet();
      for (final name in ['nadia_putri', 'rian_pratama', 'fajar_k']) {
        expect(authors, contains(name));
        expect(sellers, contains(name));
      }
    });

    test('barang m7 (dilaporkan penipuan) tersembunyi dari Market', () async {
      final repo = FakeMarketRepository(meId: () => 'u_preview');
      final list = await repo.watchProducts().first;
      expect(list.any((p) => p.id == 'm7'), isFalse);
      expect(repo.findById('m7')?.hidden, isTrue);
      repo.setModerationHidden('m7', hidden: false);
      expect((await repo.watchProducts().first).any((p) => p.id == 'm7'), isTrue);
    });

    test('takedown barang oleh moderator menghilangkannya dari Market', () async {
      final repo = FakeMarketRepository(meId: () => 'u_preview');
      repo.setModerationHidden('m4', hidden: true);
      expect((await repo.watchProducts().first).any((p) => p.id == 'm4'), isFalse);
    });
  });

  group('Notifikasi khusus admin', () {
    test('laporan hanya terlihat oleh admin', () async {
      final dir = DummyDirectory.instance;
      final adminId = dir.byUsername('admin')!.id;
      final userId = dir.byUsername('preview_user')!.id;
      var me = adminId;
      var isAdmin = true;
      final repo = FakeNotificationRepository(
        meId: () => me,
        isAdmin: () => isAdmin,
      );
      final forAdmin = await repo.watch().first;
      expect(forAdmin.any((n) => n.adminOnly), isTrue);

      me = userId;
      isAdmin = false;
      final forUser = await repo.watch().first;
      expect(forUser.any((n) => n.adminOnly), isFalse);
      expect(forUser.every((n) => n.recipientId == userId), isTrue);
    });

    test('laporan baru memunculkan notifikasi admin', () async {
      final repo = FakeNotificationRepository(
        meId: () => DummyDirectory.instance.byUsername('admin')!.id,
        isAdmin: () => true,
      );
      final before = (await repo.watch().first).length;
      repo.addForAdmins(
        type: NotifType.report,
        title: 'Laporan baru',
        body: 'uji',
      );
      final after = await repo.watch().first;
      expect(after.length, before + 1);
      expect(after.first.category, NotifCategory.moderation);
    });
  });

  group('Penjaga login router', () {
    test('belum masuk -> ke login; sesi belum diketahui -> dibiarkan', () {
      const out = AuthState(status: AuthStatus.signedOut);
      expect(authRedirectFor(out, '/market'), '/login');
      expect(authRedirectFor(out, '/chat/dm/d1'), '/login');
      expect(authRedirectFor(out, '/login'), isNull);
      expect(authRedirectFor(const AuthState(), '/market'), isNull);
    });
  });
}
