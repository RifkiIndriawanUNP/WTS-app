import 'dummy_posts.dart';

/// Postingan contoh tambahan (p22 dst.). Setiap postingan punya gambar berupa
/// URL (picsum.photos, bebas lisensi; `seed` membuat gambar yang sama setiap
/// kali dimuat). Digabung ke [kDummyPosts] lewat spread.
const List<DummyPost> kExtraDummyPosts = [
  DummyPost(
    id: 'p22',
    author: 'wts_resmi',
    official: true,
    caption:
        'Pembaruan aplikasi WTS v1.3\n'
        'Fitur simpan postingan dan filter gambar sudah tersedia. Perbarui lewat toko aplikasi, lalu kabari kami kalau menemukan bug.',
    tagIds: [2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p22-1/800/600',
      'https://picsum.photos/seed/wts-p22-2/800/1000',
    ],
    createdAgo: Duration(hours: 3),
    expiresIn: Duration(days: 25),
    up: 71,
  ),
  DummyPost(
    id: 'p23',
    author: 'wts_resmi',
    official: true,
    caption:
        'Jadwal layanan kampus saat tanggal merah\n'
        'Layanan administrasi tutup pada hari libur nasional. Pengajuan surat keterangan aktif kuliah bisa lewat portal sebelum pukul 15.00.',
    tagIds: [2, 3],
    imageUrls: [
      'https://picsum.photos/seed/wts-p23-1/800/1000',
    ],
    createdAgo: Duration(days: 1, hours: 2),
    expiresIn: Duration(days: 12),
    up: 48,
  ),
  DummyPost(
    id: 'p24',
    author: 'bem_nusaputra',
    caption:
        'Bakti sosial desa binaan akhir bulan\n'
        'Butuh 30 relawan untuk mengajar, membersihkan balai desa, dan membagikan buku bekas. Transport ditanggung panitia. Daftar lewat kolom komentar.',
    tagIds: [3, 6],
    imageUrls: [
      'https://picsum.photos/seed/wts-p24-1/1280/720',
      'https://picsum.photos/seed/wts-p24-2/1000/1000',
      'https://picsum.photos/seed/wts-p24-3/960/640',
      'https://picsum.photos/seed/wts-p24-4/800/600',
    ],
    createdAgo: Duration(hours: 6),
    expiresIn: Duration(days: 14),
    up: 39,
  ),
  DummyPost(
    id: 'p25',
    author: 'bem_nusaputra',
    caption:
        'Hasil survei fasilitas kampus semester ini\n'
        'Kantin dan wifi masih jadi keluhan terbanyak. Ringkasan lengkap ada di gambar, silakan beri masukan di komentar.',
    tagIds: [2, 10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p25-1/1000/1000',
      'https://picsum.photos/seed/wts-p25-2/960/640',
      'https://picsum.photos/seed/wts-p25-3/800/600',
    ],
    createdAgo: Duration(days: 1, hours: 4),
    expiresIn: Duration(days: 18),
    up: 57,
    down: 2,
  ),
  DummyPost(
    id: 'p26',
    author: 'himpunan_ti',
    caption:
        'Hackathon internal 24 jam: Bangun Solusi Kampus\n'
        'Tim 3-4 orang, tema smart campus. Total hadiah 5 juta plus sertifikat. Pendaftaran dibuka sampai Jumat.',
    tagIds: [6, 7],
    imageUrls: [
      'https://picsum.photos/seed/wts-p26-1/960/640',
      'https://picsum.photos/seed/wts-p26-2/800/600',
      'https://picsum.photos/seed/wts-p26-3/800/1000',
      'https://picsum.photos/seed/wts-p26-4/1280/720',
    ],
    createdAgo: Duration(hours: 9),
    expiresIn: Duration(days: 6),
    up: 44,
  ),
  DummyPost(
    id: 'p27',
    author: 'himpunan_ti',
    caption:
        'Sharing session: roadmap belajar backend dari nol\n'
        'Kakak tingkat angkatan 2021 berbagi pengalaman belajar Go dan basis data. Kamis sore di Lab 2, gratis.',
    tagIds: [7],
    imageUrls: [
      'https://picsum.photos/seed/wts-p27-1/800/600',
      'https://picsum.photos/seed/wts-p27-2/800/1000',
    ],
    createdAgo: Duration(days: 2),
    expiresIn: Duration(days: 3),
    up: 29,
  ),
  DummyPost(
    id: 'p28',
    author: 'ukm_fotografi',
    caption:
        'Pameran foto Sudut Kampus dibuka untuk umum\n'
        'Sebanyak 40 karya anggota dipajang di selasar Gedung A. Ada voting karya favorit berhadiah voucher cetak foto.',
    tagIds: [6, 3],
    imageUrls: [
      'https://picsum.photos/seed/wts-p28-1/800/1000',
      'https://picsum.photos/seed/wts-p28-2/1280/720',
      'https://picsum.photos/seed/wts-p28-3/1000/1000',
      'https://picsum.photos/seed/wts-p28-4/960/640',
      'https://picsum.photos/seed/wts-p28-5/800/600',
    ],
    createdAgo: Duration(hours: 12),
    expiresIn: Duration(days: 8),
    up: 62,
  ),
  DummyPost(
    id: 'p29',
    author: 'ukm_fotografi',
    caption:
        'Photowalk Pelabuhan Ratu Sabtu pagi\n'
        'Berangkat 05.30 dari gerbang kampus, bawa kamera atau ponsel. Terbuka untuk pemula, nanti ada sesi kurasi hasil foto.',
    tagIds: [6],
    imageUrls: [
      'https://picsum.photos/seed/wts-p29-1/1280/720',
      'https://picsum.photos/seed/wts-p29-2/1000/1000',
      'https://picsum.photos/seed/wts-p29-3/960/640',
      'https://picsum.photos/seed/wts-p29-4/800/600',
    ],
    createdAgo: Duration(days: 1, hours: 8),
    expiresIn: Duration(days: 4),
    up: 35,
  ),
  DummyPost(
    id: 'p30',
    author: 'kopma_np',
    caption:
        'Koperasi mahasiswa buka lapak buku murah\n'
        'Buku bekas dan alat tulis diskon sampai 50 persen selama dua minggu di depan perpustakaan.',
    tagIds: [2, 3],
    imageUrls: [
      'https://picsum.photos/seed/wts-p30-1/1000/1000',
      'https://picsum.photos/seed/wts-p30-2/960/640',
      'https://picsum.photos/seed/wts-p30-3/800/600',
    ],
    createdAgo: Duration(hours: 5),
    expiresIn: Duration(days: 13),
    up: 26,
  ),
  DummyPost(
    id: 'p31',
    author: 'nadia_putri',
    caption:
        'Kuesioner skripsi: kebiasaan belajar mahasiswa\n'
        'Responden mahasiswa aktif semester 3-7. Isi sekitar 7 menit, data hanya dipakai untuk penelitian. Terima kasih!',
    tagIds: [1],
    imageUrls: [
      'https://picsum.photos/seed/wts-p31-1/960/640',
    ],
    questionnaire: DummyQuestionnaire(
      link: 'https://forms.gle/contoh-kebiasaan-belajar',
      deadlineIn: Duration(days: 6),
      durationMin: 7,
    ),
    createdAgo: Duration(hours: 4),
    expiresIn: Duration(days: 6),
    up: 18,
  ),
  DummyPost(
    id: 'p32',
    author: 'rian_pratama',
    anonymous: true,
    caption:
        'Kuliah hybrid lebih efektif atau tidak?\n'
        'Aku sering ketiduran kalau kuliah online, tapi bolak-balik ke kampus juga capek. Gimana pengalaman kalian?',
    tagIds: [10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p32-1/800/600',
    ],
    createdAgo: Duration(hours: 1, minutes: 30),
    expiresIn: Duration(days: 28),
    up: 33,
    down: 4,
  ),
  DummyPost(
    id: 'p33',
    author: 'siti_aisyah',
    caption:
        'Cari panitia seksi dokumentasi dan konsumsi\n'
        'Acara seminar kewirausahaan bulan depan. Butuh 4 orang lagi, dapat sertifikat panitia dan makan siang.',
    tagIds: [6, 3],
    imageUrls: [
      'https://picsum.photos/seed/wts-p33-1/800/1000',
      'https://picsum.photos/seed/wts-p33-2/1280/720',
    ],
    createdAgo: Duration(hours: 7),
    expiresIn: Duration(days: 10),
    up: 15,
  ),
  DummyPost(
    id: 'p34',
    author: 'dina_kamila',
    caption:
        'Portofolio ilustrasi: poster edukasi sampah plastik\n'
        'Baru selesai dua poster untuk lomba. Mohon kritik dan saran soal warna dan tipografinya ya.',
    tagIds: [6],
    imageUrls: [
      'https://picsum.photos/seed/wts-p34-1/1280/720',
      'https://picsum.photos/seed/wts-p34-2/1000/1000',
      'https://picsum.photos/seed/wts-p34-3/960/640',
      'https://picsum.photos/seed/wts-p34-4/800/600',
    ],
    createdAgo: Duration(days: 1),
    expiresIn: Duration(days: 20),
    up: 41,
  ),
  DummyPost(
    id: 'p35',
    author: 'dina_kamila',
    caption:
        'WTB kertas A3 dan cat air bekas masih layak\n'
        'Untuk latihan sketsa tugas ilustrasi. Budget santai, bisa COD di kampus.',
    tagIds: [5],
    imageUrls: [
      'https://picsum.photos/seed/wts-p35-1/1000/1000',
      'https://picsum.photos/seed/wts-p35-2/960/640',
    ],
    createdAgo: Duration(days: 2, hours: 3),
    expiresIn: Duration(days: 5),
    up: 7,
  ),
  DummyPost(
    id: 'p36',
    author: 'fajar_k',
    caption:
        'Lowongan part-time admin media sosial\n'
        'UMKM kopi dekat kampus cari 1 orang, jam fleksibel di luar kuliah. Gaji mingguan. Kirim portofolio lewat DM.',
    tagIds: [8],
    imageUrls: [
      'https://picsum.photos/seed/wts-p36-1/960/640',
      'https://picsum.photos/seed/wts-p36-2/800/600',
    ],
    createdAgo: Duration(days: 1, hours: 5),
    expiresIn: Duration(days: 7),
    up: 31,
  ),
  DummyPost(
    id: 'p37',
    author: 'fajar_k',
    caption:
        'Info program magang bersertifikat 4 bulan\n'
        'Buka untuk semester 5 ke atas, ada uang saku dan mentor. Tautan pendaftaran ada di profilku.',
    tagIds: [8, 2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p37-1/800/600',
    ],
    createdAgo: Duration(days: 3),
    expiresIn: Duration(days: 2),
    up: 22,
  ),
  DummyPost(
    id: 'p38',
    author: 'budi_santoso',
    caption:
        'WTB osiloskop bekas untuk praktikum elektronika\n'
        'Budget sampai 400rb, kondisi masih menyala. Bisa COD di kampus.',
    tagIds: [5],
    imageUrls: [
      'https://picsum.photos/seed/wts-p38-1/800/1000',
      'https://picsum.photos/seed/wts-p38-2/1280/720',
    ],
    createdAgo: Duration(hours: 10),
    expiresIn: Duration(days: 9),
    up: 8,
  ),
  DummyPost(
    id: 'p39',
    author: 'maya_lestari',
    caption:
        'Sudah ada yang mengerjakan tugas ERD Sistem Basis Data?\n'
        'Aku masih bingung relasi 1-N dan N-N di kasus rental buku. Bisa diskusi bareng?',
    tagIds: [4, 7],
    imageUrls: [
      'https://picsum.photos/seed/wts-p39-1/1280/720',
      'https://picsum.photos/seed/wts-p39-2/1000/1000',
    ],
    createdAgo: Duration(hours: 2),
    expiresIn: Duration(days: 5),
    up: 12,
  ),
  DummyPost(
    id: 'p40',
    author: 'ilham_r',
    caption:
        'Kunci motor tertinggal di parkiran timur\n'
        'Gantungan berbentuk robot kecil warna biru. Sudah dititipkan di pos satpam parkir, silakan diambil.',
    tagIds: [9],
    imageUrls: [
      'https://picsum.photos/seed/wts-p40-1/1000/1000',
      'https://picsum.photos/seed/wts-p40-2/960/640',
    ],
    closed: true,
    createdAgo: Duration(days: 4),
    expiresIn: Duration(days: 2),
    editedAgo: Duration(days: 3),
    up: 14,
  ),
  DummyPost(
    id: 'p41',
    author: 'rina_putri',
    caption:
        'Template laporan keuangan UMKM (Excel) gratis\n'
        'Sudah ada rumus jurnal umum sampai neraca saldo. Komen kalau mau, nanti kukirim lewat chat.',
    tagIds: [7, 2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p41-1/960/640',
      'https://picsum.photos/seed/wts-p41-2/800/600',
      'https://picsum.photos/seed/wts-p41-3/800/1000',
    ],
    createdAgo: Duration(hours: 14),
    expiresIn: Duration(days: 16),
    up: 36,
  ),
  DummyPost(
    id: 'p42',
    author: 'galih_wicaksono',
    caption:
        'Open tim robot line follower\n'
        'Butuh 1 orang yang paham PID dan desain PCB untuk kompetisi regional bulan depan. Latihan Rabu dan Sabtu.',
    tagIds: [6],
    imageUrls: [
      'https://picsum.photos/seed/wts-p42-1/800/600',
      'https://picsum.photos/seed/wts-p42-2/800/1000',
      'https://picsum.photos/seed/wts-p42-3/1280/720',
      'https://picsum.photos/seed/wts-p42-4/1000/1000',
    ],
    createdAgo: Duration(hours: 8),
    expiresIn: Duration(days: 11),
    up: 27,
  ),
  DummyPost(
    id: 'p43',
    author: 'anisa_rahma',
    caption:
        'Kuesioner penggunaan dompet digital di kalangan mahasiswa\n'
        'Cuma 4 menit, bantu aku lulus mata kuliah metodologi penelitian ya.',
    tagIds: [1],
    imageUrls: [
      'https://picsum.photos/seed/wts-p43-1/800/1000',
    ],
    questionnaire: DummyQuestionnaire(
      link: 'https://forms.gle/contoh-dompet-digital',
      deadlineIn: Duration(days: 3),
      durationMin: 4,
    ),
    createdAgo: Duration(hours: 6),
    expiresIn: Duration(days: 3),
    up: 9,
  ),
  DummyPost(
    id: 'p44',
    author: 'reza_firmansyah',
    caption:
        'Flutter atau React Native untuk proyek akhir?\n'
        'Lagi mau mulai proyek akhir. Bagaimana pengalaman kalian soal performa dan kemudahan belajar?',
    tagIds: [10, 7],
    imageUrls: [
      'https://picsum.photos/seed/wts-p44-1/1280/720',
      'https://picsum.photos/seed/wts-p44-2/1000/1000',
    ],
    createdAgo: Duration(days: 1, hours: 2),
    expiresIn: Duration(days: 24),
    up: 38,
    down: 3,
  ),
  DummyPost(
    id: 'p45',
    author: 'putri_ayu',
    caption:
        'Workshop desain UI gratis di Studio DKV\n'
        'Bawa laptop sendiri, kita praktik Figma dari wireframe sampai prototipe. Kuota 25 orang.',
    tagIds: [6, 10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p45-1/1000/1000',
      'https://picsum.photos/seed/wts-p45-2/960/640',
      'https://picsum.photos/seed/wts-p45-3/800/600',
    ],
    createdAgo: Duration(hours: 18),
    expiresIn: Duration(days: 5),
    up: 46,
  ),
  DummyPost(
    id: 'p46',
    author: 'dimas_aji',
    caption:
        'Rapat terbuka himpunan soal iuran\n'
        'Transparansi anggaran semester ini dibahas hari Rabu jam 16.00 di Ruang Seminar. Semua anggota boleh hadir.',
    tagIds: [3, 2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p46-1/960/640',
    ],
    createdAgo: Duration(days: 1, hours: 10),
    expiresIn: Duration(days: 4),
    up: 11,
  ),
  DummyPost(
    id: 'p47',
    author: 'yoga_pratama',
    caption:
        'Bantu debug rangkaian Arduino sensor ultrasonik\n'
        'Nilainya selalu 0 padahal wiring sudah dicek berulang. Ada yang pernah mengalami?',
    tagIds: [4, 7],
    imageUrls: [
      'https://picsum.photos/seed/wts-p47-1/800/600',
      'https://picsum.photos/seed/wts-p47-2/800/1000',
      'https://picsum.photos/seed/wts-p47-3/1280/720',
    ],
    createdAgo: Duration(hours: 3, minutes: 30),
    expiresIn: Duration(days: 9),
    up: 10,
  ),
  DummyPost(
    id: 'p48',
    author: 'hendra_gunawan',
    caption:
        'Cari rekan magang bareng di startup logistik\n'
        'Kami berdua sudah diterima, butuh 1 orang front end lagi supaya tim lengkap.',
    tagIds: [8],
    imageUrls: [
      'https://picsum.photos/seed/wts-p48-1/800/1000',
    ],
    createdAgo: Duration(days: 2, hours: 6),
    expiresIn: Duration(days: 6),
    up: 16,
  ),
  DummyPost(
    id: 'p49',
    author: 'bagas_nugroho',
    caption:
        'WTB kalkulator keuangan HP 12C\n'
        'Untuk kuliah akuntansi manajemen. Sudah dapat dari kakak tingkat, terima kasih semua!',
    tagIds: [5],
    imageUrls: [
      'https://picsum.photos/seed/wts-p49-1/1280/720',
    ],
    closed: true,
    createdAgo: Duration(days: 3, hours: 4),
    expiresIn: Duration(days: 4),
    up: 3,
  ),
  DummyPost(
    id: 'p50',
    author: 'kevin_alamsyah',
    caption:
        'Kartu e-money hilang di area kantin\n'
        'Warna hitam dengan stiker bola. Kalau ada yang menemukan mohon kabari, ada imbalan es kopi.',
    tagIds: [9],
    imageUrls: [
      'https://picsum.photos/seed/wts-p50-1/1000/1000',
    ],
    createdAgo: Duration(hours: 20),
    expiresIn: Duration(days: 10),
    up: 13,
  ),
  DummyPost(
    id: 'p51',
    author: 'arif_hidayat',
    caption:
        'Catatan Jaringan Komputer: subnetting dan routing\n'
        'Rangkuman 12 halaman beserta latihan soal. Komen kalau mau, nanti kubagikan filenya.',
    tagIds: [7],
    imageUrls: [
      'https://picsum.photos/seed/wts-p51-1/960/640',
      'https://picsum.photos/seed/wts-p51-2/800/600',
      'https://picsum.photos/seed/wts-p51-3/800/1000',
    ],
    createdAgo: Duration(days: 1, hours: 12),
    expiresIn: Duration(days: 19),
    up: 34,
  ),
  DummyPost(
    id: 'p52',
    author: 'fikri_maulana',
    caption:
        'Futsal antar prodi pekan depan\n'
        'Tim Teknik Komputer masih kurang 2 pemain. Latihan Selasa dan Kamis sore di lapangan belakang.',
    tagIds: [6, 10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p52-1/800/600',
      'https://picsum.photos/seed/wts-p52-2/800/1000',
      'https://picsum.photos/seed/wts-p52-3/1280/720',
    ],
    createdAgo: Duration(hours: 16),
    expiresIn: Duration(days: 7),
    up: 20,
  ),
  DummyPost(
    id: 'p53',
    author: 'raka_adiputra',
    caption:
        'Kran dan lampu rusak di Gedung C sudah dilaporkan\n'
        'Terima kasih yang sudah melapor. Teknisi dijadwalkan datang Senin, mohon bersabar.',
    tagIds: [2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p53-1/800/1000',
      'https://picsum.photos/seed/wts-p53-2/1280/720',
    ],
    createdAgo: Duration(hours: 22),
    expiresIn: Duration(days: 6),
    up: 24,
  ),
  DummyPost(
    id: 'p54',
    author: 'bayu_setiawan',
    anonymous: true,
    caption:
        'Tips hemat anak kos akhir bulan\n'
        'Selain nasi telur, ada saran lain? Aku sedang mencoba meal prep untuk tiga hari sekaligus.',
    tagIds: [10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p54-1/1280/720',
      'https://picsum.photos/seed/wts-p54-2/1000/1000',
      'https://picsum.photos/seed/wts-p54-3/960/640',
    ],
    createdAgo: Duration(hours: 11),
    expiresIn: Duration(days: 22),
    up: 52,
    down: 1,
  ),
  DummyPost(
    id: 'p55',
    author: 'surya_pranata',
    caption:
        'Perlu tidak ikut lebih dari dua organisasi?\n'
        'Aku mulai kewalahan dengan jadwal rapat. Mohon sharing cara kalian membagi waktu.',
    tagIds: [3, 10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p55-1/1000/1000',
    ],
    createdAgo: Duration(days: 2, hours: 8),
    expiresIn: Duration(days: 15),
    up: 30,
  ),
  DummyPost(
    id: 'p56',
    author: 'nadia_putri',
    caption:
        'Cari partner baca jurnal berbahasa Inggris\n'
        'Tiap Jumat sore di taman kampus, 2 jam, bahas satu paper bergantian. Level pemula tidak masalah.',
    tagIds: [7, 4],
    imageUrls: [
      'https://picsum.photos/seed/wts-p56-1/960/640',
      'https://picsum.photos/seed/wts-p56-2/800/600',
    ],
    createdAgo: Duration(days: 1, hours: 18),
    expiresIn: Duration(days: 21),
    up: 17,
  ),
  DummyPost(
    id: 'p57',
    author: 'rian_pratama',
    caption:
        'WTB power bank 10000 mAh yang masih awet\n'
        'Bukan yang sudah menggembung ya. Budget 80rb, bisa COD di Kantin.',
    tagIds: [5],
    imageUrls: [
      'https://picsum.photos/seed/wts-p57-1/800/600',
      'https://picsum.photos/seed/wts-p57-2/800/1000',
    ],
    createdAgo: Duration(hours: 13),
    expiresIn: Duration(days: 8),
    up: 5,
  ),
  DummyPost(
    id: 'p58',
    author: 'siti_aisyah',
    caption:
        'Lomba esai nasional tema pendidikan digital\n'
        'Deadline akhir bulan, maksimal 1500 kata, juara 1 mendapat 3 juta. Ada yang mau review draf bareng?',
    tagIds: [6],
    imageUrls: [
      'https://picsum.photos/seed/wts-p58-1/800/1000',
    ],
    createdAgo: Duration(days: 3, hours: 3),
    expiresIn: Duration(days: 17),
    up: 28,
  ),
  DummyPost(
    id: 'p59',
    author: 'maya_lestari',
    anonymous: true,
    caption:
        'Kalian pernah burnout semester ini?\n'
        'Rasanya semua tugas menumpuk. Bagaimana cara kalian pulih tanpa bolos kuliah?',
    tagIds: [10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p59-1/1280/720',
    ],
    createdAgo: Duration(days: 1, hours: 6),
    expiresIn: Duration(days: 26),
    up: 65,
    down: 2,
  ),
  DummyPost(
    id: 'p60',
    author: 'ilham_r',
    caption:
        'Magang remote 2 bulan: pengolah data survei\n'
        'Cocok untuk Teknik Komputer dan Sistem Informasi, bisa dari kos. Uang saku 1,5 juta.',
    tagIds: [8, 2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p60-1/1000/1000',
    ],
    createdAgo: Duration(days: 2, hours: 12),
    expiresIn: Duration(days: 3),
    up: 19,
  ),
  DummyPost(
    id: 'p61',
    author: 'rina_putri',
    caption:
        'Kuesioner kepuasan layanan kantin kampus\n'
        'Bantu aku mengisi, tiga menit saja. Hasilnya nanti kubagikan di sini.',
    tagIds: [1],
    imageUrls: [
      'https://picsum.photos/seed/wts-p61-1/960/640',
      'https://picsum.photos/seed/wts-p61-2/800/600',
    ],
    questionnaire: DummyQuestionnaire(
      link: 'https://forms.gle/contoh-kantin',
      deadlineIn: Duration(days: 5),
      durationMin: 3,
    ),
    createdAgo: Duration(hours: 9),
    expiresIn: Duration(days: 5),
    up: 21,
  ),
  DummyPost(
    id: 'p62',
    author: 'budi_santoso',
    caption:
        'Jaket denim ketinggalan di Lab 3\n'
        'Ukuran L, ada pin kecil bendera di kerah. Sudah kutitipkan ke laboran.',
    tagIds: [9],
    imageUrls: [
      'https://picsum.photos/seed/wts-p62-1/800/600',
      'https://picsum.photos/seed/wts-p62-2/800/1000',
    ],
    createdAgo: Duration(days: 3, hours: 12),
    expiresIn: Duration(days: 1),
    up: 6,
  ),
  DummyPost(
    id: 'p63',
    author: 'fajar_k',
    caption:
        'Rekomendasi buku clean code dan arsitektur perangkat lunak\n'
        'Siapa yang pernah membaca? Buku mana yang cocok untuk pemula?',
    tagIds: [7, 10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p63-1/800/1000',
      'https://picsum.photos/seed/wts-p63-2/1280/720',
      'https://picsum.photos/seed/wts-p63-3/1000/1000',
    ],
    createdAgo: Duration(days: 1, hours: 20),
    expiresIn: Duration(days: 23),
    up: 25,
  ),
  DummyPost(
    id: 'p64',
    author: 'galih_wicaksono',
    caption:
        'WTB mikrokontroler STM32 Nucleo\n'
        'Cari yang masih berfungsi, bonus kabel USB lebih bagus. Budget 250rb.',
    tagIds: [5],
    imageUrls: [
      'https://picsum.photos/seed/wts-p64-1/1280/720',
      'https://picsum.photos/seed/wts-p64-2/1000/1000',
    ],
    createdAgo: Duration(days: 1, hours: 1),
    expiresIn: Duration(days: 7),
    up: 4,
  ),
  DummyPost(
    id: 'p65',
    author: 'anisa_rahma',
    caption:
        'Bazar kuliner Sabtu depan, stand masih dibuka\n'
        'Biaya sewa 25rb per stand. Prioritas makanan ringan dan minuman. Daftar lewat komentar.',
    tagIds: [6, 3],
    imageUrls: [
      'https://picsum.photos/seed/wts-p65-1/1000/1000',
      'https://picsum.photos/seed/wts-p65-2/960/640',
      'https://picsum.photos/seed/wts-p65-3/800/600',
      'https://picsum.photos/seed/wts-p65-4/800/1000',
      'https://picsum.photos/seed/wts-p65-5/1280/720',
    ],
    createdAgo: Duration(hours: 15),
    expiresIn: Duration(days: 6),
    up: 49,
  ),
  DummyPost(
    id: 'p66',
    author: 'dimas_aji',
    caption:
        'Cari freelancer desain logo untuk kedai teh\n'
        'Budget 200-300rb, revisi dua kali. Kirim portofolio via DM.',
    tagIds: [8],
    imageUrls: [
      'https://picsum.photos/seed/wts-p66-1/960/640',
      'https://picsum.photos/seed/wts-p66-2/800/600',
    ],
    createdAgo: Duration(days: 1, hours: 9),
    expiresIn: Duration(days: 4),
    up: 23,
  ),
  DummyPost(
    id: 'p67',
    author: 'putri_ayu',
    caption:
        'Tugas tipografi: mohon feedback komposisi poster\n'
        'Tema musik tradisional, mana yang paling mudah dibaca menurut kalian?',
    tagIds: [4, 6],
    imageUrls: [
      'https://picsum.photos/seed/wts-p67-1/800/600',
      'https://picsum.photos/seed/wts-p67-2/800/1000',
      'https://picsum.photos/seed/wts-p67-3/1280/720',
      'https://picsum.photos/seed/wts-p67-4/1000/1000',
    ],
    createdAgo: Duration(hours: 5, minutes: 30),
    expiresIn: Duration(days: 8),
    up: 32,
  ),
  DummyPost(
    id: 'p68',
    author: 'kopma_np',
    caption:
        'Pemadaman listrik terjadwal Minggu pagi\n'
        'PLN melakukan pemeliharaan jaringan pukul 08.00-12.00. Lab dan ruang kopma tutup selama itu.',
    tagIds: [2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p68-1/800/1000',
    ],
    createdAgo: Duration(hours: 20),
    expiresIn: Duration(days: 2),
    up: 40,
  ),
  DummyPost(
    id: 'p69',
    author: 'hendra_gunawan',
    caption:
        'Study group persiapan sertifikasi dasar jaringan\n'
        'Tiap Senin dan Kamis malam via Discord, gratis, maksimal 10 orang.',
    tagIds: [7],
    imageUrls: [
      'https://picsum.photos/seed/wts-p69-1/1280/720',
    ],
    createdAgo: Duration(days: 2, hours: 2),
    expiresIn: Duration(days: 14),
    up: 18,
  ),
  DummyPost(
    id: 'p70',
    author: 'bagas_nugroho',
    caption:
        'Debat santai: kerja dulu atau langsung S2?\n'
        'Beda pandangan dengan temanku. Kalian pilih yang mana dan kenapa?',
    tagIds: [10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p70-1/1000/1000',
    ],
    createdAgo: Duration(days: 4, hours: 6),
    expiresIn: Duration(days: 20),
    editedAgo: Duration(days: 4),
    up: 37,
    down: 5,
  ),
  DummyPost(
    id: 'p71',
    author: 'kevin_alamsyah',
    caption:
        'Lomba CTF tingkat mahasiswa, pendaftaran tim\n'
        'Tim 3 orang, format jeopardy, online. Aku butuh yang paham kriptografi.',
    tagIds: [6, 8],
    imageUrls: [
      'https://picsum.photos/seed/wts-p71-1/960/640',
      'https://picsum.photos/seed/wts-p71-2/800/600',
    ],
    createdAgo: Duration(days: 1, hours: 15),
    expiresIn: Duration(days: 9),
    up: 26,
  ),
];
