/// Program studi (tabel `prodi`). Daftar asli diambil dari backend; daftar
/// palsu di bawah mengikuti seed.sql dan HANYA contoh.
class Prodi {
  const Prodi(this.id, this.name);

  final int id;
  final String name;
}

const List<Prodi> kFakeProdi = [
  Prodi(4, 'Manajemen'),
  Prodi(5, 'Akuntansi'),
  Prodi(1, 'Teknik Informatika'),
  Prodi(2, 'Sistem Informasi'),
  Prodi(6, 'Desain Komunikasi Visual'),
  Prodi(7, 'Teknik Sipil'),
  Prodi(8, 'Teknik Mesin'),
  Prodi(9, 'Teknik Elektro'),
  Prodi(10, 'Teknologi Pangan'),
  Prodi(11, 'Bioteknologi'),
  Prodi(12, 'Hukum'),
  Prodi(13, 'Pendidikan Guru Sekolah Dasar'),
  Prodi(14, 'Administrasi Kesehatan'),
  Prodi(15, 'Ilmu Gizi'),
  Prodi(16, 'Fisioterapi'),
  Prodi(17, 'Keperawatan'),
  Prodi(18, 'Kedokteran'),
  Prodi(3, 'Teknik Komputer'),
];

Prodi? findFakeProdi(int? id) {
  if (id == null) {
    return null;
  }
  for (final p in kFakeProdi) {
    if (p.id == id) {
      return p;
    }
  }
  return null;
}
