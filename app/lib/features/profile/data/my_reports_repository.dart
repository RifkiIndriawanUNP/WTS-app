import '../domain/my_report.dart';

/// Laporan yang dikirim pengguna saat ini (sisi pelapor).
///
/// Backend: baca tabel `reports` milik `auth.uid()` (RLS: pelapor hanya melihat
/// laporannya sendiri). Moderasi tetap lewat `ReportRepository.fetchQueue`.
abstract class MyReportsRepository {
  Future<List<MyReport>> fetchMine();
}

/// Repo palsu untuk preview: contoh data sesuai desain. Ganti dengan Supabase.
class FakeMyReportsRepository implements MyReportsRepository {
  @override
  Future<List<MyReport>> fetchMine() async {
    final now = DateTime.now();
    return [
      MyReport(
        code: 'LP-2041',
        kind: 'Barang',
        title: 'Lemari pakaian 2 pintu',
        reason: 'Tidak sesuai deskripsi',
        createdAt: now.subtract(const Duration(minutes: 10)),
        status: MyReportStatus.reviewing,
      ),
      MyReport(
        code: 'LP-2038',
        kind: 'Postingan',
        title: 'Jual soal UTS berbayar',
        reason: 'Melanggar aturan kampus',
        createdAt: now.subtract(const Duration(days: 2)),
        status: MyReportStatus.actioned,
        note: 'Postingan disembunyikan. Terima kasih sudah melapor.',
      ),
      MyReport(
        code: 'LP-2030',
        kind: 'Komentar',
        title: 'Komentar di “Kisi-kisi UTS”',
        reason: 'Spam',
        createdAt: now.subtract(const Duration(days: 7)),
        status: MyReportStatus.dismissed,
        note: 'Tidak ditemukan pelanggaran.',
      ),
    ];
  }
}
