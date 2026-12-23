import '../domain/account_restriction.dart';
import '../domain/user_profile.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AuthException($code): $message';
}

enum VerifyOutcome {
  newUser,
  existingUser,
  invalidCode,
  expired,
  verified,
  tooManyAttempts,
  banned,
  suspended,
  invalidDomain,
}

class VerifyResult {
  const VerifyResult(
    this.outcome, {
    this.attemptsLeft,
    this.user,
    this.restriction,
  });

  final VerifyOutcome outcome;
  final int? attemptsLeft;
  final UserProfile? user;

  /// Terisi untuk [VerifyOutcome.banned] dan [VerifyOutcome.suspended].
  final AccountRestriction? restriction;
}

/// Kontrak akses data autentikasi + profil sendiri. Saat ini diisi
/// FakeAuthRepository; implementasi Supabase (auth.signInWithOtp, tabel
/// profiles, RPC delete_my_account, touch_last_login) dibuat kemudian.
///
/// Untuk Supabase: login Google TIDAK dipakai (kontrak hanya email OTP).
/// Tombol Google di UI hanyalah simulasi lokal dan dihapus saat integrasi.
abstract class AuthRepository {
  Future<UserProfile?> restoreSession();

  Future<void> sendOtp(String email);

  /// Daftar baru: memeriksa email belum terdaftar lalu mengirim OTP.
  /// Kode error: `invalid_domain`, `already_registered`.
  Future<void> startSignUp(String email);

  /// Masuk dengan email + kata sandi. Melempar [AuthException] dengan kode
  /// `invalid_credentials` / `invalid_domain` bila ditolak.
  Future<VerifyResult> signInWithPassword({
    required String email,
    required String password,
  });

  /// Lupa kata sandi: kirim OTP bila email terdaftar (selalu sukses agar
  /// tidak membocorkan email mana yang terdaftar).
  Future<void> sendResetOtp(String email);

  /// Memeriksa OTP reset. Hasil sukses = [VerifyOutcome.verified].
  Future<VerifyResult> verifyResetOtp({
    required String email,
    required String code,
  });

  /// Menyimpan kata sandi baru (setelah [verifyResetOtp] sukses).
  Future<void> resetPassword({
    required String email,
    required String newPassword,
  });

  Future<VerifyResult> verifyOtp({required String email, required String code});

  Future<VerifyResult> signInWithGoogle({required String email});

  Future<bool> isUsernameAvailable(String username);

  /// Membuat profil pertama setelah OTP. [acceptedTerms] harus true.
  /// Kode error: `username_invalid`, `username_taken`, `bio_invalid`, `terms_required`.
  Future<UserProfile> completeProfile({
    required String email,
    required String username,
    required bool acceptedTerms,
    int? prodiId,
    String? bio,
    String? avatarPath,
    String? displayName,
    int? angkatan,
    String? password,
  });

  /// Mengganti isi profil (null = dikosongkan untuk kolom opsional).
  /// Kode error: `username_invalid`, `username_taken`, `username_cooldown`,
  /// `bio_invalid`, `not_found`.
  ///
  /// [displayName] / [coverPath] null = tidak diubah; [coverPath] kosong ('')
  /// = hapus sampul.
  Future<UserProfile> updateProfile({
    required String email,
    required String username,
    int? prodiId,
    String? bio,
    String? avatarPath,
    String? displayName,
    String? coverPath,
  });

  /// Menghapus akun (RPC delete_my_account). Mendaftar ulang dengan email
  /// yang sama menghasilkan akun baru.
  Future<void> deleteAccount(String email);

  Future<void> signOut();
}
