// Aplikasi utama (dipakai main.dart). Router dan tema sama dengan preview.
// Repository masih Fake*: ganti satu per satu di provider masing-masing
// begitu implementasi Supabase-nya siap.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'core/router/auth_guard.dart';
import 'core/router/navigator_keys.dart';
import 'core/services/push_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_routes.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/notifications/presentation/notifications_page.dart' show openAppRoute;
import 'shared/widgets/widgets.dart';

class WtsApp extends ConsumerStatefulWidget {
  const WtsApp({super.key});

  @override
  ConsumerState<WtsApp> createState() => _WtsAppState();
}

/// Memberi tahu router bahwa status login berubah (agar penjaga dijalankan
/// ulang, mis. setelah keluar atau akun diblokir).
class _AuthRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

class _WtsAppState extends ConsumerState<WtsApp> {
  final _AuthRefresh _refresh = _AuthRefresh();
  late final GoRouter _router = buildAppRouter(
    refreshListenable: _refresh,
    redirect: (context, state) =>
        appAuthRedirect(ref.read(authControllerProvider), state),
  );

  @override
  void initState() {
    super.initState();
    final push = ref.read(pushServiceProvider);
    push.onOpenRoute = (route) {
      final ctx = rootNavigatorKey.currentContext;
      if (ctx == null) return;
      try {
        openAppRoute(ctx, route);
      } catch (_) {
        // Rute tidak dikenal: abaikan.
      }
    };
    ref.listenManual(authControllerProvider, (prev, next) {
      _refresh.ping();
      final was = prev?.status == AuthStatus.signedIn;
      final now = next.status == AuthStatus.signedIn;
      if (!was && now) unawaited(push.onSignedIn());
      if (was && !now) unawaited(push.onSignedOut());
    });
    // Di web, memuat ulang halaman (F5) atau membuka tautan langsung memulai
    // aplikasi di rute selain splash, sehingga sesi tidak pernah dipulihkan.
    // Bila itu terjadi, pulihkan sesi di sini (splash tetap memulihkan sendiri).
    if (ref.read(authControllerProvider).status == AuthStatus.unknown &&
        _router.routeInformationProvider.value.uri.path != AuthRoutes.splash) {
      unawaited(ref.read(authControllerProvider.notifier).restore());
    }
  }

  @override
  void dispose() {
    _refresh.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Tema gelap belum didukung (palet UI saat ini terang). Saklar "Mode
    // gelap" di Pengaturan sudah menyimpan pilihan di appThemeModeProvider;
    // sambungkan ke `themeMode` setelah palet gelap siap.
    return MaterialApp.router(
      title: 'WTS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      routerConfig: _router,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) =>
          LiquidBackground(child: child ?? const SizedBox.shrink()),
    );
  }
}
