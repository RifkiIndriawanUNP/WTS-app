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
  hoax('Informasi palsu (hoaks)'),
  sensitive('SARA, kekerasan, atau konten dewasa'),
  anonThreat('Anonim dipakai untuk mengancam'),
  buzzer('Buzzer'),
  other('Lainnya');

  const ReportReason(this.label);
  final String label;

  /// Alasan yang ditampilkan untuk tiap jenis konten (desain #20, #21).
  static List<ReportReason> forTarget(ReportTarget t) => switch (t) {
    ReportTarget.post => const [
      spam,
      hate,
      hoax,
      sensitive,
      privacy,
      anonThreat,
      other,
    ],
    ReportTarget.comment => const [
      spam,
      harassment,
      hate,
      misinformation,
      privacy,
      buzzer,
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
      if (this == privacy) return 'Membocorkan data pribadi';
    }
    if (t == ReportTarget.comment) {
      if (this == spam) return 'Spam';
      if (this == harassment) return 'Pelecehan atau perundungan';
      if (this == misinformation) return 'Informasi palsu';
      if (this == privacy) return 'Membocorkan data pribadi';
    }
    return label;
  }

  /// Nilai enum di database (snake_case).
  String get dbValue => switch (this) {
    ReportReason.prohibitedItem => 'prohibited_item',
    _ => name,
  };
}

abstract final class ReportRules {
  static const int noteMax = 500;
}
