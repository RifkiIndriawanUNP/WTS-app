/// Barang yang dijual pengguna (tampil di tab Barang profil orang lain).
/// Sementara data contoh; ganti dengan model Market saat fitur D selesai.
class ProfileProduct {
  const ProfileProduct({
    required this.id,
    required this.title,
    required this.priceRupiah,
    this.imagePath,
    this.label = 'DIJUAL',
  });

  final String id;
  final String title;
  final int priceRupiah;
  final String? imagePath;

  /// Penanda jenis: DIJUAL, DICARI, dst.
  final String label;

  /// "Rp 145.000".
  String get priceLabel {
    final digits = priceRupiah.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buf.write('.');
      }
      buf.write(digits[i]);
    }
    return 'Rp $buf';
  }
}
