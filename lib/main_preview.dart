// Pintu masuk PREVIEW (tanpa Supabase/Docker). Jalankan dari app/:
//   flutter run -d edge -t lib/main_preview.dart
//
// Seluruh app berjalan di atas data contoh di lib/dummy/ (akun, postingan,
// komentar, barang Market, chat, notifikasi, moderasi). Akun uji dan cara
// masuk: docs/DUMMY_DATA.md.
//
// Semua tab (Home, Market, Chat, Notifikasi, Profil) sudah terpasang di
// core/router/app_tabs.dart. Halaman fitur dijaga login lewat
// core/router/auth_guard.dart.
import 'core/theme/dark_filter.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'core/router/auth_guard.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/fake_auth_repository.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/profile/presentation/providers/profile_settings_providers.dart';
import 'shared/widgets/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await WtsLogo.warmUp();
  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      ],
      child: const _PreviewApp(),
    ),
  );
}

class _PreviewApp extends ConsumerStatefulWidget {
  const _PreviewApp();

  @override
  ConsumerState<_PreviewApp> createState() => _PreviewAppState();
}

/// Memberi tahu router bahwa status login berubah (agar penjaga dijalankan
/// ulang, mis. setelah keluar atau akun diblokir).
class _AuthRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

class _PreviewAppState extends ConsumerState<_PreviewApp> {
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
    // Mode gelap: pilihan Tema di Pengaturan dibaca di buildWithThemeMode
    // (core/theme/dark_filter.dart), yang membungkus seluruh aplikasi.
    return MaterialApp.router(
      title: 'WTS (preview)',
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
