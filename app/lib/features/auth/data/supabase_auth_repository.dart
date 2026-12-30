import 'dart:typed_data';

import 'package:image_picker/image_picker.dart' show XFile;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/constants/app_constants.dart';
import '../../../core/supabase/storage_urls.dart';
import '../../../core/utils/image_processor.dart';
import '../../../core/utils/validators.dart';
import '../domain/account_restriction.dart';
import '../domain/user_profile.dart';
import 'auth_repository.dart';

/// Implementasi online: Supabase Auth (kata sandi dan OTP) + tabel profiles.
/// Angkatan disimpan di kolom profiles.angkatan (migrasi 0006).
/// displayName sudah dibuang dari backend (Analisis_Backend bab 12): nilainya
/// diterima UI tetapi TIDAK disimpan.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final sb.SupabaseClient _client;

  static const _select = '*, prodi(name)';
  static const _reserved = {
    'admin', 'administrator', 'moderator', 'wts',
    'support', 'anonim', 'anonymous', 'system',
  };

  // ---------- sesi ----------
  @override
  Future<UserProfile?> restoreSession() async {
    if (_client.auth.currentSession == null) return null;
    try {
      final row = await _fetchProfile();
      if (row == null || row['status'] != 'active') return null;
      await _touchLogin();
      return _map(row);
    } catch (_) {
      return null;
    }
  }

  static const _domainError = AuthException(
    'Hanya email @${AppConstants.campusEmailDomain} yang bisa masuk',
    code: 'invalid_domain',
  );
  static const _networkError = AuthException(
    'Periksa koneksi internet lalu coba lagi.',
    code: 'network',
  );

  String _campusEmail(String email) {
    final e = Validators.normalizeEmail(email);
    if (!Validators.isCampusEmail(e)) throw _domainError;
    return e;
  }

  AuthException _authError(sb.AuthException err, String fallback) {
    final m = err.message.toLowerCase();
    if (m.contains('email_domain_not_allowed')) return _domainError;
    if (m.contains('email_banned')) {
      return const AuthException('Email ini tidak dapat digunakan.',
          code: 'email_banned');
    }
    if (err.statusCode == '429' || m.contains('rate limit')) {
      return const AuthException('Terlalu sering mencoba. Tunggu sebentar.',
          code: 'rate_limit');
    }
    if (m.contains('invalid login credentials')) {
      return const AuthException('Email atau kata sandi salah.',
          code: 'invalid_credentials');
    }
    if (m.contains('already registered')) {
      return const AuthException('Email sudah terdaftar. Silakan masuk.',
          code: 'email_taken');
    }
    if (m.contains('signups not allowed')) {
      return const AuthException('Email ini belum terdaftar.',
          code: 'not_found');
    }
    if (m.contains('password should')) {
      return const AuthException('Kata sandi belum memenuhi syarat.',
          code: 'weak_password');
    }
    return AuthException(fallback, code: 'failed');
  }

  @override
  Future<VerifyResult> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final e = _campusEmail(email);
    try {
      await _client.auth.signInWithPassword(email: e, password: password);
    } on sb.AuthException catch (err) {
      if (err.message.toLowerCase().contains('not confirmed')) {
        return const VerifyResult(VerifyOutcome.needsOtp);
      }
      throw _authError(err, 'Gagal masuk. Coba lagi.');
    } catch (_) {
      throw _networkError;
    }
    return _afterAuth();
  }

  @override
  Future<VerifyResult> signUp({
    required String email,
    required String password,
  }) async {
    final e = _campusEmail(email);
    try {
      final res = await _client.auth.signUp(
        email: e,
        password: password,
        data: {'has_password': true},
      );
      // Email yang sudah terverifikasi: server tidak memberi galat, hanya
      // mengembalikan user tanpa identitas (dan tidak mengirim kode).
      if (res.user?.identities?.isEmpty ?? false) {
        throw const AuthException('Email sudah terdaftar. Silakan masuk.',
            code: 'email_taken');
      }
      // Daftar selalu pakai OTP. Bila server terlanjur memberi sesi
      // (enable_confirmations masih false), tutup lalu kirim kode.
      if (res.session != null) {
        await _client.auth.signOut(scope: sb.SignOutScope.local);
        await sendOtp(e);
      }
    } on AuthException {
      rethrow;
    } on sb.AuthException catch (err) {
      throw _authError(err, 'Gagal mendaftar. Coba lagi.');
    } catch (_) {
      throw _networkError;
    }
    return const VerifyResult(VerifyOutcome.needsOtp); // kode sudah terkirim
  }

  @override
  Future<void> sendOtp(String email, {bool createUser = true}) async {
    final e = _campusEmail(email);
    try {
      await _client.auth.signInWithOtp(email: e, shouldCreateUser: createUser);
    } on sb.AuthException catch (err) {
      throw _authError(err, 'Gagal mengirim kode. Coba lagi.');
    } catch (_) {
      throw _networkError;
    }
  }

  @override
  Future<void> setPassword(String password) async {
    try {
      await _client.auth.updateUser(
        sb.UserAttributes(password: password, data: {'has_password': true}),
      );
    } on sb.AuthException catch (err) {
      // Sama dengan kata sandi lama = sudah sesuai keinginan.
      if (err.message.toLowerCase().contains('different from the old')) return;
      throw _authError(err, 'Gagal menyimpan kata sandi. Coba lagi.');
    } catch (_) {
      throw _networkError;
    }
  }

  @override
  bool get hasPassword =>
      _client.auth.currentUser?.userMetadata?['has_password'] == true;

  @override
  Future<VerifyResult> verifyOtp({
    required String email,
    required String code,
  }) async {
    final e = Validators.normalizeEmail(email);
    try {
      await _client.auth.verifyOTP(
        email: e,
        token: code,
        type: sb.OtpType.email,
      );
    } on sb.AuthException catch (err) {
      if (err.statusCode == '429') {
        return const VerifyResult(VerifyOutcome.tooManyAttempts);
      }
      // GoTrue memakai satu pesan untuk "salah" dan "kedaluwarsa".
      return const VerifyResult(VerifyOutcome.invalidCode);
    } catch (_) {
      return const VerifyResult(VerifyOutcome.invalidCode);
    }
    return _afterAuth();
  }

  Future<VerifyResult> _afterAuth() async {
    try {
      final row = await _fetchProfile();
      if (row == null) return const VerifyResult(VerifyOutcome.newUser);
      final status = row['status'] as String;
      if (status == 'banned') {
        return const VerifyResult(
          VerifyOutcome.banned,
          restriction: AccountRestriction.banned(),
        );
      }
      if (status == 'suspended') {
        final until = row['suspended_until'] == null
            ? DateTime.now()
            : DateTime.parse(row['suspended_until'] as String).toLocal();
        return VerifyResult(
          VerifyOutcome.suspended,
          restriction: AccountRestriction.suspended(until),
        );
      }
      await _touchLogin();
      return VerifyResult(VerifyOutcome.existingUser, user: _map(row));
    } catch (_) {
      return const VerifyResult(VerifyOutcome.expired);
    }
  }

  // ---------- profil ----------
  @override
  Future<bool> isUsernameAvailable(String username) async {
    final u = Validators.normalizeUsername(username);
    if (_reserved.contains(u)) return false;
    try {
      final row = await _client
          .from('profiles_public')
          .select('id')
          .eq('username', u)
          .maybeSingle();
      return row == null;
    } catch (_) {
      return true; // insert tetap ditolak server bila bentrok
    }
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
    final u = Validators.normalizeUsername(username);
    if (!acceptedTerms) {
      throw const AuthException('Setujui Syarat & Ketentuan dulu',
          code: 'terms_required');
    }
    if (Validators.username(u) != null || _reserved.contains(u)) {
      throw const AuthException('Username tidak valid',
          code: 'username_invalid');
    }
    if (Validators.bio(bio) != null) {
      throw const AuthException('Bio terlalu panjang', code: 'bio_invalid');
    }
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      throw const AuthException(
        'Sesi pendaftaran berakhir. Silakan masuk ulang.',
        code: 'no_pending',
      );
    }
    if (angkatan != null && (angkatan < 2010 || angkatan > 2099)) {
      throw const AuthException('Angkatan tidak valid',
          code: 'angkatan_invalid');
    }
    final cleanBio = (bio ?? '').trim();
    final storedAvatar =
        avatarPath == null ? null : await _uploadAvatar(uid, avatarPath);
    try {
      await _client.from('profiles').insert({
        'id': uid,
        'username': u,
        'prodi_id': prodiId,
        'bio': cleanBio.isEmpty ? null : cleanBio,
        'angkatan': angkatan,
        'avatar_path': storedAvatar,
      });
    } on sb.PostgrestException catch (err) {
      throw _profileError(err);
    }
    final row = await _fetchProfile();
    if (row == null) {
      throw const AuthException('Akun tidak ditemukan', code: 'not_found');
    }
    return _map(row);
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
    final u = Validators.normalizeUsername(username);
    if (Validators.bio(bio) != null) {
      throw const AuthException('Bio terlalu panjang', code: 'bio_invalid');
    }
    if (angkatan != null && (angkatan < 2010 || angkatan > 2099)) {
      throw const AuthException('Angkatan tidak valid',
          code: 'angkatan_invalid');
    }
    final uid = _client.auth.currentUser?.id;
    final current = await _fetchProfile();
    if (uid == null || current == null) {
      throw const AuthException('Akun tidak ditemukan', code: 'not_found');
    }
    final cleanBio = (bio ?? '').trim();
    final values = <String, dynamic>{
      'prodi_id': prodiId,
      'bio': cleanBio.isEmpty ? null : cleanBio,
    };
    // null = tidak diubah, kecuali diminta dikosongkan.
    if (angkatan != null || clearAngkatan) values['angkatan'] = angkatan;
    if (avatarPath == null) {
      values['avatar_path'] = null; // foto dihapus
    } else if (!avatarPath.startsWith('http')) {
      values['avatar_path'] = await _uploadAvatar(uid, avatarPath); // foto baru
    } // URL lama = tidak berubah
    if (u != current['username']) {
      if (Validators.username(u) != null || _reserved.contains(u)) {
        throw const AuthException('Username tidak valid',
            code: 'username_invalid');
      }
      values['username'] = u;
    }
    try {
      final row = await _client
          .from('profiles')
          .update(values)
          .eq('id', uid)
          .select(_select)
          .single();
      return _map(row);
    } on sb.PostgrestException catch (err) {
      throw _profileError(err);
    }
  }

  @override
  Future<void> deleteAccount(String email) async {
    try {
      await _client.rpc('delete_my_account');
    } on sb.PostgrestException {
      throw const AuthException(
        'Akun tidak bisa dihapus saat ini.',
        code: 'not_deletable',
      );
    }
    try {
      await _client.auth.signOut(scope: sb.SignOutScope.local);
    } catch (_) {}
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      await _client.auth.signOut(scope: sb.SignOutScope.local);
    }
  }

  // ---------- util ----------
  Future<Map<String, dynamic>?> _fetchProfile() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    return _client.from('profiles').select(_select).eq('id', uid).maybeSingle();
  }

  Future<String?> _uploadAvatar(String uid, String source) => _uploadImage(
        uid,
        source,
        prefix: 'avatar',
        process: ImageProcessor.processAvatar,
      );

  /// Olah (JPEG) lalu unggah ke bucket avatars. Mengembalikan path. File lama
  /// diantrekan hapus oleh trigger database saat kolom path berubah.
  Future<String?> _uploadImage(
    String uid,
    String source, {
    required String prefix,
    required Future<Uint8List> Function(Uint8List) process,
  }) async {
    if (source.startsWith('http')) return avatarPathFromUrl(source);
    try {
      final bytes = await XFile(source).readAsBytes();
      if (bytes.length > ImageProcessor.maxInputBytes) {
        throw const AuthException('Ukuran foto maksimal 12 MB',
            code: 'image_too_large');
      }
      final out = await process(bytes);
      final path = '$uid/$prefix-${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _client.storage.from('avatars').uploadBinary(
            path,
            out,
            fileOptions: const sb.FileOptions(contentType: 'image/jpeg'),
          );
      return path;
    } on AuthException {
      rethrow;
    } on FormatException {
      throw const AuthException('Foto tidak bisa dibaca', code: 'invalid_image');
    } catch (_) {
      throw const AuthException('Gagal mengunggah foto. Coba lagi.',
          code: 'upload_failed');
    }
  }

  @override
  Future<UserProfile> setBanner({
    required String email,
    String? bannerPath,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      throw const AuthException('Akun tidak ditemukan', code: 'not_found');
    }
    if (bannerPath != null && bannerPath.startsWith('http')) {
      final row = await _fetchProfile(); // tidak berubah
      if (row == null) {
        throw const AuthException('Akun tidak ditemukan', code: 'not_found');
      }
      return _map(row);
    }
    final stored = bannerPath == null
        ? null
        : await _uploadImage(
            uid,
            bannerPath,
            prefix: 'banner',
            process: ImageProcessor.processBanner,
          );
    try {
      final row = await _client
          .from('profiles')
          .update({'banner_path': stored})
          .eq('id', uid)
          .select(_select)
          .single();
      return _map(row);
    } on sb.PostgrestException catch (err) {
      throw _profileError(err);
    }
  }

  Future<void> _touchLogin() async {
    try {
      await _client.rpc('touch_last_login');
    } catch (_) {}
  }

  AuthException _profileError(sb.PostgrestException err) {
    if (err.message.contains('username_change_too_soon')) {
      return const AuthException('Username baru bisa diganti lagi nanti',
          code: 'username_cooldown');
    }
    if (err.code == '23505') {
      return const AuthException('Username sudah dipakai',
          code: 'username_taken');
    }
    if (err.code == '23514') {
      if (err.message.contains('angkatan')) {
        return const AuthException('Angkatan tidak valid',
            code: 'angkatan_invalid');
      }
      return err.message.contains('bio')
          ? const AuthException('Bio terlalu panjang', code: 'bio_invalid')
          : const AuthException('Username tidak valid',
              code: 'username_invalid');
    }
    if (err.code == 'PGRST116' || err.code == '42501') {
      return const AuthException('Akun tidak dapat diubah saat ini',
          code: 'not_found');
    }
    return const AuthException('Gagal menyimpan. Coba lagi.', code: 'failed');
  }

  UserProfile _map(Map<String, dynamic> r) {
    DateTime? d(String k) =>
        r[k] == null ? null : DateTime.parse(r[k] as String).toLocal();
    final prodi = r['prodi'] as Map?;
    return UserProfile(
      id: r['id'] as String,
      email: _client.auth.currentUser?.email ?? '',
      username: r['username'] as String,
      prodiId: r['prodi_id'] as int?,
      prodiName: prodi?['name'] as String?,
      avatarPath: avatarUrl(_client, r['avatar_path'] as String?),
      bannerPath: avatarUrl(_client, r['banner_path'] as String?),
      bio: r['bio'] as String?,
      angkatan: (r['angkatan'] as num?)?.toInt(),
      isOfficial: r['is_official'] as bool? ?? false,
      role: UserRole.values.firstWhere(
        (x) => x.name == r['role'],
        orElse: () => UserRole.user,
      ),
      status: AccountStatus.values.firstWhere(
        (x) => x.name == r['status'],
        orElse: () => AccountStatus.active,
      ),
      suspendedUntil: d('suspended_until'),
      createdAt: d('created_at') ?? DateTime.now(),
      usernameChangedAt: d('username_changed_at'),
    );
  }
}
