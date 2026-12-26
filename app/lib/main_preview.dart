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
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'core/router/auth_guard.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/fake_auth_repository.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'core/session/session.dart';
import 'features/chat/data/fake_dm_repository.dart';
import 'features/chat/preview/fake_chat_wiring.dart';
import 'features/chat/presentation/dm_providers.dart';
import 'features/chat/presentation/market_chat_providers.dart';
import 'features/comments/data/fake_comment_repository.dart';
import 'features/comments/presentation/providers/comment_providers.dart';
import 'features/market/data/fake_market_repository.dart';
import 'features/market/presentation/market_providers.dart';
import 'features/moderation/presentation/providers/report_providers.dart';
import 'features/notifications/preview/fake_notification_wiring.dart';
import 'features/notifications/presentation/notification_providers.dart';
import 'features/profile/data/fake_profile_repository.dart';
import 'features/profile/domain/prodi.dart';
import 'features/profile/presentation/providers/profile_providers.dart';
import 'features/timeline/data/fake_post_repository.dart';
import 'features/timeline/presentation/providers/feed_providers.dart';
import 'shared/widgets/widgets.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        prodiListProvider.overrideWith((ref) async => kFakeProdi),
      dmRepositoryProvider.overrideWith(
        (ref) => FakeDmRepository(meId: ref.watch(currentUserIdProvider)),
      ),
        marketRepositoryProvider.overrideWith(
          (ref) => FakeMarketRepository(
            meId: () => ref.read(authControllerProvider).user?.id ?? '',
          ),
        ),
        marketChatRepositoryProvider.overrideWith(buildFakeMarketChat),
        notificationRepositoryProvider.overrideWith(buildFakeNotifications),
        reportRepositoryProvider.overrideWith(buildFakeReportRepository),
        adminToolsRepositoryProvider.overrideWith(buildFakeAdminTools),
        blockRepositoryProvider.overrideWith(buildFakeBlocks),
        commentRepositoryProvider.overrideWith((ref) {
          final posts = ref.read(postRepositoryProvider);
          return FakeCommentRepository(
            postLookup: (id) => posts.getPost(id),
            currentUser: () => ref.read(authControllerProvider).user,
            onCountChanged: posts.applyCommentDelta,
          );
        }),
        profileRepositoryProvider.overrideWith(
          (ref) => FakeProfileRepository(
            currentUser: () => ref.read(authControllerProvider).user,
          ),
        ),
        postRepositoryProvider.overrideWith(
          (ref) => FakePostRepository(
            currentUser: () => ref.read(authControllerProvider).user,
          ),
        ),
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
    // Tema gelap belum didukung (palet UI saat ini terang). Saklar "Mode
    // gelap" di Pengaturan sudah menyimpan pilihan di appThemeModeProvider;
    // sambungkan ke `themeMode` setelah palet gelap siap.
    return MaterialApp.router(
      title: 'WTS (preview)',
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
