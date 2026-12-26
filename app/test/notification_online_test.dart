import 'package:flutter_test/flutter_test.dart';
import 'package:wts/features/notifications/data/supabase_notification_repository.dart';
import 'package:wts/features/notifications/data/fake_notification_repository.dart';
import 'package:wts/features/notifications/domain/app_notification.dart';
import 'package:wts/features/notifications/presentation/notification_providers.dart';

Map<String, dynamic> row(String type, [Map<String, dynamic>? payload]) => {
  'id': 'n1',
  'user_id': 'u1',
  'type': type,
  'payload': payload ?? <String, dynamic>{},
  'is_read': false,
  'created_at': '2026-12-21T05:00:00Z',
};

void main() {
  group('preferensi push', () {
    test('bawaan: semua aktif', () {
      final s = notifSettingsFromPrefs(const {});
      expect(notifPrefsFromSettings(s), {'chat': true, 'cod': true, 'post': true});
      expect(s[NotifSetting.allow], isTrue);
    });

    test('mematikan Pesan baru hanya mematikan kunci chat', () {
      final s = {...notifSettingsFromPrefs(const {}), NotifSetting.newMessage: false};
      expect(notifPrefsFromSettings(s), {'chat': false, 'cod': true, 'post': true});
    });

    test('cod baru mati kalau ketiga sub-pengaturan mati', () {
      var s = notifSettingsFromPrefs(const {});
      s = {...s, NotifSetting.offers: false, NotifSetting.txStatus: false};
      expect(notifPrefsFromSettings(s)['cod'], isTrue);
      s = {...s, NotifSetting.codReminder: false};
      expect(notifPrefsFromSettings(s)['cod'], isFalse);
    });

    test('Izinkan notifikasi mati = semua kunci mati', () {
      final s = {...notifSettingsFromPrefs(const {}), NotifSetting.allow: false};
      expect(notifPrefsFromSettings(s), {'chat': false, 'cod': false, 'post': false});
    });

    test('dari server: kunci false mematikan pengaturan terkait', () {
      final s = notifSettingsFromPrefs({'chat': false, 'post': true});
      expect(s[NotifSetting.newMessage], isFalse);
      expect(s[NotifSetting.offers], isTrue);
      expect(s[NotifSetting.allow], isTrue);
      expect(
        notifSettingsFromPrefs({'chat': false, 'cod': false, 'post': false})[NotifSetting.allow],
        isFalse,
      );
    });

    test('repository palsu menyimpan dan memuat preferensi', () async {
      final repo = FakeNotificationRepository(meId: () => 'x', isAdmin: () => false);
      expect(await repo.loadPrefs(), isEmpty);
      await repo.savePrefs({'chat': false});
      expect(await repo.loadPrefs(), {'chat': false});
    });
  });

  group('notificationFromRow', () {
    test('komentar membuka postingan', () {
      final n = notificationFromRow(row('comment', {'post_id': 'p1'}))!;
      expect(n.type, NotifType.comment);
      expect(n.route, '/home/post/p1');
      expect(n.isRead, isFalse);
      expect(n.recipientId, 'u1');
    });

    test('pesan DM dan pesan market punya rute berbeda', () {
      final dm = notificationFromRow(
        row('message', {'chat_type': 'dm', 'chat_id': 'c1'}),
      )!;
      final mk = notificationFromRow(
        row('message', {'chat_type': 'market', 'chat_id': 'c2'}),
      )!;
      expect(dm.route, '/chat/dm/c1');
      expect(mk.route, '/chat/market/c2');
      expect(mk.category, NotifCategory.market);
    });

    test('tawaran harga memuat nominal dan tombol Lihat', () {
      final n = notificationFromRow(
        row('market_offer', {'chat_id': 'c1', 'price': 50000}),
      )!;
      expect(n.type, NotifType.offer);
      expect(n.body, contains('50.000'));
      expect(n.actions, [NotifAction.view]);
      expect(n.route, '/chat/market/c1');
    });

    test('moderasi untuk pemilik konten memakai kategori umum', () {
      final n = notificationFromRow(
        row('moderation', {'action': 'warn', 'reason': 'spam'}),
      )!;
      expect(n.category, NotifCategory.general);
      expect(n.body, 'spam');
    });

    test('laporan baru untuk staf membuka antrean moderasi', () {
      final n = notificationFromRow(row('report_new', {'report_id': 'r1'}))!;
      expect(n.route, '/moderation');
      expect(n.type, NotifType.report);
    });

    test('tipe tidak dikenal tetap tampil sebagai notifikasi umum', () {
      final n = notificationFromRow(row('tipe_baru'))!;
      expect(n.type, NotifType.system);
      expect(n.title, isNotEmpty);
    });

    test('baris rusak dilewati', () {
      expect(notificationFromRow({'type': 'comment'}), isNull);
      expect(
        notificationFromRow({'id': 'x', 'type': 'comment', 'created_at': 'rusak'}),
        isNull,
      );
    });
  });
}
