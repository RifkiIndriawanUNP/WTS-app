import '../features/auth/domain/user_profile.dart';
import '../features/profile/domain/prodi.dart';
import '../features/profile/domain/public_profile.dart';
import '../shared/models/app_user.dart';
import 'dummy_accounts_extra.dart';
import 'dummy_avatars.dart';

/// Satu akun contoh. SEMUA data contoh (postingan, komentar, laporan, profil)
/// merujuk akun lewat [id] / [username] dari daftar [kDummyAccounts], jadi
/// setiap penulis selalu punya profil, peran, dan status yang konsisten.
///
/// Masuk manual: email di bawah + kode OTP 123456 (lihat docs/DUMMY_DATA.md).
/// Hanya sebagian akun yang muncul di pemilih "akun Google" pada layar masuk.
class DummyAccount {
  const DummyAccount({
    required this.id,
    required this.email,
    required this.username,
    required this.displayName,
    required this.joinedAt,
    this.prodiId,
    this.angkatan,
    this.bio,
    this.role = UserRole.user,
    this.status = AccountStatus.active,
    this.suspendedDaysLeft,
    this.isOfficial = false,
    this.online = false,
    this.dmEnabled = true,
    this.note,
  });

  final String id;
  final String email;
  final String username;
  final String displayName;
  final DateTime joinedAt;
  final int? prodiId;
  final int? angkatan;
  final String? bio;
  final UserRole role;
  final AccountStatus status;

  /// Sisa hari penangguhan saat data dibuat (hanya untuk status suspended).
  final int? suspendedDaysLeft;

  /// Akun resmi WTS (lencana centang biru di profil).
  final bool isOfficial;

  /// Tampil hijau "online" di Chat (centang dibaca otomatis).
  final bool online;

  /// false = tidak menerima DM baru (pengaturan privasi chat).
  final bool dmEnabled;

  /// Catatan untuk pengembang (tidak tampil di UI).
  final String? note;

  String? get prodiName => findFakeProdi(prodiId)?.name;

  /// URL foto profil (lihat `dummy_avatars.dart`). Null = tampil inisial.
  String? get avatarUrl => kDummyAvatarUrls[username];

  UserProfile toUserProfile({DateTime? now}) => UserProfile(
    id: id,
    email: email,
    username: username,
    displayName: displayName,
    prodiId: prodiId,
    prodiName: prodiName,
    angkatan: angkatan,
    bio: bio,
    role: role,
    status: status,
    suspendedUntil: suspendedDaysLeft == null
        ? null
        : (now ?? DateTime.now()).add(Duration(days: suspendedDaysLeft!)),
    createdAt: joinedAt,
  );

  /// Bentuk ringan untuk Market, Chat, dan Notifikasi.
  AppUser toAppUser() => AppUser(
    id: id,
    name: displayName,
    username: username,
    major: prodiName,
    dmEnabled: dmEnabled,
    online: online,
    role: role,
    avatarPath: avatarUrl,
    isOfficial: isOfficial,
  );

  PublicProfile toPublicProfile() => PublicProfile(
    username: username,
    displayName: displayName,
    angkatan: angkatan,
    joinedAt: joinedAt,
    prodiName: prodiName,
    bio: bio,
    avatarPath: avatarUrl,
    isOfficial: isOfficial,
    role: role,
  );
}

/// Akun yang dipakai uji alur masuk khusus (lihat FakeAuthRepository).
abstract final class DummyEmails {
  static const String admin = 'admin@nusaputra.ac.id';
  static const String moderator = 'mod@nusaputra.ac.id';
  static const String banned = 'banned@nusaputra.ac.id';
  static const String suspended = 'suspended@nusaputra.ac.id';
}

/// Daftar akun contoh. Urutan tidak berarti.
final List<DummyAccount> kDummyAccounts = [
  // ---- Staf ---------------------------------------------------------------
  DummyAccount(
    id: 'u_demo_admin',
    email: DummyEmails.admin,
    username: 'admin',
    online: true,
    displayName: 'Admin WTS',
    prodiId: 1,
    angkatan: 2022,
    role: UserRole.admin,
    joinedAt: DateTime(2026, 7, 1),
    bio: 'Admin WTS. Laporkan konten bermasalah lewat menu titik tiga.',
    note: 'Akun admin: semua alat moderasi aktif.',
  ),
  DummyAccount(
    id: 'u_mod_np',
    email: DummyEmails.moderator,
    username: 'mod_np',
    displayName: 'Moderator Nusa Putra',
    prodiId: 2,
    angkatan: 2021,
    role: UserRole.moderator,
    joinedAt: DateTime(2026, 7, 10),
    bio: 'Moderator komunitas. Tindakan sanksi akun khusus admin.',
    note: 'Akun moderator: sembunyikan/hapus/peringatan/bisukan; tanpa suspend & blokir.',
  ),
  DummyAccount(
    id: 'u_wts_resmi',
    email: 'wts.resmi@nusaputra.ac.id',
    username: 'wts_resmi',
    displayName: 'WTS Resmi',
    prodiId: 1,
    role: UserRole.admin,
    isOfficial: true,
    joinedAt: DateTime(2026, 7, 2),
    bio: 'Akun resmi WTS. Pengumuman dan pembaruan aplikasi.',
  ),
  // ---- Organisasi ---------------------------------------------------------
  DummyAccount(
    id: 'u_bem',
    email: 'bem@nusaputra.ac.id',
    username: 'bem_nusaputra',
    displayName: 'BEM Nusa Putra',
    prodiId: 1,
    joinedAt: DateTime(2026, 8, 5),
    bio: 'Badan Eksekutif Mahasiswa Universitas Nusa Putra.',
  ),
  DummyAccount(
    id: 'u_himti',
    email: 'himpunan.ti@nusaputra.ac.id',
    username: 'himpunan_ti',
    displayName: 'Himpunan TI',
    prodiId: 1,
    joinedAt: DateTime(2026, 8, 8),
    bio: 'Himpunan Mahasiswa Teknik Informatika.',
  ),
  // ---- Mahasiswa ----------------------------------------------------------
  DummyAccount(
    id: 'u_nadia',
    email: 'nadia.putri@nusaputra.ac.id',
    username: 'nadia_putri',
    online: true,
    displayName: 'Nadia Putri',
    prodiId: 2,
    angkatan: 2022,
    joinedAt: DateTime(2026, 9, 3),
    bio: 'Lagi skripsi, mohon bantuannya 🙏',
    note: 'Akun contoh dengan banyak postingan & komentar.',
  ),
  DummyAccount(
    id: 'u_rian',
    email: 'rian.pratama@nusaputra.ac.id',
    username: 'rian_pratama',
    online: true,
    displayName: 'Rian Pratama',
    prodiId: 1,
    angkatan: 2023,
    joinedAt: DateTime(2026, 9, 10),
    bio: 'Anak TI semester 3. Suka cari alat praktikum murah.',
  ),
  DummyAccount(
    id: 'u_siti',
    email: 'siti.aisyah@nusaputra.ac.id',
    username: 'siti_aisyah',
    dmEnabled: false,
    displayName: 'Siti Aisyah',
    prodiId: 4,
    angkatan: 2022,
    joinedAt: DateTime(2026, 9, 12),
    bio: 'Suka bikin event kampus.',
  ),
  DummyAccount(
    id: 'u_dina',
    email: 'dina.kamila@nusaputra.ac.id',
    username: 'dina_kamila',
    displayName: 'Dina Kamila',
    prodiId: 6,
    angkatan: 2022,
    joinedAt: DateTime(2026, 9, 18),
    bio: 'DKV. Ilustrasi & poster. Open untuk kolaborasi lomba.',
  ),
  DummyAccount(
    id: 'u_fajar',
    email: 'fajar.k@nusaputra.ac.id',
    username: 'fajar_k',
    online: true,
    displayName: 'Fajar Kusuma',
    prodiId: 1,
    angkatan: 2021,
    joinedAt: DateTime(2026, 10, 1),
    bio: 'Backend enthusiast. Info magang & loker.',
  ),
  DummyAccount(
    id: 'u_budi',
    email: 'budi.santoso@nusaputra.ac.id',
    username: 'budi_santoso',
    online: true,
    displayName: 'Budi Santoso',
    prodiId: 1,
    angkatan: 2023,
    joinedAt: DateTime(2026, 10, 5),
    bio: 'Jual beli alat praktikum, COD di kampus.',
  ),
  DummyAccount(
    id: 'u_maya',
    email: 'maya.lestari@nusaputra.ac.id',
    username: 'maya_lestari',
    online: true,
    displayName: 'Maya Lestari',
    prodiId: 2,
    angkatan: 2022,
    joinedAt: DateTime(2026, 10, 9),
  ),
  DummyAccount(
    id: 'u_ilham',
    email: 'ilham.r@nusaputra.ac.id',
    username: 'ilham_r',
    displayName: 'Ilham Ramadhan',
    prodiId: 3,
    angkatan: 2023,
    joinedAt: DateTime(2026, 10, 15),
  ),
  DummyAccount(
    id: 'u_rina',
    email: 'rina.putri@nusaputra.ac.id',
    username: 'rina_putri',
    displayName: 'Rina Putri',
    prodiId: 5,
    angkatan: 2022,
    joinedAt: DateTime(2026, 10, 20),
    bio: 'Akuntansi. Rajin catat, rajin berbagi rangkuman.',
  ),
  DummyAccount(
    id: 'u_preview',
    email: 'preview@nusaputra.ac.id',
    username: 'preview_user',
    online: true,
    displayName: 'Preview User',
    prodiId: 1,
    angkatan: 2022,
    joinedAt: DateTime(2026, 11, 1),
    note: 'Dipakai timeline_preview.dart & tes. Punya postingan p11, p15, p20.',
  ),
  // ---- Akun bermasalah (data moderasi) ------------------------------------
  DummyAccount(
    id: 'u_banned',
    email: DummyEmails.banned,
    username: 'akun_diblokir',
    displayName: 'Akun Diblokir',
    prodiId: 1,
    joinedAt: DateTime(2026, 7, 20),
    status: AccountStatus.banned,
    note: 'Masuk -> layar "akun diblokir".',
  ),
  DummyAccount(
    id: 'u_suspended',
    email: DummyEmails.suspended,
    username: 'akun_ditangguhkan',
    displayName: 'Akun Ditangguhkan',
    prodiId: 2,
    joinedAt: DateTime(2026, 7, 21),
    status: AccountStatus.suspended,
    suspendedDaysLeft: 7,
    note: 'Masuk -> layar "akun ditangguhkan".',
  ),
  DummyAccount(
    id: 'u_promo',
    email: 'promo.kilat@nusaputra.ac.id',
    username: 'promo_kilat',
    displayName: 'Promo Kilat',
    prodiId: 4,
    joinedAt: DateTime(2026, 10, 28),
    status: AccountStatus.suspended,
    suspendedDaysLeft: 5,
    note: 'Pelaku spam; punya banding menunggu di antrean moderasi.',
  ),
  DummyAccount(
    id: 'u_komentator',
    email: 'komentator.x@nusaputra.ac.id',
    username: 'komentator_x',
    displayName: 'Komentator X',
    prodiId: 3,
    angkatan: 2022,
    joinedAt: DateTime(2026, 8, 14),
    note: 'Pernah ditindak 2 kali (komentar kasar).',
  ),
  DummyAccount(
    id: 'u_jualcepat',
    email: 'jualcepat88@nusaputra.ac.id',
    username: 'jualcepat88',
    displayName: 'Jual Cepat 88',
    prodiId: 5,
    joinedAt: DateTime(2026, 11, 2),
    note: 'Penjual yang dilaporkan penipuan (fitur Market belum ada).',
  ),
  DummyAccount(
    id: 'u_pengirim',
    email: 'pengirim.dm@nusaputra.ac.id',
    username: 'pengirim_dm',
    displayName: 'Pengirim DM',
    prodiId: 1,
    joinedAt: DateTime(2026, 9, 25),
    note: 'Pengirim pesan yang dilaporkan (fitur Chat belum ada).',
  ),
  DummyAccount(
    id: 'u_bem_palsu',
    email: 'bem.resmi.np@nusaputra.ac.id',
    username: 'bem_resmi_np',
    displayName: 'BEM Resmi NP',
    prodiId: 1,
    joinedAt: DateTime(2026, 11, 20),
    bio: 'Akun resmi BEM Nusa Putra. Hubungi untuk titip jual.',
    note: 'Akun peniru yang dilaporkan.',
  ),
  DummyAccount(
    id: 'u_akun_lama',
    email: 'akun.lama@nusaputra.ac.id',
    username: 'akun_lama',
    displayName: 'Akun Lama',
    prodiId: 1,
    joinedAt: DateTime(2026, 7, 25),
    status: AccountStatus.banned,
    note: 'Konten dewasa sudah disembunyikan moderator.',
  ),
  // ---- Akun tambahan (dummy_accounts_extra.dart) ---------------------------
  ...kExtraDummyAccounts,
];
