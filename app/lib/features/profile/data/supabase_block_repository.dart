import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/supabase/storage_urls.dart';
import 'block_repository.dart';

/// Blokir lewat tabel `blocks` (RLS: hanya pemblokir). Nama dan foto akun
/// diambil dari view `profiles_public` (tanpa kolom sensitif).
class SupabaseBlockRepository implements BlockRepository {
  SupabaseBlockRepository(this._client);

  final sb.SupabaseClient _client;

  String get _me {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const BlockException('Kamu belum masuk.', code: 'network');
    }
    return id;
  }

  Future<String> _idOf(String username) async {
    final r = await _client
        .from('profiles_public')
        .select('id')
        .eq('username', username)
        .maybeSingle();
    if (r == null) {
      throw const BlockException('Pengguna tidak ditemukan.', code: 'not_found');
    }
    return '${r['id']}';
  }

  @override
  Future<List<BlockedUser>> fetchBlocked() async {
    try {
      final rows = await _client
          .from('blocks')
          .select('blocked_id, created_at')
          .eq('blocker_id', _me)
          .order('created_at', ascending: false);
      if (rows.isEmpty) {
        return const [];
      }
      final ids = [for (final r in rows) '${r['blocked_id']}'];
      final profiles = await _client
          .from('profiles_public')
          .select('id, username, avatar_path')
          .inFilter('id', ids);
      return blockedUsersFromRows(
        rows,
        profiles,
        avatarOf: (p) => avatarUrl(_client, p),
      );
    } on BlockException {
      rethrow;
    } catch (_) {
      throw const BlockException(
        'Gagal memuat daftar blokir. Periksa koneksimu.',
        code: 'network',
      );
    }
  }

  @override
  Future<void> block(String username) async {
    try {
      final id = await _idOf(username);
      await _client.from('blocks').insert({'blocker_id': _me, 'blocked_id': id});
    } on BlockException {
      rethrow;
    } on sb.PostgrestException catch (e) {
      if (e.code == '23505') {
        return; // sudah diblokir: anggap berhasil
      }
      throw const BlockException('Gagal memblokir. Coba lagi.', code: 'network');
    } catch (_) {
      throw const BlockException('Gagal memblokir. Periksa koneksimu.', code: 'network');
    }
  }

  @override
  Future<void> unblock(String username) async {
    try {
      final id = await _idOf(username);
      await _client
          .from('blocks')
          .delete()
          .eq('blocker_id', _me)
          .eq('blocked_id', id);
    } on BlockException {
      rethrow;
    } catch (_) {
      throw const BlockException(
        'Gagal membuka blokir. Periksa koneksimu.',
        code: 'network',
      );
    }
  }
}

/// Gabungkan baris `blocks` (urut terbaru) dengan profil publiknya.
/// Akun yang profilnya tidak lagi tampil (mis. dihapus) dilewati.
List<BlockedUser> blockedUsersFromRows(
  List<Map<String, dynamic>> blocks,
  List<Map<String, dynamic>> profiles, {
  String? Function(String? path)? avatarOf,
}) {
  final byId = {for (final p in profiles) '${p['id']}': p};
  return [
    for (final b in blocks)
      if (byId['${b['blocked_id']}'] case final p?)
        BlockedUser(
          username: '${p['username']}',
          avatarPath: avatarOf == null
              ? p['avatar_path'] as String?
              : avatarOf(p['avatar_path'] as String?),
          blockedAt: b['created_at'] == null
              ? null
              : DateTime.tryParse('${b['created_at']}')?.toLocal(),
        ),
  ];
}
