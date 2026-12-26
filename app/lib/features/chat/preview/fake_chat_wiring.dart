import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/features/chat/data/fake_market_chat_repository.dart';
import 'package:wts/features/chat/domain/market_chat_repository.dart';
import 'package:wts/features/market/data/fake_market_repository.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/features/notifications/data/fake_notification_repository.dart';
import 'package:wts/features/notifications/presentation/notification_providers.dart';

/// Chat market palsu untuk preview (`overrideWith(buildFakeMarketChat)`).
/// Hanya untuk preview/tes: aplikasi sungguhan memakai Supabase. Butuh
/// marketRepositoryProvider yang juga di-override dengan FakeMarketRepository.
MarketChatRepository buildFakeMarketChat(Ref ref) {
  final me = ref.watch(currentUserIdProvider);
  return FakeMarketChatRepository(
    market: ref.read(marketRepositoryProvider) as FakeMarketRepository,
    meId: me,
    onNotify: (type, category, title, body, actorId, route) {
      final repo = ref.read(notificationRepositoryProvider);
      if (repo is FakeNotificationRepository) {
        repo.add(
          type: type,
          category: category,
          title: title,
          body: body,
          recipientId: me,
          actorId: actorId,
          route: route,
        );
      }
    },
  );
}
