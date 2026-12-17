import '../features/auth/domain/account_restriction.dart';
import '../features/auth/domain/user_profile.dart';
import '../features/moderation/domain/moderation_action.dart';
import '../shared/models/app_user.dart';
import 'dummy_accounts.dart';

/// "Server palsu" bersama untuk SEMUA repo palsu: daftar akun contoh beserta
/// status moderasinya (blokir / suspend / bisu). Dengan satu sumber ini,
/// tindakan admin di satu fitur langsung terlihat di fitur lain (masuk,
/// profil, kirim postingan/komentar).
///
/// Hanya dipakai repo palsu. Saat backend sungguhan ada, semua status ini
/// berasal dari tabel `profiles` / RPC moderasi, dan kelas ini dibuang.
class DummyDirectory {
  DummyDirectory._() {
    _load();
  }

  static DummyDirectory _instance = DummyDirectory._();
  static DummyDirectory get instance => _instance;

  /// Kembalikan semua akun & status ke kondisi awal (untuk tes / muat ulang).
  static void reset() => _instance = DummyDirectory._();

  final Map<String, DummyAccount> _byId = {};
  final Map<String, DummyAccount> _byUsername = {};
  final Map<String, DummyAccount> _byEmail = {};

  final Map<String, AccountStatus> _status = {};
  final Map<String, DateTime> _suspendedUntil = {};
  final Map<String, DateTime> _mutedUntil = {};
  final Map<String, int> _violations = {};

  /// Nama pengguna akun non-contoh (mis. yang baru mendaftar) agar alat
  /// moderasi tetap bisa menyebut namanya.
  final Map<String, String> _extraNames = {};
  final Map<String, UserProfile> _extraProfiles = {};

  void _load() {
    final now = DateTime.now();
    for (final a in kDummyAccounts) {
      _byId[a.id] = a;
      _byUsername[a.username] = a;
      _byEmail[a.email] = a;
      _status[a.id] = a.status;
      if (a.suspendedDaysLeft != null) {
        _suspendedUntil[a.id] = now.add(Duration(days: a.suspendedDaysLeft!));
      }
    }
    // Semua fitur (Home, Market, Chat, Notifikasi) mencari pengguna lewat
    // sini, jadi satu akun selalu tampil sama di mana pun.
    AppUserRegistry.install(
      byId: appUserById,
      byUsername: (u) => appUserById(byUsername(u)?.id),
      all: () => [for (final a in kDummyAccounts) a.toAppUser()],
    );
    _violations['u_komentator'] = 2;
    _violations['u_promo'] = 1;
    _violations['u_akun_lama'] = 3;
  }

  /// Peran akun [id] (user bila tidak dikenal).
  UserRole roleOf(String? id) =>
      byId(id)?.role ?? _extraProfiles[id]?.role ?? UserRole.user;

  List<DummyAccount> get accounts => List.unmodifiable(_byId.values);

  DummyAccount? byId(String? id) => id == null ? null : _byId[id];
  DummyAccount? byUsername(String? username) =>
      username == null ? null : _byUsername[username];
  DummyAccount? byEmail(String? email) =>
      email == null ? null : _byEmail[email];

  /// Daftarkan nama akun non-contoh (dipanggil repo auth palsu).
  void remember(UserProfile user) {
    _extraNames[user.id] = user.username;
    _extraProfiles[user.id] = user;
  }

  /// Pengguna ringan untuk tampilan (akun contoh atau akun yang baru masuk).
  AppUser? appUserById(String? id) {
    if (id == null) {
      return null;
    }
    final account = _byId[id];
    if (account != null) {
      return account.toAppUser();
    }
    final profile = _extraProfiles[id];
    return profile == null ? null : AppUser.fromProfile(profile);
  }

  String? usernameOf(String? id) =>
      byId(id)?.username ?? (id == null ? null : _extraNames[id]);

  // ---- Status moderasi ----------------------------------------------------

  AccountStatus statusOf(String id) {
    final s = _status[id] ?? AccountStatus.active;
    if (s == AccountStatus.suspended) {
      final until = _suspendedUntil[id];
      if (until != null && !until.isAfter(DateTime.now())) {
        return AccountStatus.active; // masa penangguhan sudah lewat
      }
    }
    return s;
  }

  DateTime? suspendedUntilOf(String id) => _suspendedUntil[id];

  /// Pembatasan masuk untuk akun [id] (null = boleh masuk).
  AccountRestriction? restrictionOf(String? id) {
    if (id == null) {
      return null;
    }
    switch (statusOf(id)) {
      case AccountStatus.banned:
        return const AccountRestriction.banned();
      case AccountStatus.suspended:
        final until = _suspendedUntil[id];
        return until == null ? null : AccountRestriction.suspended(until);
      case AccountStatus.active:
        return null;
    }
  }

  void suspend(String id, {required int days}) {
    _status[id] = AccountStatus.suspended;
    _suspendedUntil[id] = DateTime.now().add(Duration(days: days));
    _addViolation(id);
  }

  void ban(String id) {
    _status[id] = AccountStatus.banned;
    _suspendedUntil.remove(id);
    _addViolation(id);
  }

  /// Cabut suspend/blokir (mis. banding diterima).
  void lift(String id) {
    _status[id] = AccountStatus.active;
    _suspendedUntil.remove(id);
  }

  DateTime? mutedUntilOf(String id) {
    final until = _mutedUntil[id];
    if (until == null) {
      return null;
    }
    return until.isAfter(DateTime.now()) ? until : null;
  }

  bool isMuted(String id) => mutedUntilOf(id) != null;

  void mute(String id, {required int days}) {
    _mutedUntil[id] = DateTime.now().add(Duration(days: days));
    _addViolation(id);
  }

  void unmute(String id) => _mutedUntil.remove(id);

  int violationsOf(String id) => _violations[id] ?? 0;

  /// Terapkan efek sebuah tindakan moderasi pada akun pemilik konten.
  /// Menyembunyikan konten dikerjakan repo postingan/komentar, bukan di sini.
  void applyAction(ModerationAction action, String accountId) {
    final mute = action.muteDays;
    final suspend = action.suspendDays;
    if (mute != null) {
      this.mute(accountId, days: mute);
    } else if (suspend != null) {
      this.suspend(accountId, days: suspend);
    } else if (action == ModerationAction.ban) {
      ban(accountId);
    } else if (action.countsAsViolation) {
      _addViolation(accountId);
    }
  }

  void addViolation(String id) => _addViolation(id);

  void _addViolation(String id) => _violations[id] = violationsOf(id) + 1;
}
