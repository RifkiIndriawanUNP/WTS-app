import 'package:go_router/go_router.dart';
import 'package:wts/core/router/navigator_keys.dart';
import 'package:wts/features/notifications/presentation/notification_settings_page.dart';
import 'package:wts/features/notifications/presentation/notifications_page.dart';

/// Rute turunan tab /notifications (dipasang di bawah tab oleh `kAppTabs`).
final List<RouteBase> notificationSubRoutes = [
  GoRoute(
    path: 'settings',
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const NotificationSettingsPage(),
  ),
];

/// Rute lengkap /notifications untuk pratinjau fitur sendirian (`runFeaturePreview`).
final List<RouteBase> notificationRoutes = [
  GoRoute(
    path: '/notifications',
    builder: (context, state) => const NotificationsPage(),
    routes: notificationSubRoutes,
  ),
];
