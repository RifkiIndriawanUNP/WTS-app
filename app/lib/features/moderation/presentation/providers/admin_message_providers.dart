import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../data/admin_message_repository.dart';

/// Pesan "Hubungi admin" (Supabase).
final adminMessageRepositoryProvider = Provider<AdminMessageRepository>(
  (ref) => AdminMessageRepository(ref.watch(supabaseProvider)),
);

final adminMessagesProvider = FutureProvider.autoDispose<List<AdminMessage>>(
  (ref) => ref.watch(adminMessageRepositoryProvider).fetch(),
);

/// Jumlah pesan yang belum selesai (lencana di Pengaturan).
final pendingAdminMessageCountProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(adminMessageRepositoryProvider).pendingCount(),
);
