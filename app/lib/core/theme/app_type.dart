/// Skala tipografi global. Ukuran di kode lama ditulis besar (gaya app
/// kartu); semua teks sekarang melewati [scaleFont] supaya mendekati ukuran
/// aplikasi sosial (Facebook / Reddit): judul kartu ~15, isi ~13.5-14,
/// meta ~12, tombol ~13.
///
/// Mengubah satu angka di sini mengubah seluruh app, jadi JANGAN menulis
/// ukuran font mentah di UI baru: pakai HomeText.s / pjs / textTheme.
abstract final class AppType {
  /// f(s) = 0.88 * s + 0.5  (17 -> 15.5, 16 -> 14.6, 15 -> 13.7, 13 -> 11.9).
  static double scale(double s) => (s * 0.88 + 0.5);

  /// Tinggi baris bawaan untuk teks isi (Reddit ~1.35, Facebook ~1.3).
  static const double bodyHeight = 1.32;

  /// Tinggi baris untuk judul/teks satu baris.
  static const double titleHeight = 1.25;

  /// Tinggi tombol standar (sebelumnya 54-56).
  static const double buttonHeight = 44;

  /// Tinggi tombol kecil / kapsul aksi.
  static const double buttonHeightSmall = 36;

  /// Diameter tombol ikon bulat standar (sebelumnya 48).
  static const double iconButton = 40;
}
