import 'package:wts/core/preview/preview_runner.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/features/chat/chat_routes.dart';
import 'package:wts/features/chat/data/fake_dm_repository.dart';
import 'package:wts/features/chat/preview/fake_chat_wiring.dart';
import 'package:wts/features/chat/presentation/dm_providers.dart';
import 'package:wts/features/chat/presentation/market_chat_providers.dart';
import 'package:wts/features/market/data/fake_market_repository.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/features/auth/presentation/providers/auth_providers.dart';
import 'package:wts/features/market/market_routes.dart';

/// flutter run -d edge -t lib/features/chat/preview/chat_preview.dart
void main() {
  runFeaturePreview(
    initialLocation: '/chat',
    // marketRoutes ikut dipasang karena kartu produk di chat membuka detail.
    routes: [...chatRoutes, ...marketRoutes],
    overrides: [
      marketRepositoryProvider.overrideWith(
        (ref) => FakeMarketRepository(
          meId: () => ref.read(authControllerProvider).user?.id ?? '',
        ),
      ),
      marketChatRepositoryProvider.overrideWith(buildFakeMarketChat),
      dmRepositoryProvider.overrideWith(
        (ref) => FakeDmRepository(meId: ref.watch(currentUserIdProvider)),
      ),
    ],
  );
}
