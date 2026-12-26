import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../data/block_repository.dart';
import '../../data/fake_block_repository.dart';
import '../../data/supabase_block_repository.dart';
import '../../data/supabase_profile_repository.dart';
import '../../data/profile_repository.dart';
import '../../domain/prodi.dart';
import '../../domain/public_profile.dart';

/// Online (Supabase). Preview memakai override berisi FakeProfileRepository.
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(ref.watch(supabaseProvider)),
);

/// Blokir antar-pengguna. Online (Supabase); preview memakai
/// `blockRepositoryProvider.overrideWith(buildFakeBlocks)`.
final blockRepositoryProvider = Provider<BlockRepository>(
  (ref) => SupabaseBlockRepository(ref.watch(supabaseProvider)),
);

BlockRepository buildFakeBlocks(Ref ref) => FakeBlockRepository(
  initial: const [BlockedUser(username: 'akun_iseng')],
);

/// Daftar akun yang kublokir. Muat ulang dengan `ref.invalidate`.
final blockedUsersProvider = FutureProvider.autoDispose<List<BlockedUser>>(
  (ref) => ref.read(blockRepositoryProvider).fetchBlocked(),
);

/// Daftar program studi dari tabel `prodi` (urut id; "Lainnya" paling akhir).
/// Preview memakai override berisi kFakeProdi. Bila gagal dimuat, pemanggil
/// memanggil `ref.invalidate(prodiListProvider)` agar bisa dicoba lagi.
final prodiListProvider = FutureProvider<List<Prodi>>((ref) async {
  final rows = await ref
      .watch(supabaseProvider)
      .from('prodi')
      .select('id, name')
      .order('id');
  return [
    for (final r in rows)
      Prodi((r['id'] as num).toInt(), r['name'] as String),
  ];
});

/// Profil pengguna lain menurut username. Dimuat ulang dengan `ref.invalidate`.
final publicProfileProvider = FutureProvider.autoDispose
    .family<PublicProfile, String>(
      (ref, username) =>
          ref.read(profileRepositoryProvider).fetchProfile(username),
    );
