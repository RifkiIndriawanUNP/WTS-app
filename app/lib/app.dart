// Aplikasi utama (dipakai main.dart), terhubung ke Supabase lewat provider
// repository di tiap fitur.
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
import 'core/theme/dark_filter.dart';
import 'features/auth/auth_routes.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/notifications/presentation/notifications_page.dart' show openAppRoute;
import 'features/profile/presentation/providers/profile_settings_providers.dart';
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
    // Mode gelap: pilihan Tema di Pengaturan dibaca di buildWithThemeMode
    // (core/theme/dark_filter.dart), yang membungkus seluruh aplikasi.
    return MaterialApp.router(
      title: 'WTS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      routerConfig: _router,
      locale:
          ref.watch(profileSettingsProvider.select((s) => s.language)) ==
              AppLanguage.en
          ? const Locale('en')
          : const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => buildWithThemeMode(
        context,
        ref,
        LiquidBackground(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}
