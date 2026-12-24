import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';

import '../../dummy/dummy.dart';
import '../../features/auth/data/fake_auth_repository.dart';
import '../../features/auth/domain/user_profile.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/moderation/presentation/providers/report_providers.dart';
import '../../features/notifications/preview/fake_notification_wiring.dart';
import '../../features/notifications/presentation/notification_providers.dart';
import '../../features/profile/presentation/providers/profile_providers.dart';
import '../../shared/widgets/widgets.dart';
import '../router/navigator_keys.dart';
import '../theme/app_theme.dart';

/// Akun yang otomatis "masuk" di pratinjau fitur tunggal (data contoh
/// terpusat di lib/dummy). Ganti username untuk mencoba akun lain, mis.
/// `admin` untuk melihat alat moderasi.
const String kPreviewUsername = 'preview_user';

class _SignedInAuth extends FakeAuthRepository {
  @override
  Future<UserProfile?> restoreSession() async =>
      DummyDirectory.instance.byUsername(kPreviewUsername)?.toUserProfile();
}

/// Jalankan SATU fitur saja (tanpa tab lain) dengan akun contoh yang sudah
/// masuk. Rute lain yang dibuka fitur itu dipasang lewat [routes].
void runFeaturePreview({
  required String initialLocation,
  required List<RouteBase> routes,
  List<Override> overrides = const [],
}) {
  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(_SignedInAuth()),
        notificationRepositoryProvider.overrideWith(buildFakeNotifications),
        reportRepositoryProvider.overrideWith(buildFakeReportRepository),
        adminToolsRepositoryProvider.overrideWith(buildFakeAdminTools),
        blockRepositoryProvider.overrideWith(buildFakeBlocks),
        ...overrides,
      ],
      child: _PreviewHost(initialLocation: initialLocation, routes: routes),
    ),
  );
}

class _PreviewHost extends ConsumerStatefulWidget {
  const _PreviewHost({required this.initialLocation, required this.routes});

  final String initialLocation;
  final List<RouteBase> routes;

  @override
  ConsumerState<_PreviewHost> createState() => _PreviewHostState();
}

class _PreviewHostState extends ConsumerState<_PreviewHost> {
  bool _ready = false;
  late final GoRouter _router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: widget.initialLocation,
    routes: widget.routes,
  );

  @override
  void initState() {
    super.initState();
    ref.read(authControllerProvider.notifier).restore().then((_) {
      if (mounted) {
        setState(() => _ready = true);
      }
    });
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'WTS (pratinjau fitur)',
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
      builder: (context, child) => LiquidBackground(
        child: _ready
            ? (child ?? const SizedBox.shrink())
            : const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
