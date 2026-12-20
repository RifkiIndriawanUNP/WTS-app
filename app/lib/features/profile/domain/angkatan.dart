/// Pilihan tahun angkatan, urut naik dan berakhir di tahun berjalan.
/// [count] = jumlah tahun terakhir (setup: 4 chip; edit profil: 10).
/// Batas database: 2010-2099 (kolom profiles.angkatan).
List<int> angkatanChoices({int count = 4, DateTime? now}) {
  final year = (now ?? DateTime.now()).year.clamp(2010, 2099).toInt();
  final start = (year - count + 1).clamp(2010, 2099).toInt();
  return [for (var y = start; y <= year; y++) y];
}
