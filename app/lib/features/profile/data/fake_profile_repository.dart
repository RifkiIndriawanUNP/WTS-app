import '../../../dummy/dummy.dart';
import '../../auth/domain/user_profile.dart';
import '../domain/public_profile.dart';
import 'profile_repository.dart';

/// Profil contoh. Datanya dari akun di `lib/dummy/dummy_accounts.dart` (sama
/// dengan yang dipakai postingan, komentar, dan moderasi), jadi setiap penulis
/// yang terlihat di Home pasti punya profil.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({
    required this.currentUser,
    this.latency = const Duration(milliseconds: 400),
    DummyDirectory? directory,
  }) : _dir = directory ?? DummyDirectory.instance;

  final UserProfile? Function() currentUser;
  final Duration latency;
  final DummyDirectory _dir;

  /// Isi `true` untuk menguji tampilan error.
  bool failNext = false;

  @override
  Future<PublicProfile> fetchProfile(String username) async {
    await Future<void>.delayed(latency);
    if (failNext) {
      failNext = false;
      throw const ProfileException(
        'Gagal memuat profil. Periksa koneksimu.',
        code: 'network',
      );
    }
    final me = currentUser();
    if (me != null && me.username == username) {
      return PublicProfile(
        username: me.username,
        displayName: me.displayName,
        angkatan: me.angkatan,
        joinedAt: me.createdAt,
        prodiName: me.prodiName,
        bio: me.bio,
        avatarPath: me.avatarPath,
        bannerPath: me.bannerPath,
        isOfficial: _dir.byUsername(me.username)?.isOfficial ?? false,
        role: me.role,
      );
    }
    final found = _dir.byUsername(username);
    // Akun yang diblokir tidak tampil bagi pengguna biasa.
    final hidden =
        found != null &&
        _dir.statusOf(found.id) == AccountStatus.banned &&
        !(me?.isModerator ?? false);
    if (found == null || hidden) {
      throw const ProfileException(
        'Pengguna tidak ditemukan',
        code: 'not_found',
      );
    }
    return found.toPublicProfile();
  }
}
