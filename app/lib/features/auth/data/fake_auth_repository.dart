import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/validators.dart';
import '../../../dummy/dummy.dart';
import '../../profile/domain/prodi.dart';
import '../domain/account_restriction.dart';
import '../domain/user_profile.dart';
import 'auth_repository.dart';

/// Implementasi lokal tanpa backend. Pengguna dan sesi disimpan di
/// SharedPreferences; OTP disimulasikan di memori (kode: 123456).
///
/// Akun uji: SEMUA akun di `lib/dummy/dummy_accounts.dart` sudah terdaftar
/// (masuk manual dengan emailnya + OTP 123456). Beberapa yang penting:
///  - admin@nusaputra.ac.id      -> role admin (semua alat moderasi)
///  - mod@nusaputra.ac.id        -> role moderator
///  - banned@nusaputra.ac.id     -> layar "akun diblokir"
///  - suspended@nusaputra.ac.id  -> layar "akun ditangguhkan" (7 hari lagi)
/// Status blokir/suspend dibaca dari [DummyDirectory], jadi tindakan admin di
/// dalam app (mis. blokir pengguna) langsung berlaku saat akun itu masuk lagi.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.latency = const Duration(milliseconds: 600),
    this.seedDemoAdmin = true,
    this.seedDummyAccounts = true,
    DummyDirectory? directory,
  }) : _dir = directory ?? DummyDirectory.instance;

  final DummyDirectory _dir;

  /// Bila true, semua akun contoh tersedia sejak awal.
  final bool seedDummyAccounts;

  /// Bila true dan [seedDummyAccounts] false, hanya akun admin demo yang
  /// tersedia (perilaku lama; berguna untuk tes yang butuh data kosong).
  final bool seedDemoAdmin;

  /// Jeda buatan agar indikator loading terlihat. Gunakan Duration.zero di tes.
  final Duration latency;

  static const String _usersKey = 'wts.fake.users';
  static const String _sessionKey = 'wts.fake.session';

  static const Set<String> _reservedUsernames = {
    'admin',
    'administrator',
    'moderator',
    'wts',
    'support',
    'anonim',
    'anonymous',
    'system',
  };
  static const String _bannedEmail = 'banned@nusaputra.ac.id';
  static const String _suspendedEmail = 'suspended@nusaputra.ac.id';
  static const String _adminEmail = 'admin@nusaputra.ac.id';
  static const String _modEmail = 'mod@nusaputra.ac.id';

  final Map<String, _OtpEntry> _otps = {};

  /// Kata sandi akun contoh (sama dengan seed_dev_users.sql).
  static const String demoPassword = 'Dev12345!';
  static const String _passwordsKey = 'wts.fake.passwords';

  /// Email sesi yang sedang diproses.
  String? _current;
  final Set<String> _withPassword = {};

  Future<Map<String, dynamic>> _loadPasswords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_passwordsKey);
    return raw == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> _storePassword(String email, String password) async {
    final all = await _loadPasswords()..[email] = password;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_passwordsKey, jsonEncode(all));
    _withPassword.add(email);
  }

  @override
  Future<VerifyResult> signInWithPassword({
    required String email,
    required String password,
  }) async {
    await _delay();
    final e = Validators.normalizeEmail(email);
    final saved = (await _loadPasswords())[e] as String?;
    final known = saved != null || (await _loadUsers()).containsKey(e);
    if (!known || password != (saved ?? demoPassword)) {
      throw const AuthException(
        'Email atau kata sandi salah.',
        code: 'invalid_credentials',
      );
    }
    _current = e;
    _withPassword.add(e);
    return _afterAuth(e);
  }

  @override
  Future<VerifyResult> signUp({
    required String email,
    required String password,
  }) async {
    await _delay();
    final e = Validators.normalizeEmail(email);
    if (!Validators.isCampusEmail(e)) {
      throw const AuthException(
        'Hanya email @${AppConstants.campusEmailDomain} yang bisa masuk',
        code: 'invalid_domain',
      );
    }
    if ((await _loadUsers()).containsKey(e)) {
      throw const AuthException(
        'Email sudah terdaftar. Silakan masuk.',
        code: 'email_taken',
      );
    }
    await _storePassword(e, password);
    await sendOtp(e);
    return const VerifyResult(VerifyOutcome.needsOtp);
  }

  @override
  Future<void> setPassword(String password) async {
    final e = _current;
    if (e != null) await _storePassword(e, password);
  }

  @override
  bool get hasPassword => _withPassword.contains(_current);


  Future<void> _delay([Duration? d]) => Future<void>.delayed(d ?? latency);

  Future<Map<String, dynamic>> _loadUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    final users = (raw == null || raw.isEmpty)
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    if (seedDummyAccounts) {
      for (final a in _dir.accounts) {
        users.putIfAbsent(a.email, () => a.toUserProfile().toJson());
      }
    } else if (seedDemoAdmin && !users.containsKey(_adminEmail)) {
      users[_adminEmail] = _demoAdmin().toJson();
    }
    return users;
  }

  /// Akun admin untuk demo lokal. Masuk lewat email admin@nusaputra.ac.id
  /// dengan kode OTP simulasi 123456.
  UserProfile _demoAdmin() => UserProfile(
    id: 'u_demo_admin',
    email: _adminEmail,
    username: 'admin',
    displayName: 'Admin WTS',
    prodiId: 1,
    prodiName: findFakeProdi(1)?.name,
    angkatan: 2022,
    role: UserRole.admin,
    createdAt: DateTime(2025, 1, 1),
  );

  Future<void> _saveUsers(Map<String, dynamic> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usersKey, jsonEncode(users));
  }

  /// Pembatasan masuk: status akun di [DummyDirectory] (termasuk yang diubah
  /// admin saat app berjalan) lebih dulu, lalu akun uji lama (email khusus).
  AccountRestriction? _restrictionFor(String email, {String? userId}) {
    final id = _dir.byEmail(email)?.id ?? userId;
    final fromDirectory = _dir.restrictionOf(id);
    if (fromDirectory != null) {
      return fromDirectory;
    }
    if (_dir.byEmail(email) != null) {
      return null; // akun contoh: status di direktori sudah menentukan
    }
    if (email == _bannedEmail) {
      return const AccountRestriction.banned();
    }
    if (email == _suspendedEmail) {
      return AccountRestriction.suspended(
        DateTime.now().add(const Duration(days: 7)),
      );
    }
    return null;
  }

  @override
  Future<UserProfile?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_sessionKey);
    if (email == null) {
      return null;
    }
    final users = await _loadUsers();
    final json = users[email];
    final id = json == null ? null : (json as Map)['id'] as String?;
    if (_restrictionFor(email, userId: id) != null) {
      return null;
    }
    if (json == null) {
      return null;
    }
    final user = UserProfile.fromJson(Map<String, dynamic>.from(json as Map));
    _dir.remember(user);
    return user;
  }

  @override
  Future<void> sendOtp(String email, {bool createUser = true}) async {
    await _delay();
    final e = Validators.normalizeEmail(email);
    if (!createUser &&
        !(await _loadUsers()).containsKey(e) &&
        !(await _loadPasswords()).containsKey(e)) {
      throw const AuthException('Email ini belum terdaftar.', code: 'not_found');
    }
    if (!Validators.isCampusEmail(e)) {
      throw const AuthException(
        'Hanya email @${AppConstants.campusEmailDomain} yang bisa masuk',
        code: 'invalid_domain',
      );
    }
    _otps[e] = _OtpEntry(
      code: AppConstants.simulatedOtp,
      expiresAt: DateTime.now().add(
        const Duration(minutes: AppConstants.otpValidMinutes),
      ),
      attemptsLeft: AppConstants.otpMaxAttempts,
    );
  }

  @override
  Future<VerifyResult> verifyOtp({
    required String email,
    required String code,
  }) async {
    await _delay();
    final e = Validators.normalizeEmail(email);
    final entry = _otps[e];

    if (entry == null || DateTime.now().isAfter(entry.expiresAt)) {
      _otps.remove(e);
      return const VerifyResult(VerifyOutcome.expired);
    }
    if (entry.attemptsLeft <= 0) {
      return const VerifyResult(VerifyOutcome.tooManyAttempts);
    }
    if (code != entry.code) {
      entry.attemptsLeft--;
      if (entry.attemptsLeft <= 0) {
        return const VerifyResult(VerifyOutcome.tooManyAttempts);
      }
      return VerifyResult(
        VerifyOutcome.invalidCode,
        attemptsLeft: entry.attemptsLeft,
      );
    }

    _otps.remove(e); // kode hanya bisa dipakai sekali
    _current = e;
    if ((await _loadPasswords()).containsKey(e)) _withPassword.add(e);
    return _afterAuth(e);
  }

  Future<VerifyResult> _afterAuth(String email) async {
    final users = await _loadUsers();
    final json = users[email];
    final restriction = _restrictionFor(
      email,
      userId: json == null ? null : (json as Map)['id'] as String?,
    );
    if (restriction != null) {
      return VerifyResult(
        restriction.banned ? VerifyOutcome.banned : VerifyOutcome.suspended,
        restriction: restriction,
      );
    }
    if (json == null) {
      return const VerifyResult(VerifyOutcome.newUser);
    }

    final user = UserProfile.fromJson(Map<String, dynamic>.from(json as Map));
    _dir.remember(user);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, email);
    return VerifyResult(VerifyOutcome.existingUser, user: user);
  }

  @override
  Future<bool> isUsernameAvailable(String username) async {
    await _delay(const Duration(milliseconds: 350));
    final u = Validators.normalizeUsername(username);
    if (_reservedUsernames.contains(u)) {
      return false;
    }
    final users = await _loadUsers();
    return !users.values.any((v) => (v as Map)['username'] == u);
  }

  @override
  Future<UserProfile> completeProfile({
    required String email,
    required String username,
    required bool acceptedTerms,
    int? prodiId,
    String? bio,
    String? avatarPath,
    String? displayName,
    int? angkatan,
  }) async {
    await _delay();
    final e = Validators.normalizeEmail(email);
    final u = Validators.normalizeUsername(username);

    if (!acceptedTerms) {
      throw const AuthException(
        'Setujui Syarat & Ketentuan dulu',
        code: 'terms_required',
      );
    }
    if (Validators.username(u) != null) {
      throw const AuthException(
        'Username tidak valid',
        code: 'username_invalid',
      );
    }
    if (Validators.bio(bio) != null) {
      throw const AuthException('Bio terlalu panjang', code: 'bio_invalid');
    }

    final users = await _loadUsers();
    final taken =
        _reservedUsernames.contains(u) ||
        users.values.any((v) => (v as Map)['username'] == u);
    if (taken) {
      throw const AuthException(
        'Username sudah dipakai',
        code: 'username_taken',
      );
    }

    final now = DateTime.now();
    final cleanBio = (bio ?? '').trim();
    final user = UserProfile(
      id: 'u_${now.microsecondsSinceEpoch}',
      email: e,
      username: u,
      prodiId: prodiId,
      prodiName: findFakeProdi(prodiId)?.name,
      displayName: (displayName ?? '').trim().isEmpty
          ? null
          : displayName!.trim(),
      angkatan: angkatan,
      avatarPath: avatarPath,
      bio: cleanBio.isEmpty ? null : cleanBio,
      role: e == _adminEmail
          ? UserRole.admin
          : (e == _modEmail ? UserRole.moderator : UserRole.user),
      createdAt: now,
    );

    users[e] = user.toJson();
    await _saveUsers(users);
    _dir.remember(user);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, e);
    return user;
  }

  @override
  Future<UserProfile> updateProfile({
    required String email,
    required String username,
    int? prodiId,
    String? bio,
    String? avatarPath,
    int? angkatan,
    bool clearAngkatan = false,
  }) async {
    await _delay();
    final e = Validators.normalizeEmail(email);
    final u = Validators.normalizeUsername(username);

    final users = await _loadUsers();
    final raw = users[e];
    if (raw == null) {
      throw const AuthException('Akun tidak ditemukan', code: 'not_found');
    }
    final current = UserProfile.fromJson(Map<String, dynamic>.from(raw as Map));

    if (Validators.bio(bio) != null) {
      throw const AuthException('Bio terlalu panjang', code: 'bio_invalid');
    }

    DateTime? usernameChangedAt = current.usernameChangedAt;
    if (u != current.username) {
      if (Validators.username(u) != null) {
        throw const AuthException(
          'Username tidak valid',
          code: 'username_invalid',
        );
      }
      if (current.usernameUnlockAt(DateTime.now()) != null) {
        throw const AuthException(
          'Username baru bisa diganti lagi nanti',
          code: 'username_cooldown',
        );
      }
      final taken =
          _reservedUsernames.contains(u) ||
          users.entries.any(
            (en) => en.key != e && (en.value as Map)['username'] == u,
          );
      if (taken) {
        throw const AuthException(
          'Username sudah dipakai',
          code: 'username_taken',
        );
      }
      usernameChangedAt = DateTime.now();
    }

    final cleanBio = (bio ?? '').trim();
    final updated = UserProfile(
      id: current.id,
      email: current.email,
      createdAt: current.createdAt,
      role: current.role,
      status: current.status,
      suspendedUntil: current.suspendedUntil,
      username: u,
      prodiId: prodiId,
      prodiName: findFakeProdi(prodiId)?.name,
      displayName: current.displayName,
      angkatan: clearAngkatan ? angkatan : angkatan ?? current.angkatan,
      isOfficial: current.isOfficial,
      avatarPath: avatarPath,
      bannerPath: current.bannerPath,
      bio: cleanBio.isEmpty ? null : cleanBio,
      usernameChangedAt: usernameChangedAt,
    );
    users[e] = updated.toJson();
    await _saveUsers(users);
    return updated;
  }

  @override
  Future<UserProfile> setBanner({
    required String email,
    String? bannerPath,
  }) async {
    await _delay();
    final e = Validators.normalizeEmail(email);
    final users = await _loadUsers();
    final raw = users[e];
    if (raw == null) {
      throw const AuthException('Akun tidak ditemukan', code: 'not_found');
    }
    final json = Map<String, dynamic>.from(raw as Map)
      ..['bannerPath'] = bannerPath;
    users[e] = json;
    await _saveUsers(users);
    return UserProfile.fromJson(json);
  }

  @override
  Future<void> deleteAccount(String email) async {
    await _delay();
    final e = Validators.normalizeEmail(email);
    final users = await _loadUsers();
    users.remove(e);
    await _saveUsers(users);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  @override
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}

class _OtpEntry {
  _OtpEntry({
    required this.code,
    required this.expiresAt,
    required this.attemptsLeft,
  });

  final String code;
  final DateTime expiresAt;
  int attemptsLeft;
}
