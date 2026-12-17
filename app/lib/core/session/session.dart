import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/user_profile.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../shared/models/app_user.dart';

/// Profil akun yang sedang masuk (null = belum masuk). Sumber tunggalnya
/// adalah [authControllerProvider]; Market, Chat, dan Notifikasi membaca dari
/// sini, jadi berganti akun langsung mengganti isi semua tab.
final currentProfileProvider = Provider<UserProfile?>(
  (ref) => ref.watch(authControllerProvider.select((s) => s.user)),
);

/// Pengguna yang sedang masuk dalam bentuk ringan untuk tampilan. Layar
/// fitur hanya dibuka setelah masuk (router menjaganya), jadi bentuk cadangan
/// untuk "belum masuk" hanya berlaku sesaat.
final currentUserProvider = Provider<AppUser>((ref) {
  final profile = ref.watch(currentProfileProvider);
  if (profile == null) {
    return const AppUser(id: '', name: 'Tamu', username: 'tamu');
  }
  return AppUser.fromProfile(profile);
});

/// Hanya id: dipakai repo/provider yang cukup dibangun ulang saat akun
/// berganti.
final currentUserIdProvider = Provider<String>(
  (ref) => ref.watch(currentProfileProvider.select((p) => p?.id ?? '')),
);

/// Peran akun saat ini.
final isModeratorProvider = Provider<bool>(
  (ref) => ref.watch(currentProfileProvider.select((p) => p?.isModerator ?? false)),
);

final isAdminProvider = Provider<bool>(
  (ref) => ref.watch(currentProfileProvider.select((p) => p?.isAdmin ?? false)),
);
