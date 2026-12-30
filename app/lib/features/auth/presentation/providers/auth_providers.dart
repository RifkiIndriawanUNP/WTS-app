import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/push_service.dart';
import '../../../../core/utils/validators.dart';
import '../../data/auth_repository.dart';
import '../../../../core/supabase/supabase_providers.dart';
import '../../data/supabase_auth_repository.dart';
import '../../domain/account_restriction.dart';
import '../../domain/user_profile.dart';

/// Online (Supabase). Preview/tes memakai `authRepositoryProvider.overrideWithValue(FakeAuthRepository())`.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(ref.watch(supabaseProvider)),
);

enum AuthStatus { unknown, signedOut, signedIn }

/// Alasan layar OTP dibuka.
enum OtpPurpose { signup, emailLogin, recovery }

class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.pendingEmail,
    this.restriction,
    this.pendingPassword,
    this.purpose = OtpPurpose.signup,
    this.recoveryUser,
  });

  /// Kata sandi yang baru diketik saat daftar (hanya di memori).
  final String? pendingPassword;

  final OtpPurpose purpose;

  /// Profil yang sudah lolos OTP lupa kata sandi, menunggu pilihan pengguna.
  final UserProfile? recoveryUser;

  final AuthStatus status;
  final UserProfile? user;

  /// Email yang sedang diverifikasi / didaftarkan (belum punya profil).
  final String? pendingEmail;

  /// Terisi bila akun ditangguhkan/diblokir (untuk layar pembatasan).
  final AccountRestriction? restriction;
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

  Future<VerifyResult> signIn(String email, String password) async {
    final e = Validators.normalizeEmail(email);
    final result = await _repo.signInWithPassword(email: e, password: password);
    // Akun yang belum sempat verifikasi: kirim kode baru.
    if (result.outcome == VerifyOutcome.needsOtp) {
      await _repo.sendOtp(e);
    }
    return _afterPassword(result, e, password);
  }

  Future<VerifyResult> register(String email, String password) async {
    final e = Validators.normalizeEmail(email);
    final result = await _repo.signUp(email: e, password: password);
    return _afterPassword(result, e, password);
  }

  Future<VerifyResult> _afterPassword(
    VerifyResult result,
    String email,
    String password,
  ) async {
    if (result.outcome == VerifyOutcome.needsOtp) {
      state = AuthState(
        status: AuthStatus.signedOut,
        pendingEmail: email,
        pendingPassword: password,
      );
    } else {
      _apply(result, email, password: password);
    }
    return result;
  }

  Future<void> requestOtp(
    String email, {
    OtpPurpose purpose = OtpPurpose.signup,
  }) async {
    final e = Validators.normalizeEmail(email);
    await _repo.sendOtp(e, createUser: purpose != OtpPurpose.recovery);
    state = AuthState(
      status: AuthStatus.signedOut,
      pendingEmail: e,
      purpose: purpose,
    );
  }

  Future<void> resendOtp() async {
    final e = state.pendingEmail;
    if (e == null) {
      return;
    }
    await _repo.sendOtp(e, createUser: state.purpose != OtpPurpose.recovery);
  }

  Future<VerifyResult> verifyOtp(String code) async {
    final e = state.pendingEmail;
    if (e == null) {
      return const VerifyResult(VerifyOutcome.expired);
    }
    final result = await _repo.verifyOtp(email: e, code: code);
    if (state.purpose == OtpPurpose.recovery &&
        result.outcome == VerifyOutcome.existingUser) {
      // Belum dianggap masuk sampai pengguna memilih di layar berikutnya.
      state = AuthState(
        status: AuthStatus.signedOut,
        pendingEmail: e,
        purpose: OtpPurpose.recovery,
        recoveryUser: result.user,
      );
    } else {
      _apply(result, e, password: state.pendingPassword);
    }
    return result;
  }

  void _apply(VerifyResult result, String email, {String? password}) {
    switch (result.outcome) {
      case VerifyOutcome.existingUser:
        state = AuthState(status: AuthStatus.signedIn, user: result.user);
      case VerifyOutcome.newUser:
        state = AuthState(
          status: AuthStatus.signedOut,
          pendingEmail: email,
          pendingPassword: password,
          purpose: state.purpose,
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

  /// Selesai dari lupa kata sandi. true = punya profil (langsung ke Home),
  /// false = masih harus melengkapi profil.
  bool finishRecovery() {
    final user = state.recoveryUser;
    if (user == null) {
      return false;
    }
    state = AuthState(status: AuthStatus.signedIn, user: user);
    return true;
  }

  Future<void> setPassword(String password) => _repo.setPassword(password);

  bool get hasPassword =>
      state.purpose != OtpPurpose.emailLogin &&
      (_repo.hasPassword || state.pendingPassword != null);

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
    String? password,
  }) async {
    final email = state.pendingEmail;
    if (email == null) {
      throw const AuthException(
        'Sesi pendaftaran berakhir. Silakan masuk ulang.',
        code: 'no_pending',
      );
    }
    // Selalu disimpan: bila email pernah didaftarkan tanpa diverifikasi,
    // server masih memegang kata sandi yang lama.
    if (password != null && password.isNotEmpty) {
      await _repo.setPassword(password);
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
    );
    state = AuthState(status: AuthStatus.signedIn, user: user);
  }

  /// Mengembalikan profil baru. Melempar [AuthException] bila ditolak.
  Future<UserProfile> updateProfile({
    required String username,
    int? prodiId,
    String? bio,
    String? avatarPath,
    int? angkatan,
    bool clearAngkatan = false,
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
      angkatan: angkatan,
      clearAngkatan: clearAngkatan,
    );
    state = AuthState(status: AuthStatus.signedIn, user: user);
    return user;
  }

  Future<UserProfile> setBanner(String? bannerPath) async {
    final current = state.user;
    if (current == null) {
      throw const AuthException('Silakan masuk dulu', code: 'not_found');
    }
    final user = await _repo.setBanner(
      email: current.email,
      bannerPath: bannerPath,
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
    // Hapus token push perangkat ini selagi masih login (RLS hanya mengizinkan
    // pemilik menghapus). Tidak boleh menghalangi keluar kalau gagal.
    try {
      await ref.read(pushServiceProvider).onBeforeSignOut();
    } catch (_) {}
    await _repo.signOut();
    state = const AuthState(status: AuthStatus.signedOut);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
