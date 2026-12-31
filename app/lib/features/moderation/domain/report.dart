/// Jenis konten yang bisa dilaporkan (enum report_target di database).
enum ReportTarget {
  post('postingan'),
  comment('komentar'),
  product('barang'),
  user('akun'),
  message('pesan');

  const ReportTarget(this.label);
  final String label;
}

/// Alasan laporan (enum report_reason di database).
enum ReportReason {
  spam('Spam atau promosi berlebihan'),
  hate('Ujaran kebencian atau SARA'),
  harassment('Perundungan atau pelecehan'),
  adult('Konten dewasa'),
  scam('Penipuan'),
  prohibitedItem('Barang atau jasa terlarang'),
  misinformation('Informasi palsu'),
  privacy('Melanggar privasi orang lain'),
  other('Lainnya');

  const ReportReason(this.label);
  final String label;

  /// Nilai enum di database (snake_case).
  String get dbValue => switch (this) {
    ReportReason.prohibitedItem => 'prohibited_item',
    _ => name,
  };

  /// Alasan yang ditampilkan untuk tiap jenis konten (desain #20, #21).
  /// Hanya memakai nilai enum `report_reason` yang ada di database; teks
  /// pilihannya saja yang disesuaikan lewat [labelFor].
  static List<ReportReason> forTarget(ReportTarget t) => switch (t) {
    ReportTarget.post => const [
      spam,
      hate,
      misinformation,
      adult,
      privacy,
      harassment,
      other,
    ],
    ReportTarget.comment => const [
      spam,
      harassment,
      hate,
      misinformation,
      privacy,
      other,
    ],
    _ => const [
      spam,
      hate,
      harassment,
      adult,
      scam,
      prohibitedItem,
      misinformation,
      privacy,
      other,
    ],
  };

  /// Teks pilihan; beberapa berbeda menurut jenis konten.
  String labelFor(ReportTarget t) {
    if (t == ReportTarget.post) {
      if (this == spam) return 'Spam';
      if (this == hate) return 'Ujaran kebencian atau pelecehan';
      if (this == misinformation) return 'Informasi palsu (hoaks)';
      if (this == adult) return 'SARA, kekerasan, atau konten dewasa';
      if (this == privacy) return 'Membocorkan data pribadi';
      if (this == harassment) return 'Anonim dipakai untuk mengancam';
    }
    if (t == ReportTarget.comment) {
      if (this == spam) return 'Spam atau buzzer';
      if (this == harassment) return 'Pelecehan atau perundungan';
      if (this == misinformation) return 'Informasi palsu';
      if (this == privacy) return 'Membocorkan data pribadi';
    }
    return label;
  }
}

abstract final class ReportRules {
  static const int noteMax = 500;
}
