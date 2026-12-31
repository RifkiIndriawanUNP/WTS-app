import 'package:wts/core/router/tab_reselect.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_routes.dart';
import '../../features/chat/chat_routes.dart';
import '../../features/chat/presentation/chat_list_page.dart';
import '../../features/market/market_routes.dart';
import '../../features/market/presentation/market_page.dart';
import '../../features/notifications/notifications_routes.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/timeline/presentation/screens/home_tab.dart';

/// Rute tab utama.
abstract final class AppRoutes {
  static const String home = AuthRoutes.home;
  static const String market = '/market';
  static const String chat = '/chat';
  static const String notifications = '/notifications';
  static const String profile = '/profile';
}

/// Satu tab pada navigasi bawah. Urutan [kAppTabs] = urutan ikon di navbar
/// (lihat `GlassNavBar.items`: Home, Market, Chat, Notif, Profil).
class AppTab {
  const AppTab({
    required this.path,
    required this.builder,
    this.edgeToEdge = false,
    this.routes = const [],
  });

  final String path;
  final Widget Function(BuildContext context, GoRouterState state) builder;

  /// true = layar menggambar sendiri sampai ke bawah status bar (mis. sampul
  /// profil); shell tidak memberi SafeArea atas.
  final bool edgeToEdge;

  /// Rute turunan tab (detail, pencarian, ruang chat, dst). Halaman ini
  /// memakai `parentNavigatorKey: rootNavigatorKey` sehingga tampil layar penuh
  /// tanpa navigasi bawah.
  final List<RouteBase> routes;
}

/// Semua tab sudah memakai layar aslinya. Menambah rute di dalam sebuah fitur
/// cukup lewat daftar `routes` fitur itu (market_routes.dart, chat_routes.dart,
/// notifications_routes.dart); tidak perlu mengubah router.
final List<AppTab> kAppTabs = [
  AppTab(path: AppRoutes.home, builder: (c, s) => const HomeTab()),
  AppTab(
    path: AppRoutes.market,
    edgeToEdge: true,
    builder: (c, s) => const MarketPage(),
    routes: marketSubRoutes,
  ),
  AppTab(
    path: AppRoutes.chat,
    edgeToEdge: true,
    builder: (c, s) => const ScrollTopOnReselect(tab: 2, child: ChatListPage()),
    routes: chatSubRoutes,
  ),
  AppTab(
    path: AppRoutes.notifications,
    edgeToEdge: true,
    builder: (c, s) => const ScrollTopOnReselect(tab: 3, child: NotificationsPage()),
    routes: notificationSubRoutes,
  ),
  // Kartu Favorit, Transaksi aktif, dan tombol Chat di Profil membuka fitur
  // aslinya secara otomatis (lihat ProfileScreen).
  AppTab(
    path: AppRoutes.profile,
    edgeToEdge: true,
    builder: (c, s) => const ScrollTopOnReselect(tab: 4, child: ProfileScreen()),
  ),
];
