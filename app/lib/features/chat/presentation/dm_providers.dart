import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/features/chat/data/fake_dm_repository.dart';
import 'package:wts/features/chat/domain/dm.dart';

/// Sementara memakai repository palsu. Nanti diganti implementasi Supabase.
///
/// Dibangun ulang saat akun berganti: isi awalnya adalah percakapan akun itu
/// dari data contoh terpusat.
final dmRepositoryProvider = Provider<DmRepository>(
  (ref) => FakeDmRepository(meId: ref.watch(currentUserIdProvider)),
);

final dmConversationsProvider = StreamProvider<List<DmConversation>>(
  (ref) => ref.watch(dmRepositoryProvider).watchConversations(),
);

final dmConversationProvider =
    StreamProvider.family<DmConversation?, String>(
  (ref, id) => ref.watch(dmRepositoryProvider).watchConversation(id),
);
