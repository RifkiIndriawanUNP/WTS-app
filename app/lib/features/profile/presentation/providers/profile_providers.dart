import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../data/supabase_profile_repository.dart';
import '../../data/profile_repository.dart';
import '../../domain/public_profile.dart';

/// Online (Supabase). Preview memakai override berisi FakeProfileRepository.
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(ref.watch(supabaseProvider)),
);

/// Profil pengguna lain menurut username. Dimuat ulang dengan `ref.invalidate`.
final publicProfileProvider = FutureProvider.autoDispose
    .family<PublicProfile, String>(
      (ref, username) =>
          ref.read(profileRepositoryProvider).fetchProfile(username),
    );
