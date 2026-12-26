import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/supabase/supabase_providers.dart';
import 'package:wts/features/chat/data/supabase_dm_repository.dart';
import 'package:wts/features/chat/domain/dm.dart';

/// Online (Supabase). Preview memakai override berisi FakeDmRepository.
///
/// Dibangun ulang saat akun berganti supaya data akun lama tidak terbawa.
final dmRepositoryProvider = Provider<DmRepository>(
  (ref) => SupabaseDmRepository(
    ref.watch(supabaseProvider),
    meId: ref.watch(currentUserIdProvider),
  ),
);

final dmConversationsProvider = StreamProvider<List<DmConversation>>(
  (ref) => ref.watch(dmRepositoryProvider).watchConversations(),
);

final dmConversationProvider =
    StreamProvider.family<DmConversation?, String>(
  (ref, id) => ref.watch(dmRepositoryProvider).watchConversation(id),
);
