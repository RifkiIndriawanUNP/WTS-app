import '../features/notifications/domain/app_notification.dart';

/// Notifikasi contoh. [to] = username penerima; [adminOnly] = hanya tampil
/// untuk akun admin (laporan baru, banding, pemberitahuan moderasi). Rute
/// merujuk barang (`m..`), chat (`c..`), postingan (`p..`), dan kasus
/// moderasi (`jenis:id`) yang ada di data contoh lain.
class DummyNotif {
  const DummyNotif({
    required this.id,
    required this.type,
    required this.category,
    required this.title,
    required this.body,
    required this.ago,
    this.to,
    this.adminOnly = false,
    this.actor,
    this.route,
    this.read = false,
    this.tag,
    this.actions = const [],
  });

  final String id;
  final String? to;
  final bool adminOnly;
  final NotifType type;
  final NotifCategory category;
  final String title;
  final String body;
  final Duration ago;

  /// Username pelaku (untuk avatar), bila ada.
  final String? actor;
  final String? route;
  final bool read;
  final String? tag;
  final List<NotifAction> actions;
}

const List<DummyNotif> kDummyNotifications = [
  // ---- preview_user ---------------------------------------------------------
  DummyNotif(
    id: 'n1', to: 'preview_user', type: NotifType.offer, category: NotifCategory.market,
    title: 'Nadia Putri mengubah kesepakatan',
    body: 'Rp160.000 untuk Kalkulator Casio fx-991ID Plus - Perpustakaan',
    ago: Duration(minutes: 2), actor: 'nadia_putri', route: '/chat/market/c1',
    tag: 'Perlu tindakan', actions: [NotifAction.approve, NotifAction.view],
  ),
  DummyNotif(
    id: 'n2', to: 'preview_user', type: NotifType.reminder, category: NotifCategory.market,
    title: 'Ketemu Budi 1 jam lagi',
    body: 'Paket ESP32 Starter Kit - Perpustakaan kampus. Tombol Berangkat sudah aktif.',
    ago: Duration(minutes: 40), actor: 'budi_santoso', route: '/chat/market/c2',
    actions: [NotifAction.depart],
  ),
  DummyNotif(
    id: 'n3', to: 'preview_user', type: NotifType.comment, category: NotifCategory.general,
    title: 'Komentar baru di postinganmu',
    body: 'Ada yang mau bentuk tim lomba debat antar kampus?',
    ago: Duration(minutes: 70), route: '/home/post/p15',
  ),
  DummyNotif(
    id: 'n4', to: 'preview_user', type: NotifType.upvote, category: NotifCategory.general,
    title: 'Kalkulator Casio di-love 12 orang',
    body: 'Barangmu mulai diminati. Cek penawaran yang masuk.',
    ago: Duration(days: 1, hours: 1), route: '/market/product/m4', read: true,
  ),
  DummyNotif(
    id: 'n5', to: 'preview_user', type: NotifType.system, category: NotifCategory.general,
    title: 'Email kampus terverifikasi',
    body: 'Kamu sekarang bisa memposting barang dan mengajukan kesepakatan.',
    ago: Duration(days: 1, hours: 2), read: true,
  ),
  DummyNotif(
    id: 'n6', to: 'preview_user', type: NotifType.status, category: NotifCategory.market,
    title: 'Budi Santoso menyetujui harga',
    body: 'Rp130.000 untuk Paket ESP32 Starter Kit',
    ago: Duration(days: 1, hours: 3), actor: 'budi_santoso', route: '/chat/market/c2', read: true,
  ),
  DummyNotif(
    id: 'n7', to: 'preview_user', type: NotifType.mention, category: NotifCategory.mention,
    title: '@komentator_x menyebutmu',
    body: 'menyebutmu di sebuah komentar',
    ago: Duration(days: 2), actor: 'komentator_x', route: '/home/post/p11',
  ),
  DummyNotif(
    id: 'n8', to: 'preview_user', type: NotifType.reminder, category: NotifCategory.market,
    title: 'Pengingat masa tayang',
    body: 'Produk "Almamater Nusa Putra Ukuran M" akan hilang 3 hari lagi. Perpanjang sekarang.',
    ago: Duration(days: 3), route: '/market/product/m8', read: true,
  ),
  // ---- akun lain ------------------------------------------------------------
  DummyNotif(
    id: 'n10', to: 'nadia_putri', type: NotifType.status, category: NotifCategory.market,
    title: 'Preview User belum menjawab tawaranmu',
    body: 'Tawaran Rp160.000 untuk Kalkulator Casio berlaku 22 jam lagi.',
    ago: Duration(hours: 2), actor: 'preview_user', route: '/chat/market/c1',
  ),
  DummyNotif(
    id: 'n11', to: 'nadia_putri', type: NotifType.comment, category: NotifCategory.general,
    title: 'Komentar baru di kuesionermu',
    body: 'Mohon bantuan isi kuesioner skripsi',
    ago: Duration(hours: 1), route: '/home/post/p3',
  ),
  DummyNotif(
    id: 'n12', to: 'rian_pratama', type: NotifType.message, category: NotifCategory.market,
    title: 'Maya Lestari',
    body: 'Bukunya masih segel, kak?',
    ago: Duration(hours: 5), actor: 'maya_lestari', route: '/chat/market/c3',
  ),
  DummyNotif(
    id: 'n13', to: 'rian_pratama', type: NotifType.comment, category: NotifCategory.general,
    title: 'Komentar baru di postingan anonimmu',
    body: 'Rekomendasi materi & kisi-kisi UTS Kalkulus Lanjut Pak Bambang?',
    ago: Duration(minutes: 30), route: '/home/post/p2',
  ),
  DummyNotif(
    id: 'n14', to: 'fajar_k', type: NotifType.offer, category: NotifCategory.market,
    title: 'Ilham Ramadhan mengirim tawaran',
    body: 'Rp4.000.000 untuk Laptop ASUS Vivobook 14 Ryzen 5',
    ago: Duration(hours: 1), actor: 'ilham_r', route: '/chat/market/c4',
    tag: 'Perlu tindakan', actions: [NotifAction.approve, NotifAction.view],
  ),
  DummyNotif(
    id: 'n15', to: 'budi_santoso', type: NotifType.reminder, category: NotifCategory.market,
    title: 'Ketemu Preview User 1 jam lagi',
    body: 'Paket ESP32 Starter Kit - Perpustakaan kampus.',
    ago: Duration(minutes: 40), actor: 'preview_user', route: '/chat/market/c2',
    actions: [NotifAction.depart],
  ),
  DummyNotif(
    id: 'n16', to: 'maya_lestari', type: NotifType.status, category: NotifCategory.market,
    title: 'Pesan untuk Rian Pratama terkirim',
    body: 'Menunggu balasan penjual.',
    ago: Duration(hours: 5), actor: 'rian_pratama', route: '/chat/market/c3', read: true,
  ),
  DummyNotif(
    id: 'n17', to: 'jualcepat88', type: NotifType.system, category: NotifCategory.general,
    title: 'Barangmu disembunyikan sementara',
    body: '"Laptop gaming bekas, bonus mouse" disembunyikan karena dilaporkan pengguna. Moderator sedang meninjaunya.',
    ago: Duration(hours: 2), route: '/market/product/m7',
  ),
  DummyNotif(
    id: 'n18', to: 'mod_np', type: NotifType.mention, category: NotifCategory.mention,
    title: '@wts_resmi menyebutmu',
    body: 'Mohon bantu pantau komentar di pengumuman UTS.',
    ago: Duration(hours: 6), actor: 'wts_resmi', route: '/home/post/p1',
  ),
  // ---- khusus admin (laporan & banding) ------------------------------------
  DummyNotif(
    id: 'a1', adminOnly: true, type: NotifType.report, category: NotifCategory.moderation,
    title: '4 laporan baru: postingan spam',
    body: 'Postingan @promo_kilat disembunyikan otomatis dan menunggu tinjauan.',
    ago: Duration(minutes: 20), route: '/moderation/post:p16', tag: 'Perlu ditinjau',
  ),
  DummyNotif(
    id: 'a2', adminOnly: true, type: NotifType.report, category: NotifCategory.moderation,
    title: 'Laporan penipuan barang',
    body: '"Laptop gaming bekas, bonus mouse" oleh @jualcepat88 dilaporkan 2 pengguna (minta DP).',
    ago: Duration(hours: 2), route: '/moderation/product:m7', tag: 'Perlu ditinjau',
  ),
  DummyNotif(
    id: 'a3', adminOnly: true, type: NotifType.appeal, category: NotifCategory.moderation,
    title: 'Banding baru dari @promo_kilat',
    body: 'Saya tidak sengaja memposting tautan itu. Mohon dipulihkan...',
    ago: Duration(hours: 6), route: '/moderation', tag: 'Perlu keputusan',
  ),
  DummyNotif(
    id: 'a4', adminOnly: true, type: NotifType.report, category: NotifCategory.moderation,
    title: 'Komentar dilaporkan: perundungan',
    body: 'Komentar @komentator_x dilaporkan 2 pengguna. Pelaku punya 2 pelanggaran sebelumnya.',
    ago: Duration(hours: 1), route: '/moderation/comment:p8_c6', read: true,
  ),
  DummyNotif(
    id: 'a5', adminOnly: true, type: NotifType.report, category: NotifCategory.moderation,
    title: 'Pesan chat dilaporkan',
    body: 'Pesan dari @pengirim_dm dilaporkan sebagai pelecehan.',
    ago: Duration(days: 1, hours: 2), route: '/moderation/message:msg-88', read: true,
  ),
  DummyNotif(
    id: 'a6', adminOnly: true, type: NotifType.report, category: NotifCategory.moderation,
    title: 'Akun peniru dilaporkan',
    body: '@bem_resmi_np dilaporkan meniru akun BEM.',
    ago: Duration(days: 2), route: '/moderation/user:bem_resmi_np', read: true,
  ),
];
