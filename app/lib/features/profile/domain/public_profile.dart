import '../../auth/domain/user_profile.dart';

/// Profil yang boleh dilihat pengguna lain (view `profiles_public`).
/// Email dan status akun tidak termasuk.
class PublicProfile {
  const PublicProfile({
    required this.username,
    required this.joinedAt,
    this.displayName,
    this.angkatan,
    this.prodiName,
    this.bio,
    this.avatarPath,
    this.bannerPath,
    this.isOfficial = false,
    this.role = UserRole.user,
  });

  final String username;

  /// Nama tampilan (opsional; akun lama belum punya).
  final String? displayName;

  /// Tahun angkatan, mis. 2022.
  final int? angkatan;

  /// Peran akun. Moderator/admin menampilkan lencana kecil di profil.
  final UserRole role;
  final DateTime joinedAt;
  final String? prodiName;
  final String? bio;
  final String? avatarPath;
  final String? bannerPath;
  final bool isOfficial;

  String get initials {
    final cleaned = username.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    if (cleaned.isEmpty) {
      return '?';
    }
    return cleaned.substring(0, cleaned.length >= 2 ? 2 : 1).toUpperCase();
  }
}
