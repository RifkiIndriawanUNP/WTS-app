import '../../features/auth/domain/user_profile.dart';
import '../widgets/avatar_style.dart';

/// Model pengguna ringan untuk tampilan (kartu, chat, notifikasi, Market).
///
/// Satu-satunya sumber datanya adalah daftar akun terpusat: akun contoh di
/// `lib/dummy/dummy_accounts.dart` (lewat [AppUserRegistry]) atau profil yang
/// sedang masuk ([AppUser.fromProfile]). Nanti diisi dari view
/// `profiles_public`.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    this.major,
    this.dmEnabled = true,
    this.online = false,
    this.role = UserRole.user,
    this.avatarPath,
    this.isOfficial = false,
  });

  factory AppUser.fromProfile(UserProfile p) => AppUser(
    id: p.id,
    name: (p.displayName ?? '').trim().isEmpty ? p.username : p.displayName!,
    username: p.username,
    major: p.prodiName,
    online: true,
    role: p.role,
    avatarPath: p.avatarPath,
  );

  final String id;
  final String name;
  final String username;
  final String? major;
  final bool dmEnabled;
  final bool online;
  final UserRole role;
  final String? avatarPath;
  final bool isOfficial;

  bool get isStaff => role != UserRole.user;
  bool get isAdmin => role == UserRole.admin;

  /// Inisial dari username, sama dengan di profil, linimasa, dan komentar.
  String get initials => AvatarStyle.initialsOf(username);
}

/// Pencarian pengguna yang dipasang sumber data (repo palsu: DummyDirectory,
/// backend: cache `profiles_public`). Dipasang sekali saat data dimuat.
abstract final class AppUserRegistry {
  static AppUser? Function(String id)? _byId;
  static AppUser? Function(String username)? _byUsername;
  static List<AppUser> Function()? _all;

  static void install({
    required AppUser? Function(String id) byId,
    required AppUser? Function(String username) byUsername,
    required List<AppUser> Function() all,
  }) {
    _byId = byId;
    _byUsername = byUsername;
    _all = all;
  }

  static AppUser? byId(String id) => _byId?.call(id);
  static AppUser? byUsername(String username) => _byUsername?.call(username);
  static List<AppUser> all() => _all?.call() ?? const [];
}

AppUser userById(String id) =>
    AppUserRegistry.byId(id) ??
    AppUser(id: id, name: 'Pengguna', username: 'pengguna');

AppUser? userByUsername(String username) =>
    AppUserRegistry.byUsername(username);
