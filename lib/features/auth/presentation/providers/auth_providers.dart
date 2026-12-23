import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/validators.dart';
import '../../data/auth_repository.dart';
import '../../data/fake_auth_repository.dart';
import '../../domain/account_restriction.dart';
import '../../domain/user_profile.dart';

/// Ganti isi provider ini dengan implementasi Supabase saat backend siap.
/// Preview/tes memakai `authRepositoryProvider.overrideWithValue(...)`.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FakeAuthRepository(),
);

enum AuthStatus { unknown, signedOut, signedIn }

class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.pendingEmail,
    this.restriction,
    this.pendingPassword,
    this.resetVerified = false,
  });

  final AuthStatus status;
  final UserProfile? user;

  /// Email yang sedang diverifikasi / didaftarkan (belum punya profil).
  final String? pendingEmail;

  /// Terisi bila akun ditangguhkan/diblokir (untuk layar pembatasan).
  final AccountRestriction? restriction;

  /// Kata sandi yang dipilih saat daftar; disimpan saat profil dilengkapi.
  final String? pendingPassword;

  /// True setelah OTP "lupa kata sandi" benar (boleh membuat sandi baru).
  final bool resetVerified;
}

class AuthController extends Notifier<AuthState> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  AuthState build() => const AuthState();

  Future<UserProfile?> restore() async {
    final user = await _repo.restoreSession();
    state = user == null
        ? const AuthState(status: AuthStatus.signedOut)
        : AuthState(status: AuthStatus.signedIn, user: user);
    return user;
  }

  Future<void> requestOtp(String email) async {
    final e = Validators.normalizeEmail(email);
    await _repo.sendOtp(e);
    state = AuthState(status: AuthStatus.signedOut, pendingEmail: e);
  }

  /// Daftar dengan email + kata sandi; mengirim OTP.
  Future<void> startSignUp(String email, String password) async {
    final e = Validators.normalizeEmail(email);
    await _repo.startSignUp(e);
    state = AuthState(
      status: AuthStatus.signedOut,
      pendingEmail: e,
      pendingPassword: password,
    );
  }

  Future<VerifyResult> signInWithPassword(String email, String password) async {
    final e = Validators.normalizeEmail(email);
    final result = await _repo.signInWithPassword(email: e, password: password);
    _apply(result, e);
    return result;
  }

  /// Lupa kata sandi, langkah 1: kirim OTP.
  Future<void> requestReset(String email) async {
    final e = Validators.normalizeEmail(email);
    await _repo.sendResetOtp(e);
    state = AuthState(status: AuthStatus.signedOut, pendingEmail: e);
  }

  /// Lupa kata sandi, langkah 2: periksa OTP.
  Future<VerifyResult> verifyReset(String code) async {
    final e = state.pendingEmail;
    if (e == null) {
      return const VerifyResult(VerifyOutcome.expired);
    }
    final result = await _repo.verifyResetOtp(email: e, code: code);
    if (result.outcome == VerifyOutcome.verified) {
      state = AuthState(
        status: AuthStatus.signedOut,
        pendingEmail: e,
        resetVerified: true,
      );
    }
    return result;
  }

  /// Lupa kata sandi, langkah 3: simpan kata sandi baru.
  Future<void> saveNewPassword(String newPassword) async {
    final e = state.pendingEmail;
    if (e == null || !state.resetVerified) {
      throw const AuthException(
        'Sesi pengaturan ulang berakhir. Ulangi dari awal.',
        code: 'no_pending',
      );
    }
    await _repo.resetPassword(email: e, newPassword: newPassword);
    state = const AuthState(status: AuthStatus.signedOut);
  }

  Future<void> resendOtp({bool reset = false}) async {
    final e = state.pendingEmail;
    if (e == null) {
      return;
    }
    if (reset) {
      await _repo.sendResetOtp(e);
    } else {
      await _repo.sendOtp(e);
    }
  }

  Future<VerifyResult> verifyOtp(String code) async {
    final e = state.pendingEmail;
    if (e == null) {
      return const VerifyResult(VerifyOutcome.expired);
    }
    final result = await _repo.verifyOtp(email: e, code: code);
    _apply(result, e);
    return result;
  }

  Future<VerifyResult> signInWithGoogle({required String email}) async {
    final e = Validators.normalizeEmail(email);
    final result = await _repo.signInWithGoogle(email: e);
    _apply(result, e);
    return result;
  }

  void _apply(VerifyResult result, String email) {
    switch (result.outcome) {
      case VerifyOutcome.existingUser:
        state = AuthState(status: AuthStatus.signedIn, user: result.user);
      case VerifyOutcome.newUser:
        state = AuthState(
          status: AuthStatus.signedOut,
          pendingEmail: email,
          pendingPassword: state.pendingPassword,
        );
      case VerifyOutcome.banned:
      case VerifyOutcome.suspended:
        state = AuthState(
          status: AuthStatus.signedOut,
          restriction: result.restriction,
        );
      default:
        break;
    }
  }

  Future<bool> isUsernameAvailable(String username) =>
      _repo.isUsernameAvailable(username);

  Future<void> completeProfile({
    required String username,
    required bool acceptedTerms,
    int? prodiId,
    String? bio,
    String? avatarPath,
    String? displayName,
    int? angkatan,
  }) async {
    final email = state.pendingEmail;
    if (email == null) {
      throw const AuthException(
        'Sesi pendaftaran berakhir. Silakan masuk ulang.',
        code: 'no_pending',
      );
    }
    final user = await _repo.completeProfile(
      email: email,
      username: username,
      acceptedTerms: acceptedTerms,
      prodiId: prodiId,
      bio: bio,
      avatarPath: avatarPath,
      displayName: displayName,
      angkatan: angkatan,
      password: state.pendingPassword,
    );
    state = AuthState(status: AuthStatus.signedIn, user: user);
  }

  /// Mengembalikan profil baru. Melempar [AuthException] bila ditolak.
  Future<UserProfile> updateProfile({
    required String username,
    int? prodiId,
    String? bio,
    String? avatarPath,
    String? displayName,
    String? coverPath,
  }) async {
    final current = state.user;
    if (current == null) {
      throw const AuthException('Silakan masuk dulu', code: 'not_found');
    }
    final user = await _repo.updateProfile(
      email: current.email,
      username: username,
      prodiId: prodiId,
      bio: bio,
      avatarPath: avatarPath,
      displayName: displayName,
      coverPath: coverPath,
    );
    state = AuthState(status: AuthStatus.signedIn, user: user);
    return user;
  }

  Future<void> deleteAccount() async {
    final current = state.user;
    if (current == null) {
      return;
    }
    await _repo.deleteAccount(current.email);
    state = const AuthState(status: AuthStatus.signedOut);
  }

  /// Batalkan pendaftaran yang belum selesai (kembali ke login).
  void cancelPending() => state = const AuthState(status: AuthStatus.signedOut);

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AuthState(status: AuthStatus.signedOut);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
