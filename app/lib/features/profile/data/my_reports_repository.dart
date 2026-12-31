import '../domain/my_report.dart';

/// Laporan yang dikirim pengguna saat ini (sisi pelapor).
///
/// Backend: baca tabel `reports` milik `auth.uid()` (RLS: pelapor hanya melihat
/// laporannya sendiri). Moderasi tetap lewat `ReportRepository.fetchQueue`.
abstract class MyReportsRepository {
  Future<List<MyReport>> fetchMine();
}
