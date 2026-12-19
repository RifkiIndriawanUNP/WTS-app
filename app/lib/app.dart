// Aplikasi utama (dipakai main.dart). Router dan tema sama dengan preview.
// Repository masih Fake*: ganti satu per satu di provider masing-masing
// begitu implementasi Supabase-nya siap.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'core/router/auth_guard.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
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
    ref.listenManual(authControllerProvider, (prev, next) => _refresh.ping());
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
