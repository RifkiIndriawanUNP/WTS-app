import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/session.dart';
import '../../../../core/supabase/supabase_providers.dart';
import '../../data/admin_tools_repository.dart';
import '../../data/report_repository.dart';
import '../../data/supabase_admin_tools_repository.dart';
import '../../data/supabase_report_repository.dart';
import '../../domain/moderation_action.dart';
import '../../domain/report.dart';
import '../../domain/report_case.dart';

/// Laporan pengguna dan antrean moderasi (Supabase).
final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return SupabaseReportRepository(
    ref.watch(supabaseProvider),
    meId: ref.watch(currentUserIdProvider),
  );
});

/// Alat moderator/admin dari menu titik tiga (takedown, peringatan, suspend,
/// blokir, hapus komentar, buka identitas). Online (RPC `staff_act` dkk).
final adminToolsRepositoryProvider = Provider<AdminToolsRepository>((ref) {
  return SupabaseAdminToolsRepository(ref.watch(supabaseProvider));
});

/// Kunci antrean: tab (menunggu/selesai) + filter jenis konten.
typedef QueueQuery = ({bool handled, ReportTarget? target});

final reportQueueProvider = FutureProvider.autoDispose
    .family<List<ReportCase>, QueueQuery>((ref, q) {
      return ref
          .watch(reportRepositoryProvider)
          .fetchQueue(handled: q.handled, target: q.target);
    });

final pendingReportCountProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(reportRepositoryProvider).pendingCount();
});

final reportCaseProvider = FutureProvider.autoDispose
    .family<ReportCase, String>((ref, id) {
      return ref.watch(reportRepositoryProvider).getCase(id);
    });

/// Banding: false = menunggu, true = sudah diputuskan.
final appealsProvider = FutureProvider.autoDispose.family<List<Appeal>, bool>((
  ref,
  decided,
) {
  return ref.watch(reportRepositoryProvider).fetchAppeals(decided: decided);
});