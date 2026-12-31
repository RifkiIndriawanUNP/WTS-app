enum NotifType {
  comment,
  upvote,
  mention,
  message,
  offer,
  status,
  reminder,
  system,

  /// Laporan baru / hasil tindakan moderasi.
  report,
  appeal,
}

/// Kategori notifikasi: dipakai filter tab (Semua / Mention / Market).
enum NotifCategory { general, mention, market, moderation }

/// Tombol aksi yang tampil di bawah kartu notifikasi.
enum NotifAction { approve, view, depart }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.category,
    required this.title,
    required this.body,
    required this.createdAt,
    this.actorId,
    this.route,
    this.isRead = false,
    this.tag,
    this.actions = const [],
    this.recipientId,
    this.adminOnly = false,
  });

  final String id;
  final NotifType type;
  final NotifCategory category;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? actorId;

  /// Tujuan deep link, mis. `/chat/market/c1` atau `/market/product/p4`.
  final String? route;
  final bool isRead;

  /// Label kecil di bawah judul, mis. "Perlu tindakan".
  final String? tag;

  /// Tombol aksi (Setujui / Lihat / Berangkat). Kosong = tidak ada tombol.
  final List<NotifAction> actions;

  /// Id akun penerima. Null + [adminOnly] = untuk semua admin.
  final String? recipientId;

  /// Hanya tampil untuk akun admin (laporan baru, banding, dsb).
  final bool adminOnly;

  /// Boleh dilihat akun [meId] yang berperan admin ([isAdmin]).
  bool visibleTo(String meId, {required bool isAdmin}) =>
      adminOnly ? isAdmin : recipientId == meId;

  AppNotification copyWith({bool? isRead, bool clearActions = false}) =>
      AppNotification(
        id: id,
        type: type,
        category: category,
        title: title,
        body: body,
        createdAt: createdAt,
        actorId: actorId,
        route: route,
        isRead: isRead ?? this.isRead,
        tag: clearActions ? null : tag,
        actions: clearActions ? const [] : actions,
        recipientId: recipientId,
        adminOnly: adminOnly,
      );
}

/// Kontrak notifikasi. Nanti: tabel `notifications` + Realtime + FCM.
abstract class NotificationRepository {
  Stream<List<AppNotification>> watch();

  Future<void> markRead(String id);

  Future<void> markAllRead();

  /// Dipanggil setelah tombol aksi ditekan: tandai dibaca dan hapus tombol.
  Future<void> resolve(String id);

  /// Preferensi push dari server: kunci `chat`, `cod`, `post` (true/false).
  /// Kunci yang belum pernah disimpan tidak muncul (artinya aktif).
  Future<Map<String, bool>> loadPrefs();

  /// Simpan preferensi push (digabung dengan kunci lain yang sudah ada).
  Future<void> savePrefs(Map<String, bool> prefs);
}
