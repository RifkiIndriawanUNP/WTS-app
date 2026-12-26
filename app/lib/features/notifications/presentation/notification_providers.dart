import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/supabase/supabase_providers.dart';
import 'package:wts/features/notifications/data/supabase_notification_repository.dart';
import 'package:wts/features/notifications/domain/app_notification.dart';

/// Online (Supabase). Preview memakai override berisi FakeNotificationRepository.
///
/// Dibangun ulang saat akun berganti supaya data akun lama tidak terbawa.
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => SupabaseNotificationRepository(
    ref.watch(supabaseProvider),
    meId: ref.watch(currentUserIdProvider),
  ),
);

final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(notificationRepositoryProvider).watch();
});

/// Jumlah notifikasi belum dibaca (badge tab Notif).
final unreadNotificationCountProvider = Provider<int>((ref) {
  final list = ref.watch(notificationsProvider).value ?? const [];
  return list.where((n) => !n.isRead).length;
});

/// Tab filter di layar Notifikasi. Memakai kategori asli ([NotifCategory]):
/// Semua / Mention / Market (sama seperti lib awal).
enum NotifTab {
  all('Semua'),
  mention('Mention'),
  market('Market'),

  /// Hanya muncul untuk admin: laporan baru, banding, dan tindakan moderasi.
  moderation('Moderasi');

  const NotifTab(this.label);
  final String label;

  bool matches(AppNotification n) {
    switch (this) {
      case NotifTab.all:
        return true;
      case NotifTab.mention:
        return n.category == NotifCategory.mention;
      case NotifTab.market:
        return n.category == NotifCategory.market;
      case NotifTab.moderation:
        return n.category == NotifCategory.moderation;
    }
  }
}

/// Jumlah belum dibaca per tab (angka di samping label tab).
final notifTabUnreadProvider = Provider.family<int, NotifTab>((ref, tab) {
  final list = ref.watch(notificationsProvider).value ?? const [];
  return list.where((n) => !n.isRead && tab.matches(n)).length;
});

/// Pengaturan notifikasi.
enum NotifSetting {
  allow,
  badge,
  sound,
  offers,
  codReminder,
  txStatus,
  newMessage,
  lockPreview,
  comments,
  campus,
}

/// Server hanya menyimpan 3 kunci push: `chat`, `cod`, `post`
/// (kolom `profiles.notif_prefs`). Pengaturan lain di layar (suara, lencana,
/// pratinjau layar kunci, info kampus) belum punya kolom, jadi hanya berlaku
/// selama aplikasi terbuka.
///
/// - chat = Izinkan && Pesan baru
/// - cod  = Izinkan && (Tawaran || Status transaksi || Pengingat COD)
/// - post = Izinkan && Komentar
Map<String, bool> notifPrefsFromSettings(Map<NotifSetting, bool> s) {
  bool on(NotifSetting k) => s[k] ?? true;
  final allow = on(NotifSetting.allow);
  return {
    'chat': allow && on(NotifSetting.newMessage),
    'cod': allow &&
        (on(NotifSetting.offers) ||
            on(NotifSetting.txStatus) ||
            on(NotifSetting.codReminder)),
    'post': allow && on(NotifSetting.comments),
  };
}

/// Kebalikannya: dari isi server ke pengaturan layar. Kunci yang tidak ada
/// berarti aktif. Kalau ketiganya mati, "Izinkan notifikasi" ikut mati.
Map<NotifSetting, bool> notifSettingsFromPrefs(Map<String, bool> prefs) {
  final chat = prefs['chat'] ?? true;
  final cod = prefs['cod'] ?? true;
  final post = prefs['post'] ?? true;
  return {
    for (final s in NotifSetting.values) s: true,
    NotifSetting.lockPreview: false,
    NotifSetting.allow: chat || cod || post,
    NotifSetting.newMessage: chat,
    NotifSetting.offers: cod,
    NotifSetting.txStatus: cod,
    NotifSetting.codReminder: cod,
    NotifSetting.comments: post,
  };
}

class NotificationSettingsNotifier extends Notifier<Map<NotifSetting, bool>> {
  @override
  Map<NotifSetting, bool> build() {
    final repo = ref.watch(notificationRepositoryProvider);
    _load(repo);
    return notifSettingsFromPrefs(const {});
  }

  Future<void> _load(NotificationRepository repo) async {
    try {
      final prefs = await repo.loadPrefs();
      if (!ref.mounted) return;
      // Hanya 3 kunci server yang ditimpa; pengaturan lokal lain dibiarkan.
      final fromServer = notifSettingsFromPrefs(prefs);
      state = {
        ...state,
        for (final k in const [
          NotifSetting.allow,
          NotifSetting.newMessage,
          NotifSetting.offers,
          NotifSetting.txStatus,
          NotifSetting.codReminder,
          NotifSetting.comments,
        ])
          k: fromServer[k] ?? true,
      };
    } catch (_) {
      // Gagal memuat: pakai bawaan (semua aktif).
    }
  }

  /// Ubah satu pengaturan, lalu simpan ke server. Kalau gagal menyimpan,
  /// nilai dikembalikan seperti semula dan error dilempar ke pemanggil.
  Future<void> set(NotifSetting key, bool value) async {
    final before = state;
    final next = {...state, key: value};
    state = next;
    final old = notifPrefsFromSettings(before);
    final now = notifPrefsFromSettings(next);
    if (_same(old, now)) return;
    try {
      await ref.read(notificationRepositoryProvider).savePrefs(now);
    } catch (_) {
      if (ref.mounted) state = before;
      rethrow;
    }
  }

  bool _same(Map<String, bool> a, Map<String, bool> b) =>
      a.keys.every((k) => a[k] == b[k]);
}

/// Dimuat dari dan disimpan ke `profiles.notif_prefs` (lihat atas).
final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, Map<NotifSetting, bool>>(
  NotificationSettingsNotifier.new,
);
