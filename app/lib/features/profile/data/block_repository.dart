/// Akun yang diblokir oleh pengguna ini.
class BlockedUser {
  const BlockedUser({
    required this.username,
    this.avatarPath,
    this.blockedAt,
  });

  final String username;
  final String? avatarPath;
  final DateTime? blockedAt;
}

/// Kesalahan blokir. Kode: `not_found`, `network`.
class BlockException implements Exception {
  const BlockException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'BlockException($code): $message';
}

/// Blokir antar-pengguna (tabel `blocks`, aturan RLS: hanya pemblokir yang
/// melihat/mengubah barisnya). Server menyembunyikan konten dan menolak
/// chat/tawaran di antara dua akun yang saling blokir.
abstract class BlockRepository {
  Future<List<BlockedUser>> fetchBlocked();

  Future<void> block(String username);

  Future<void> unblock(String username);
}
