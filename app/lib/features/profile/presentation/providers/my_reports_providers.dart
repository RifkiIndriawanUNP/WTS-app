import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/session.dart';
import '../../../../core/supabase/supabase_providers.dart';
import '../../data/my_reports_repository.dart';
import '../../data/supabase_my_reports_repository.dart';
import '../../domain/my_report.dart';

/// Laporan yang dikirim pengguna ini (Supabase).
final myReportsRepositoryProvider = Provider<MyReportsRepository>(
  (ref) => SupabaseMyReportsRepository(
    ref.watch(supabaseProvider),
    meId: ref.watch(currentUserIdProvider),
  ),
);

final myReportsProvider = FutureProvider.autoDispose<List<MyReport>>(
  (ref) => ref.read(myReportsRepositoryProvider).fetchMine(),
);
