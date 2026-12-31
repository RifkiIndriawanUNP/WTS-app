import 'package:supabase_flutter/supabase_flutter.dart';

import '../../moderation/domain/report.dart';
import '../domain/my_report.dart';
import 'my_reports_repository.dart';

/// Laporan milik pengguna saat ini (RLS `reports_select`: pelapor hanya melihat
/// laporannya sendiri; kolom snapshot sengaja tidak bisa dibaca pelapor).
class SupabaseMyReportsRepository implements MyReportsRepository {
  SupabaseMyReportsRepository(this._db, {required this.meId});

  final SupabaseClient _db;
  final String meId;

  static String _kind(String t) => switch (t) {
    'product' => 'Barang',
    'post' => 'Postingan',
    'comment' => 'Komentar',
    'user' => 'Akun',
    'message' => 'Pesan',
    _ => 'Konten',
  };

  static String _reasonLabel(String db) {
    for (final r in ReportReason.values) {
      if (r.dbValue == db) return r.label;
    }
    return db;
  }

  @override
  Future<List<MyReport>> fetchMine() async {
    if (meId.isEmpty) return const [];
    final rows = await _db
        .from('reports')
        .select('id, target_type, reason, note, status, action, created_at')
        .eq('reporter_id', meId)
        .order('created_at', ascending: false)
        .limit(100);
    return [
      for (final r in rows)
        () {
          final status = switch (r['status'] as String) {
            'resolved' => MyReportStatus.actioned,
            'rejected' => MyReportStatus.dismissed,
            _ => MyReportStatus.reviewing,
          };
          final kind = _kind(r['target_type'] as String);
          final id = (r['id'] as String).replaceAll('-', '');
          return MyReport(
            code: 'LP-${id.substring(0, 4).toUpperCase()}',
            kind: kind,
            title: '$kind yang kamu laporkan',
            reason: _reasonLabel(r['reason'] as String),
            createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
            status: status,
            note: switch (status) {
              MyReportStatus.actioned =>
                'Tindakan sudah diambil. Terima kasih sudah melapor.',
              MyReportStatus.dismissed => 'Tidak ditemukan pelanggaran.',
              MyReportStatus.reviewing => null,
            },
          );
        }(),
    ];
  }
}
