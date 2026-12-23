/// Status laporan yang pernah dikirim pengguna.
enum MyReportStatus {
  reviewing('Ditinjau'),

  /// Selesai dan ada tindakan (konten disembunyikan, dst.).
  actioned('Selesai'),

  /// Selesai tanpa pelanggaran.
  dismissed('Selesai');

  const MyReportStatus(this.label);

  final String label;

  bool get isDone => this != MyReportStatus.reviewing;
}

class MyReport {
  const MyReport({
    required this.code,
    required this.kind,
    required this.title,
    required this.reason,
    required this.createdAt,
    required this.status,
    this.note,
  });

  /// Contoh: "LP-2041".
  final String code;

  /// "Barang", "Postingan", "Komentar", "Akun", "Pesan".
  final String kind;
  final String title;
  final String reason;
  final DateTime createdAt;
  final MyReportStatus status;

  /// Catatan moderator untuk pelapor (hanya bila sudah selesai).
  final String? note;
}
