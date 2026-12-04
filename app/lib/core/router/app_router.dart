import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_routes.dart';
import '../../features/moderation/moderation_routes.dart';
import 'app_tabs.dart';
import 'main_shell.dart';
import 'nav_collapse.dart';
import 'navigator_keys.dart';

/// Router utama: rute masuk (auth) + kerangka 5 tab ([MainShell]) + layar
/// moderasi (khusus moderator/admin).
///
/// Halaman detail fitur (barang, ruang chat, pencarian) ada di bawah tab
/// masing-masing dan tampil layar penuh lewat [rootNavigatorKey].
///
/// [redirect] + [refreshListenable]: penjaga login. Dipasang aplikasi agar
/// halaman fitur tidak bisa dibuka tanpa akun (lihat `main_preview.dart`).
/// [extraRoutes]: rute tambahan fitur lain tanpa mengubah file ini.
GoRouter buildAppRouter({
  String initialLocation = AuthRoutes.splash,
  List<RouteBase> extraRoutes = const [],
  String? Function(BuildContext context, GoRouterState state)? redirect,
  Listenable? refreshListenable,
}) {
  // Satu pengamat per tab: tahu kapan ada halaman penuh di atas tab itu.
  final observers = [for (final _ in kAppTabs) BranchDepthObserver()];
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    redirect: redirect,
    refreshListenable: refreshListenable,
    routes: [
      ...authRoutes,
      ...moderationRoutes,
      ...extraRoutes,
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(
          navigationShell: shell,
          nestedDepths: [for (final o in observers) o.depth],
        ),
        branches: [
          for (var i = 0; i < kAppTabs.length; i++)
            StatefulShellBranch(
              observers: [observers[i]],
              routes: [
                GoRoute(
                  path: kAppTabs[i].path,
                  builder: kAppTabs[i].builder,
                  routes: kAppTabs[i].routes,
                ),
              ],
            ),
        ],
      ),
    ],
  );
}
