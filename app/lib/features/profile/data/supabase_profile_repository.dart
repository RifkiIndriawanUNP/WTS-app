import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/supabase/storage_urls.dart';
import '../../auth/domain/user_profile.dart' show UserRole;
import '../domain/public_profile.dart';
import 'profile_repository.dart';

/// Profil orang lain dari view `profiles_public` (tanpa email/status akun).
/// Angkatan, lencana resmi, dan peran staf berasal dari migrasi 0006.
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final sb.SupabaseClient _client;

  static const _cols =
      'username, avatar_path, banner_path, prodi_name, bio, created_at, '
      'angkatan, is_official, staff_role';

  @override
  Future<PublicProfile> fetchProfile(String username) async {
    try {
      final r = await _client
          .from('profiles_public')
          .select(_cols)
          .eq('username', username)
          .maybeSingle();
      if (r == null) {
        throw const ProfileException(
          'Pengguna tidak ditemukan',
          code: 'not_found',
        );
      }
      return _profile(r);
    } on ProfileException {
      rethrow;
    } catch (_) {
      throw const ProfileException(
        'Gagal memuat profil. Periksa koneksimu.',
        code: 'network',
      );
    }
  }

  @override
  Future<List<PublicProfile>> searchUsers(String query, {int limit = 30}) async {
    final text = query.trim().replaceFirst('@', '');
    // Karakter di luar username (spasi, %, koma, dst.) tidak mungkin cocok.
    if (!RegExp(r'^[A-Za-z0-9_.]+$').hasMatch(text)) return const [];
    // "_" adalah wildcard pada LIKE, jadi di-escape.
    final like = text.replaceAll('_', r'\_');
    final me = _client.auth.currentUser?.id;

    Future<List<Map<String, dynamic>>> find(String pattern) {
      var q = _client
          .from('profiles_public')
          .select(_cols)
          .ilike('username', pattern);
      if (me != null) q = q.neq('id', me);
      return q.order('username', ascending: true).limit(limit);
    }

    try {
      // Awalan dulu (yang persis sama ikut di sini), lalu yang mengandung.
      final rows = [...await find('$like%')];
      if (rows.length < limit) rows.addAll(await find('%$like%'));
      final seen = <String>{};
      return [
        for (final r in rows)
          if (seen.add(r['username'] as String)) _profile(r),
      ].take(limit).toList();
    } catch (_) {
      throw const ProfileException(
        'Gagal mencari orang. Periksa koneksimu.',
        code: 'network',
      );
    }
  }

  PublicProfile _profile(Map<String, dynamic> r) => PublicProfile(
    username: r['username'] as String,
    joinedAt: DateTime.parse(r['created_at'] as String).toLocal(),
    prodiName: r['prodi_name'] as String?,
    bio: r['bio'] as String?,
    angkatan: (r['angkatan'] as num?)?.toInt(),
    isOfficial: r['is_official'] as bool? ?? false,
    role: switch (r['staff_role']) {
      'admin' => UserRole.admin,
      'moderator' => UserRole.moderator,
      _ => UserRole.user,
    },
    avatarPath: avatarUrl(_client, r['avatar_path'] as String?),
    bannerPath: avatarUrl(_client, r['banner_path'] as String?),
  );
}
