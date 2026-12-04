import 'package:go_router/go_router.dart';

import '../../features/auth/auth_routes.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';

/// Awalan path yang butuh akun (tab utama, detail Market/Chat, moderasi).
const List<String> _kProtected = [
  '/home',
  '/market',
  '/chat',
  '/notifications',
  '/profile',
  '/moderation',
];

/// Penjaga login untuk router utama (fungsi murni agar mudah dites).
///
///  - Belum masuk -> semua halaman fitur dialihkan ke layar masuk.
///  - Masih memuat sesi (`unknown`) -> dibiarkan; splash yang memutuskan.
///  - Layar moderasi hanya untuk moderator/admin; selain itu kembali ke Home.
String? appAuthRedirect(AuthState auth, GoRouterState state) =>
    authRedirectFor(auth, state.uri.path);

/// Inti penjaga untuk satu [path] (dipisah agar bisa dites tanpa router).
String? authRedirectFor(AuthState auth, String path) {
  final protected = _kProtected.any((p) => path == p || path.startsWith('$p/'));
  if (!protected) {
    return null;
  }
  switch (auth.status) {
    case AuthStatus.unknown:
      return null;
    case AuthStatus.signedOut:
      return AuthRoutes.login;
    case AuthStatus.signedIn:
      final isModeratorPath = path == '/moderation' || path.startsWith('/moderation/');
      if (isModeratorPath && !(auth.user?.isModerator ?? false)) {
        return AuthRoutes.home;
      }
      return null;
  }
}
