/// Ringkasan Syarat & Ketentuan serta Aturan Komunitas yang ditampilkan di app.
/// DRAF: samakan dengan dokumen resmi tim/kampus sebelum rilis (UU PDP).
typedef LegalSection = (String title, String body);

const List<LegalSection> kTermsSections = [
  (
    'Pengguna',
    'WTS khusus civitas akademika Universitas Nusa Putra. Kamu masuk memakai email kampus dan bertanggung jawab atas semua aktivitas akunmu.',
  ),
  (
    'Konten',
    'Kamu bertanggung jawab atas isi postingan, komentar, dan chat. WTS dapat menyembunyikan atau menghapus konten yang melanggar aturan.',
  ),
  (
    'Anonim',
    'Postingan anonim menyembunyikan namamu dari pengguna lain. Identitas penulis tetap tersimpan di sistem dan hanya dapat dibuka admin untuk penegakan aturan; setiap pembukaan dicatat.',
  ),
  (
    'Transaksi',
    'WTS tidak memproses pembayaran. Transaksi dilakukan langsung (COD) dan menjadi tanggung jawab penjual dan pembeli.',
  ),
  (
    'Data dan akun',
    'Akun yang tidak masuk selama 6 bulan akan dihapus. Kamu dapat menghapus akunmu kapan saja dari Pengaturan.',
  ),
];

const List<LegalSection> kCommunitySections = [
  (
    'Postingan & komentar',
    'Gunakan fitur anonim maupun publik dengan bijak. Dilarang menyebarkan ujaran kebencian, perundungan (bullying), fitnah, doxing (menyebar data pribadi orang lain tanpa izin), konten pornografi, serta spam.',
  ),
  (
    'Transaksi yang aman',
    'Pastikan barang atau jasa yang ditawarkan sesuai deskripsi dan tidak melanggar hukum maupun aturan kampus (dilarang menjual obat terlarang, senjata, barang curian, atau joki tugas/ujian). Utamakan transaksi langsung (COD) di area kampus yang ramai untuk menghindari penipuan.',
  ),
  (
    'Penegakan aturan',
    'Konten yang melanggar dapat dihapus tanpa pemberitahuan. Jika terjadi pelanggaran berat atau laporan penipuan, admin berhak menangguhkan akun serta membuka identitas di balik postingan anonim demi proses penyelesaian.',
  ),
];

/// Ringkasan Kebijakan Privasi. DRAF: disusun dari ketentuan yang sudah ada di
/// atas; samakan dengan dokumen resmi sebelum rilis (UU PDP).
const List<LegalSection> kPrivacySections = [
  (
    'Data yang dipakai',
    'WTS memakai email kampusmu untuk masuk, serta nama tampilan, username, jurusan, angkatan, dan foto yang kamu isi sendiri. Email tidak pernah tampil ke pengguna lain.',
  ),
  (
    'Postingan anonim',
    'Postingan anonim menyembunyikan namamu dari pengguna lain. Identitas penulis tetap tersimpan di sistem dan hanya dapat dibuka admin untuk penegakan aturan; setiap pembukaan dicatat.',
  ),
  (
    'Penyimpanan dan penghapusan',
    'Akun yang tidak masuk selama 6 bulan akan dihapus. Kamu dapat menghapus akunmu kapan saja dari Pengaturan.',
  ),
];
