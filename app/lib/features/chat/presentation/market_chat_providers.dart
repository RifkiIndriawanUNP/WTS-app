import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/supabase/supabase_providers.dart';
import 'package:wts/features/chat/data/supabase_market_chat_repository.dart';
import 'package:wts/features/chat/domain/market_chat.dart';
import 'package:wts/features/chat/domain/market_chat_repository.dart';
import 'package:wts/features/market/presentation/market_providers.dart';

/// Online (Supabase). Preview memakai override berisi FakeMarketChatRepository
/// (lihat lib/main_preview.dart dan preview chat/market).
///
/// Dibangun ulang saat akun berganti supaya data akun lama tidak terbawa.
/// Setelah aksi yang mengubah status produk, cache Market disegarkan.
final marketChatRepositoryProvider = Provider<MarketChatRepository>((ref) {
  return SupabaseMarketChatRepository(
    ref.watch(supabaseProvider),
    meId: ref.watch(currentUserIdProvider),
    onProductChanged: (productId) {
      if (!ref.mounted) return;
      unawaited(
        ref
            .read(marketRepositoryProvider)
            .fetchProduct(productId)
            .then<void>((_) {})
            .catchError((_) {}),
      );
    },
  );
});

/// Chat negosiasi yang belum berisi pesan/tawaran (pembeli baru membuka dari
/// detail produk) tidak ditampilkan di daftar, untuk pembeli maupun penjual.
bool chatHasStarted(MarketChat c) =>
    c.status != MarketChatStatus.negotiating ||
    c.offers.isNotEmpty ||
    c.messages.any((m) => !m.isSystem);

final marketChatsProvider = StreamProvider<List<MarketChat>>(
  (ref) => ref
      .watch(marketChatRepositoryProvider)
      .watchChats()
      .map((l) => l.where(chatHasStarted).toList()),
);

final marketChatProvider = StreamProvider.family<MarketChat?, String>(
  (ref, id) => ref.watch(marketChatRepositoryProvider).watchChat(id),
);
