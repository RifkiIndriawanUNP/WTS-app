/// Komentar contoh. Penulis = `username` akun di [kDummyAccounts].
/// Penanda OP dihitung otomatis: penulis komentar == penulis postingan.
class DummyComment {
  const DummyComment(
    this.id,
    this.post,
    this.author,
    this.body, {
    this.parent,
    this.minutesAfter = 10,
    this.up = 0,
    this.down = 0,
    this.deleted = false,
    this.edited = false,
  });

  /// Id stabil, mis. `p8_c4` (dipakai laporan moderasi).
  final String id;
  final String post;
  final String author;

  /// Diabaikan bila [deleted].
  final String body;

  /// Id komentar induk (null = komentar utama). Induk harus lebih dulu
  /// di daftar.
  final String? parent;

  /// Menit setelah postingan dibuat. Dibatasi agar tidak melewati "sekarang".
  final int minutesAfter;
  final int up;
  final int down;

  /// Dihapus pemilik/moderator tetapi punya balasan -> "[komentar dihapus]".
  final bool deleted;
  final bool edited;
}

const List<DummyComment> kDummyComments = [
  // p1 - pengumuman jadwal UTS
  DummyComment('p1_c0', 'p1', 'siti_aisyah', 'Makasih infonya! Ruang ujian Manajemen biasanya di gedung B ya?', minutesAfter: 12, up: 6),
  DummyComment('p1_c1', 'p1', 'wts_resmi', 'Betul, detail ruang per prodi ada di portal akademik.', parent: 'p1_c0', minutesAfter: 25, up: 4),
  DummyComment('p1_c2', 'p1', 'ilham_r', 'Kalau jadwalnya bentrok dua mata kuliah, lapor ke mana ya?', minutesAfter: 40, up: 3),
  DummyComment('p1_c3', 'p1', 'dina_kamila', 'Jadwal UAS katanya geser ke minggu depan, cek pengumuman prodi.', minutesAfter: 55, up: 1, down: 2),
  DummyComment('p1_c4', 'p1', 'mod_np', 'Untuk bentrok jadwal, hubungi bagian akademik prodi masing-masing.', parent: 'p1_c2', minutesAfter: 70, up: 5),
  DummyComment('p1_c5', 'p1', 'maya_lestari', 'Sudah cek, jadwalku aman. Semangat UTS semuanya!', minutesAfter: 95, up: 2),
  DummyComment('p1_c6', 'p1', 'rina_putri', 'Ada yang tahu apakah boleh bawa kalkulator scientific?', minutesAfter: 120, up: 1),

  // p2 - kisi-kisi Kalkulus (anonim, penulis rian_pratama)
  DummyComment('p2_c0', 'p2', 'rina_putri', 'Aku punya rangkuman bab 3 dan 4, nanti aku kirim lewat chat ya.', minutesAfter: 3, up: 9),
  DummyComment('p2_c1', 'p2', 'rian_pratama', 'Wah makasih banget! Bab 5 ada juga?', parent: 'p2_c0', minutesAfter: 5, up: 2),
  DummyComment('p2_c2', 'p2', 'rina_putri', 'Bab 5 belum selesai, besok aku lengkapi.', parent: 'p2_c1', minutesAfter: 7, up: 1),
  DummyComment('p2_c3', 'p2', 'fajar_k', '', minutesAfter: 8, up: 7, deleted: true),
  DummyComment('p2_c4', 'p2', 'nadia_putri', 'Pak Bambang biasanya keluar soal dari latihan di akhir tiap bab.', minutesAfter: 9, up: 11),
  DummyComment('p2_c5', 'p2', 'budi_santoso', 'Setuju sama @nadia_putri, kerjain semua latihan dulu.', parent: 'p2_c4', minutesAfter: 10, up: 3),
  DummyComment('p2_c6', 'p2', 'ilham_r', 'Mau ikut belajar bareng kalau ada yang bikin kelompok.', minutesAfter: 11, up: 4),
  DummyComment('p2_c7', 'p2', 'ilham_r', 'Yang dihapus tadi isinya tips arsip soal, sayang ya.', parent: 'p2_c3', minutesAfter: 12, up: 1),

  // p3 - kuesioner skripsi (nadia_putri)
  DummyComment('p3_c0', 'p3', 'rian_pratama', 'Sudah isi, semoga lancar skripsinya!', minutesAfter: 10, up: 5),
  DummyComment('p3_c1', 'p3', 'nadia_putri', 'Terima kasih banyak! Es tehnya aman 🙏', parent: 'p3_c0', minutesAfter: 14, up: 2),
  DummyComment('p3_c2', 'p3', 'siti_aisyah', 'Kuesionernya bisa lewat HP? Tadi aku buka agak lambat.', minutesAfter: 25, up: 1),
  DummyComment('p3_c3', 'p3', 'nadia_putri', 'Bisa, coba pakai browser Chrome ya.', parent: 'p3_c2', minutesAfter: 32, up: 1),
  DummyComment('p3_c4', 'p3', 'maya_lestari', 'Sudah selesai kuisi. Boleh minta balik isiin punyaku nanti?', minutesAfter: 48, up: 3),
  DummyComment('p3_c5', 'p3', 'fajar_k', 'Aku isi sekarang ya.', minutesAfter: 70),

  // p4 - WTB jas lab (rian_pratama)
  DummyComment('p4_c0', 'p4', 'budi_santoso', 'Aku ada jas lab M bekas satu semester, 45rb. Mau lihat dulu?', minutesAfter: 40, up: 4),
  DummyComment('p4_c1', 'p4', 'rian_pratama', 'Boleh banget, bisa COD di kantin besok jam 12?', parent: 'p4_c0', minutesAfter: 55, up: 1),
  DummyComment('p4_c2', 'p4', 'budi_santoso', 'Siap, aku bawa fotonya juga.', parent: 'p4_c1', minutesAfter: 62),
  DummyComment('p4_c3', 'p4', 'siti_aisyah', 'Kalau belum cocok, koperasi kampus biasanya ada stok.', minutesAfter: 120, up: 2),

  // p5 - dompet ketinggalan (siti_aisyah)
  DummyComment('p5_c0', 'p5', 'maya_lestari', 'Semoga cepat ketemu pemiliknya!', minutesAfter: 15, up: 3),
  DummyComment('p5_c1', 'p5', 'ilham_r', 'Teman sekelasku anak Manajemen, nanti kukabari.', minutesAfter: 30, up: 2),
  DummyComment('p5_c2', 'p5', 'siti_aisyah', 'Makasih ya, kabari kalau ada kabar.', parent: 'p5_c1', minutesAfter: 40),
  DummyComment('p5_c3', 'p5', 'rian_pratama', 'Hati-hati, jangan kasih data pribadi ke orang yang belum dikenal ya.', minutesAfter: 75, up: 6),
  DummyComment('p5_c4', 'p5', 'budi_santoso', 'Info yang bagus, sudah dititipkan ke satpam jadi aman.', minutesAfter: 90, up: 1),

  // p6 - open recruitment BEM
  DummyComment('p6_c0', 'p6', 'siti_aisyah', 'Divisi acara masih butuh berapa orang?', minutesAfter: 20, up: 4),
  DummyComment('p6_c1', 'p6', 'bem_nusaputra', 'Divisi acara butuh 6 orang, silakan daftar lewat formulir.', parent: 'p6_c0', minutesAfter: 35, up: 5),
  DummyComment('p6_c2', 'p6', 'dina_kamila', 'Divisi kominfo butuh desainer? Aku mau daftar.', minutesAfter: 60, up: 6),
  DummyComment('p6_c3', 'p6', 'bem_nusaputra', 'Butuh banget! Siapkan portofolio singkat ya.', parent: 'p6_c2', minutesAfter: 80, up: 3),
  DummyComment('p6_c4', 'p6', 'dina_kamila', 'Siap, nanti kukirim lewat formulir.', parent: 'p6_c3', minutesAfter: 95, up: 1),
  DummyComment('p6_c5', 'p6', 'fajar_k', 'Mahasiswa semester 7 boleh daftar juga?', minutesAfter: 180, up: 2),
  DummyComment('p6_c6', 'p6', 'bem_nusaputra', 'Boleh, asal ada waktu untuk rapat mingguan.', parent: 'p6_c5', minutesAfter: 200, up: 2),

  // p7 - lomba poster (dina_kamila)
  DummyComment('p7_c0', 'p7', 'rina_putri', 'Aku bisa bantu bagian copywriting kalau butuh.', minutesAfter: 30, up: 3),
  DummyComment('p7_c1', 'p7', 'dina_kamila', 'Boleh banget! Kita ngobrol lewat chat ya.', parent: 'p7_c0', minutesAfter: 50, up: 1),
  DummyComment('p7_c2', 'p7', 'ilham_r', 'Deadline pengumpulannya kapan?', minutesAfter: 90, up: 2),
  DummyComment('p7_c3', 'p7', 'dina_kamila', 'Dua minggu lagi. Detail ada di situs penyelenggara.', parent: 'p7_c2', minutesAfter: 110, up: 2),
  DummyComment('p7_c4', 'p7', 'siti_aisyah', 'Semoga menang! Kalau butuh dana tim, kabari BEM.', minutesAfter: 240, up: 4),
  DummyComment('p7_c5', 'p7', 'maya_lestari', 'Aku ikut kalau masih ada slot ilustrasi.', minutesAfter: 400, up: 1),

  // p8 - mending lulus tepat waktu (anonim, penulis maya_lestari)
  DummyComment('p8_c0', 'p8', 'nadia_putri', 'Menurutku seimbang: aktif organisasi satu saja, sisanya fokus nilai.', minutesAfter: 30, up: 14),
  DummyComment('p8_c1', 'p8', 'maya_lestari', 'Makasih kak, aku coba atur jadwalnya.', parent: 'p8_c0', minutesAfter: 45, up: 3),
  DummyComment('p8_c2', 'p8', 'fajar_k', 'Pengalaman magang sering lebih dihargai pemberi kerja daripada IPK tinggi saja.', minutesAfter: 70, up: 12),
  DummyComment('p8_c3', 'p8', 'budi_santoso', 'Tapi IPK tetap jadi syarat awal banyak loker, jangan diabaikan.', parent: 'p8_c2', minutesAfter: 90, up: 8),
  DummyComment('p8_c4', 'p8', 'fajar_k', 'Setuju, makanya cari yang seimbang dua-duanya.', parent: 'p8_c3', minutesAfter: 105, up: 4),
  DummyComment('p8_c5', 'p8', 'rina_putri', 'Lulus tepat waktu itu bikin orang tua tenang, itu juga penting.', minutesAfter: 150, up: 9),
  DummyComment('p8_c6', 'p8', 'komentator_x', 'Kamu itu memang tidak pantas kuliah di sini, keluar saja sana.', minutesAfter: 200, up: 0, down: 12),
  DummyComment('p8_c7', 'p8', 'siti_aisyah', 'Komentar di atas keterlaluan, sudah kulaporkan.', parent: 'p8_c6', minutesAfter: 215, up: 7),
  DummyComment('p8_c8', 'p8', 'ilham_r', 'Mending tanya dosen PA, mereka biasanya punya gambaran jelas.', minutesAfter: 300, up: 5),
  DummyComment('p8_c9', 'p8', 'maya_lestari', 'Terima kasih semuanya, jadi lebih tenang.', minutesAfter: 420, up: 6),

  // p9 - info magang (fajar_k)
  DummyComment('p9_c0', 'p9', 'rian_pratama', 'Syaratnya minimal semester berapa?', minutesAfter: 30, up: 3),
  DummyComment('p9_c1', 'p9', 'fajar_k', 'Minimal semester 5, sudah paham dasar REST API.', parent: 'p9_c0', minutesAfter: 50, up: 2),
  DummyComment('p9_c2', 'p9', 'ilham_r', 'Aku tertarik, boleh kirim CV lewat chat?', minutesAfter: 90, up: 2),
  DummyComment('p9_c3', 'p9', 'budi_santoso', 'Uang sakunya kira-kira berapa?', minutesAfter: 130, up: 1),
  DummyComment('p9_c4', 'p9', 'fajar_k', 'Kisaran 1,5 jutaan per bulan, detail lewat chat.', parent: 'p9_c3', minutesAfter: 160, up: 1),

  // p10 - WTB buku (budi_santoso, selesai)
  DummyComment('p10_c0', 'p10', 'rian_pratama', 'Aku ada fotokopinya, tapi sudah ada yang dapat ya?', minutesAfter: 20, up: 1),
  DummyComment('p10_c1', 'p10', 'budi_santoso', 'Sudah dapat dari kakak tingkat, makasih banyak!', parent: 'p10_c0', minutesAfter: 90, up: 1, edited: true),
  DummyComment('p10_c2', 'p10', 'siti_aisyah', 'Sudah beres? Kalau sudah, tandai selesai supaya yang lain tahu.', minutesAfter: 150, up: 2),

  // p11 - praktikum jaringan (ilham_r)
  DummyComment('p11_c0', 'p11', 'fajar_k', 'Kerjakan modul dari bagian konfigurasi dulu, sisanya hanya pengulangan.', minutesAfter: 40, up: 8),
  DummyComment('p11_c1', 'p11', 'preview_user', 'Oke, makasih kak. Pakai Packet Tracer atau langsung di lab?', parent: 'p11_c0', minutesAfter: 70, up: 1),
  DummyComment('p11_c2', 'p11', 'fajar_k', 'Packet Tracer dulu di rumah, baru ke lab.', parent: 'p11_c1', minutesAfter: 95, up: 2),
  DummyComment('p11_c3', 'p11', 'ilham_r', 'Kalau mau, bisa belajar bareng di perpustakaan hari Kamis sore.', minutesAfter: 180, up: 3),
  DummyComment('p11_c4', 'p11', 'rian_pratama', 'Catat perintah dasarnya di kertas kecil, sangat membantu.', minutesAfter: 300, up: 2),

  // p12 - akses IEEE (maya_lestari)
  DummyComment('p12_c0', 'p12', 'fajar_k', 'Perpustakaan kampus langganan IEEE Xplore, coba login lewat VPN kampus.', minutesAfter: 60, up: 6),
  DummyComment('p12_c1', 'p12', 'maya_lestari', 'Wah baru tahu, terima kasih infonya!', parent: 'p12_c0', minutesAfter: 90, up: 1),

  // p13 - charger ketinggalan (ilham_r)
  DummyComment('p13_c0', 'p13', 'siti_aisyah', 'Coba tanya ke petugas perpustakaan di meja layanan.', minutesAfter: 45, up: 2),

  // p14 - webinar data science (himpunan_ti)
  DummyComment('p14_c0', 'p14', 'nadia_putri', 'Sudah daftar! Link Zoom dikirim lewat email ya?', minutesAfter: 25, up: 3),
  DummyComment('p14_c1', 'p14', 'himpunan_ti', 'Betul, cek email kampusmu H-1 acara.', parent: 'p14_c0', minutesAfter: 55, up: 2),
  DummyComment('p14_c2', 'p14', 'preview_user', 'Boleh dari prodi lain ikut?', minutesAfter: 120, up: 1),
  DummyComment('p14_c3', 'p14', 'himpunan_ti', 'Semua prodi boleh, silakan daftar.', parent: 'p14_c2', minutesAfter: 140, up: 2),

  // p15 - tim debat (preview_user)
  DummyComment('p15_c0', 'p15', 'nadia_putri', 'Aku tertarik! Sore hari apa saja latihannya?', minutesAfter: 25, up: 2),
  DummyComment('p15_c1', 'p15', 'preview_user', 'Selasa dan Kamis, jam 16.00 di ruang diskusi.', parent: 'p15_c0', minutesAfter: 40, up: 1),

  // p19 - rangkuman Akuntansi Biaya (rina_putri)
  DummyComment('p19_c0', 'p19', 'siti_aisyah', 'Mau dong, terima kasih banyak sudah dibagikan!', minutesAfter: 30, up: 3),
  DummyComment('p19_c1', 'p19', 'maya_lestari', 'Bab 5 nanti ada juga ya?', minutesAfter: 90, up: 1),
  DummyComment('p19_c2', 'p19', 'rina_putri', 'Rencananya akhir minggu ini.', parent: 'p19_c1', minutesAfter: 120, up: 1),
  DummyComment('p19_c3', 'p19', 'budi_santoso', 'Terima kasih sudah dibagikan, semoga lancar!', minutesAfter: 200, up: 2),

  // p20 - belajar bareng Struktur Data (preview_user)
  DummyComment('p20_c0', 'p20', 'rian_pratama', 'Aku ikut! Rabu jam berapa?', minutesAfter: 40, up: 2),
  DummyComment('p20_c1', 'p20', 'preview_user', 'Jam 15.30 di lantai 2 perpustakaan.', parent: 'p20_c0', minutesAfter: 60, up: 1),
  DummyComment('p20_c2', 'p20', 'budi_santoso', 'Aku juga ikut, pemula banget soalnya.', minutesAfter: 120, up: 1),

  // p21 - tips aman COD (wts_resmi)
  DummyComment('p21_c0', 'p21', 'siti_aisyah', 'Tips yang berguna, terima kasih!', minutesAfter: 40, up: 4),
  DummyComment('p21_c1', 'p21', 'rian_pratama', 'Kalau pembeli minta DP duluan sebaiknya ditolak ya?', minutesAfter: 90, up: 3),
  DummyComment('p21_c2', 'p21', 'wts_resmi', 'Betul, jangan terima atau kirim DP sebelum bertemu.', parent: 'p21_c1', minutesAfter: 110, up: 6),
];
