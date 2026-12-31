import '../../auth/domain/user_profile.dart';
import '../domain/moderation_action.dart';
import '../domain/report.dart';

/// Ringkasan status moderasi seorang akun (untuk alat moderator/admin).
class UserModerationInfo {
  const UserModerationInfo({
    required this.username,
    required this.role,
    required this.status,
    required this.violations,
    this.suspendedUntil,
    this.mutedUntil,
  });

  final String username;
  final UserRole role;
  final AccountStatus status;
  final int violations;
  final DateTime? suspendedUntil;
  final DateTime? mutedUntil;

  bool get isMuted => mutedUntil != null;
  bool get isRestricted => status != AccountStatus.active;
}

/// Tindakan LANGSUNG moderator/admin dari menu titik tiga (tanpa menunggu
/// laporan): takedown postingan, hapus komentar, peringatan, bisukan,
/// suspend, blokir, dan melihat identitas penulis anonim.
///
/// Kontrak backend: RPC `staff_act` (konten/akun), `admin_restore_user` dan
/// `admin_reveal_author`, yang memeriksa peran di server (moderator: konten,
/// peringatan, suspend 3 hari; admin: + suspend lama, blokir, identitas)
/// dan menulis audit. Kode galat: `forbidden`, `invalid`, `not_found`,
/// `own_content`, `unsupported`.
abstract class AdminToolsRepository {
  /// Tindakan pada konten [target] (post/komentar) beserta penulisnya.
  /// Mengembalikan true bila konten ikut disembunyikan.
  Future<bool> actOnContent({
    required ReportTarget target,
    required String targetId,
    required ModerationAction action,
    String? reason,
  });

  /// Tindakan langsung pada akun (mis. dari profil).
  Future<void> actOnUser({
    required String username,
    required ModerationAction action,
    String? reason,
  });

  /// Cabut suspend/blokir/bisu sebuah akun (khusus admin).
  Future<void> restoreUser({required String username, String? reason});

  /// Buka username penulis konten anonim (khusus admin, tercatat di audit).
  Future<String> revealAuthor({
    required ReportTarget target,
    required String targetId,
  });

  Future<UserModerationInfo> userInfo(String username);

  /// Naikkan peran akun jadi moderator atau admin (khusus admin, tercatat audit).
  Future<void> promote({required String username, required UserRole role});
}
