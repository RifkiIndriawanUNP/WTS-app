import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/my_reports_repository.dart';
import '../../domain/my_report.dart';

/// Sementara repo palsu; ganti dengan implementasi Supabase saat integrasi.
final myReportsRepositoryProvider = Provider<MyReportsRepository>(
  (ref) => FakeMyReportsRepository(),
);

final myReportsProvider = FutureProvider.autoDispose<List<MyReport>>(
  (ref) => ref.read(myReportsRepositoryProvider).fetchMine(),
);
