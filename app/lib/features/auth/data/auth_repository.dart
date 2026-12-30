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
  tooManyAttempts,
  banned,
  suspended,
  invalidDomain,

  /// Email harus diverifikasi dengan OTP dulu.
  needsOtp,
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
/// Masuk dengan email + kata sandi tanpa OTP. OTP dipakai saat daftar,
/// "Lanjut dengan Google" (email + OTP), dan lupa kata sandi.
abstract class AuthRepository {
  Future<UserProfile?> restoreSession();

  /// Kode error: `invalid_credentials`, `invalid_domain`, `rate_limit`.
  Future<VerifyResult> signInWithPassword({
    required String email,
    required String password,
  });

  /// Selalu mengirim kode OTP dan mengembalikan [VerifyOutcome.needsOtp].
  /// Kode error: `email_taken`, `weak_password`, `invalid_domain`.
  Future<VerifyResult> signUp({
    required String email,
    required String password,
  });

  /// [createUser] false = hanya untuk akun yang sudah ada (lupa kata sandi).
  Future<void> sendOtp(String email, {bool createUser = true});

  /// Ganti/buat kata sandi akun yang sesinya sedang aktif.
  Future<void> setPassword(String password);

  /// Apakah akun pada sesi ini sudah punya kata sandi.
  bool get hasPassword;


  Future<VerifyResult> verifyOtp({required String email, required String code});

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
  });

  /// Mengganti isi profil (null = dikosongkan untuk kolom opsional, KECUALI
  /// [angkatan]: null = tidak diubah, kecuali [clearAngkatan]).
  /// Kode error: `username_invalid`, `username_taken`, `username_cooldown`,
  /// `bio_invalid`, `angkatan_invalid`, `not_found`.
  Future<UserProfile> updateProfile({
    required String email,
    required String username,
    int? prodiId,
    String? bio,
    String? avatarPath,
    int? angkatan,
    bool clearAngkatan = false,
  });

  /// Atur sampul profil. [bannerPath] null = hapus; path lokal = unggah;
  /// URL (sudah tersimpan) = tidak berubah.
  Future<UserProfile> setBanner({required String email, String? bannerPath});

  /// Menghapus akun (RPC delete_my_account). Mendaftar ulang dengan email
  /// yang sama menghasilkan akun baru.
  Future<void> deleteAccount(String email);

  Future<void> signOut();
}
