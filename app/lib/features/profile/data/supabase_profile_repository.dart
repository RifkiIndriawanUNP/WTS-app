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

  @override
  Future<PublicProfile> fetchProfile(String username) async {
    try {
      final r = await _client
          .from('profiles_public')
          .select(
            'username, avatar_path, banner_path, prodi_name, bio, created_at, '
            'angkatan, is_official, staff_role',
          )
          .eq('username', username)
          .maybeSingle();
      if (r == null) {
        throw const ProfileException(
          'Pengguna tidak ditemukan',
          code: 'not_found',
        );
      }
      return PublicProfile(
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
    } on ProfileException {
      rethrow;
    } catch (_) {
      throw const ProfileException(
        'Gagal memuat profil. Periksa koneksimu.',
        code: 'network',
      );
    }
  }
}
