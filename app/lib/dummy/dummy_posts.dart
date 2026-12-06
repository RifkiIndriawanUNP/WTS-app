import 'dummy_posts_extra.dart';

/// Postingan contoh. Penulis = `username` akun di [kDummyAccounts].
/// Jumlah komentar TIDAK ditulis di sini: dihitung dari `dummy_comments.dart`.
class DummyPost {
  const DummyPost({
    required this.id,
    required this.author,
    required this.caption,
    required this.tagIds,
    required this.createdAgo,
    required this.expiresIn,
    this.anonymous = false,
    this.official = false,
    this.imageSeeds = const [],
    this.imageUrls = const [],
    this.questionnaire,
    this.closed = false,
    this.editedAgo,
    this.up = 0,
    this.down = 0,
    this.hidden = false,
  });

  final String id;

  /// Username penulis (anonim pun tetap punya penulis; hanya admin yang bisa
  /// membukanya lewat alat moderasi).
  final String author;
  final String caption;

  /// Id tag (lihat kFakeTags di fake_post_repository.dart).
  final List<int> tagIds;
  final Duration createdAgo;
  final Duration expiresIn;
  final bool anonymous;
  final bool official;
  final List<int> imageSeeds;

  /// Gambar berupa URL (jaringan). Tampil setelah [imageSeeds].
  final List<String> imageUrls;
  final DummyQuestionnaire? questionnaire;
  final bool closed;
  final Duration? editedAgo;
  final int up;
  final int down;

  /// Sudah disembunyikan moderasi sejak awal (tidak tampil di mana pun
  /// sampai dipulihkan lewat antrean moderasi).
  final bool hidden;
}

class DummyQuestionnaire {
  const DummyQuestionnaire({
    required this.link,
    this.deadlineIn,
    this.durationMin,
  });

  final String link;
  final Duration? deadlineIn;
  final int? durationMin;
}

/// Daftar postingan contoh (urutan tidak berarti; feed mengurutkan sendiri).
const List<DummyPost> kDummyPosts = [
  DummyPost(
    id: 'p1',
    author: 'wts_resmi',
    official: true,
    caption:
        'Pengumuman: Jadwal UTS Genap\n'
        'Jadwal UTS sudah terbit di portal akademik. Cek ruang dan jam ujianmu '
        'paling lambat Jumat. Info lengkap: https://nusaputra.ac.id/akademik',
    tagIds: [2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p1-1/800/600',
      'https://picsum.photos/seed/wts-p1-2/800/1000',
    ],
    createdAgo: Duration(hours: 5),
    expiresIn: Duration(days: 20),
    up: 64,
  ),
  DummyPost(
    id: 'p2',
    author: 'rian_pratama',
    anonymous: true,
    caption:
        'Rekomendasi materi & kisi-kisi UTS Kalkulus Lanjut Pak Bambang?\n'
        'Ada yang punya catatan atau rangkuman bab 3-5? Boleh dibagikan di sini ya, makasih banyak.',
    tagIds: [7, 4],
    imageUrls: [
      'https://picsum.photos/seed/wts-p2-1/800/1000',
      'https://picsum.photos/seed/wts-p2-2/1280/720',
      'https://picsum.photos/seed/wts-p2-3/1000/1000',
    ],
    createdAgo: Duration(minutes: 15),
    expiresIn: Duration(days: 29),
    up: 45,
    down: 3,
  ),
  DummyPost(
    id: 'p3',
    author: 'nadia_putri',
    caption:
        'Mohon bantuan isi kuesioner skripsi\n'
        'Responden: mahasiswa aktif semua prodi. Cuma ±5 menit, terima kasih banyak! '
        'Nanti saya traktir es teh buat 10 responden pertama.',
    tagIds: [1],
    imageUrls: [
      'https://picsum.photos/seed/wts-p3-1/1280/720',
    ],
    questionnaire: DummyQuestionnaire(
      link: 'https://forms.gle/contoh-kuesioner',
      deadlineIn: Duration(days: 4),
      durationMin: 5,
    ),
    createdAgo: Duration(hours: 2),
    expiresIn: Duration(days: 4),
    up: 21,
  ),
  DummyPost(
    id: 'p4',
    author: 'rian_pratama',
    caption:
        'Cari jas lab ukuran M, bekas juga tidak apa-apa. Area kampus saja, bisa COD. '
        'Budget maksimal 60rb.',
    tagIds: [5],
    imageUrls: [
      'https://picsum.photos/seed/wts-p4-1/1000/1000',
      'https://picsum.photos/seed/wts-p4-2/960/640',
    ],
    createdAgo: Duration(hours: 7),
    expiresIn: Duration(days: 6),
    up: 6,
  ),
  DummyPost(
    id: 'p5',
    author: 'siti_aisyah',
    caption:
        'Dompet cokelat tertinggal di Gedung B lantai 2\n'
        'Ada KTM atas nama mahasiswa Manajemen. Sudah dititipkan ke satpam gedung B, '
        'silakan diambil dengan menunjukkan KTM.',
    tagIds: [9],
    imageUrls: [
      'https://picsum.photos/seed/wts-p5-1/960/640',
    ],
    createdAgo: Duration(hours: 9),
    expiresIn: Duration(days: 12),
    up: 33,
  ),
  DummyPost(
    id: 'p6',
    author: 'bem_nusaputra',
    caption:
        'Open recruitment BEM periode baru\n'
        'BEM membuka pendaftaran staf divisi kominfo, acara, dan kewirausahaan. '
        'Pendaftaran sampai 25 November, formulir di link bio kami.',
    tagIds: [3, 2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p6-1/800/600',
      'https://picsum.photos/seed/wts-p6-2/800/1000',
    ],
    createdAgo: Duration(hours: 20),
    expiresIn: Duration(days: 10),
    up: 58,
  ),
  DummyPost(
    id: 'p7',
    author: 'dina_kamila',
    caption:
        'Lomba desain poster tingkat nasional\n'
        'Hadiah total 10 juta, tim maksimal 3 orang. Ada yang mau ikut bareng? '
        'Aku butuh satu orang yang jago ilustrasi.',
    tagIds: [6],
    imageUrls: [
      'https://picsum.photos/seed/wts-p7-1/800/1000',
    ],
    createdAgo: Duration(days: 1, hours: 3),
    expiresIn: Duration(days: 13),
    up: 17,
  ),
  DummyPost(
    id: 'p8',
    author: 'maya_lestari',
    anonymous: true,
    caption:
        'Mending lulus tepat waktu atau punya banyak pengalaman organisasi?\n'
        'Lagi bimbang nih di semester 5. Boleh minta pendapat kakak-kakak yang sudah lulus '
        'atau yang sedang skripsi.',
    tagIds: [10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p8-1/1280/720',
    ],
    createdAgo: Duration(days: 1, hours: 8),
    expiresIn: Duration(days: 28),
    up: 40,
    down: 5,
  ),
  DummyPost(
    id: 'p9',
    author: 'fajar_k',
    caption:
        'Info magang backend 3 bulan\n'
        'Startup lokal di Sukabumi buka magang backend (Node/Go), bisa remote setengah. '
        'Ada uang saku. DM aku untuk detailnya.',
    tagIds: [8],
    imageUrls: [
      'https://picsum.photos/seed/wts-p9-1/1000/1000',
    ],
    createdAgo: Duration(days: 2),
    expiresIn: Duration(days: 2),
    up: 27,
  ),
  DummyPost(
    id: 'p10',
    author: 'budi_santoso',
    caption:
        'WTB buku Struktur Data edisi terbaru, boleh fotokopi bersih. '
        'Sudah dapat dari kakak tingkat, terima kasih semua!',
    tagIds: [5],
    imageUrls: [
      'https://picsum.photos/seed/wts-p10-1/960/640',
      'https://picsum.photos/seed/wts-p10-2/800/600',
    ],
    closed: true,
    createdAgo: Duration(days: 3),
    expiresIn: Duration(days: 5),
    editedAgo: Duration(days: 2),
    up: 4,
  ),
  DummyPost(
    id: 'p11',
    author: 'preview_user',
    caption:
        'Tips lulus praktikum jaringan komputer tanpa begadang? '
        'Modul lab minggu ini lumayan berat buatku.',
    tagIds: [7],
    imageUrls: [
      'https://picsum.photos/seed/wts-p11-1/800/600',
    ],
    createdAgo: Duration(days: 4),
    expiresIn: Duration(days: 26),
    up: 11,
  ),
  DummyPost(
    id: 'p12',
    author: 'maya_lestari',
    caption:
        'Siapa yang punya akses jurnal IEEE? Butuh 2 paper untuk tinjauan pustaka, '
        'nanti saya kirim judulnya lewat chat.',
    tagIds: [4, 7],
    imageUrls: [
      'https://picsum.photos/seed/wts-p12-1/800/1000',
    ],
    createdAgo: Duration(days: 5),
    expiresIn: Duration(days: 3),
    up: 9,
  ),
  DummyPost(
    id: 'p13',
    author: 'ilham_r',
    caption:
        'Charger laptop ASUS ketinggalan di perpustakaan\n'
        'Warna hitam, ada stiker bintang di kabel. Kalau ada yang menemukan mohon kabari ya.',
    tagIds: [9],
    imageUrls: [
      'https://picsum.photos/seed/wts-p13-1/1280/720',
    ],
    createdAgo: Duration(days: 6),
    expiresIn: Duration(hours: 20),
    up: 5,
  ),
  DummyPost(
    id: 'p14',
    author: 'himpunan_ti',
    caption:
        'Webinar karier data science gratis, Sabtu ini jam 09.00 via Zoom. '
        'Dapat e-sertifikat. Daftar lewat link di bawah.\n'
        'https://contoh.id/webinar-data',
    tagIds: [6, 2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p14-1/1000/1000',
      'https://picsum.photos/seed/wts-p14-2/960/640',
      'https://picsum.photos/seed/wts-p14-3/800/600',
    ],
    createdAgo: Duration(days: 7),
    expiresIn: Duration(days: 9),
    up: 36,
  ),
  DummyPost(
    id: 'p15',
    author: 'preview_user',
    caption:
        'Ada yang mau bentuk tim lomba debat antar kampus?\n'
        'Butuh 2 orang lagi, latihan seminggu dua kali di sore hari. Yang berminat boleh komen.',
    tagIds: [6, 10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p15-1/960/640',
    ],
    createdAgo: Duration(hours: 3),
    expiresIn: Duration(days: 27),
    up: 3,
  ),
  DummyPost(
    id: 'p19',
    author: 'rina_putri',
    caption:
        'Rangkuman Akuntansi Biaya bab 1-4 (gratis)\n'
        'Sudah saya rapikan jadi satu PDF, ada contoh soal dan pembahasannya. '
        'Komen kalau mau, nanti saya kirim lewat chat.',
    tagIds: [7, 2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p19-1/800/600',
      'https://picsum.photos/seed/wts-p19-2/800/1000',
    ],
    createdAgo: Duration(hours: 11),
    expiresIn: Duration(days: 18),
    up: 19,
  ),
  DummyPost(
    id: 'p20',
    author: 'preview_user',
    caption:
        'Cari teman belajar bareng Struktur Data tiap Rabu sore di perpustakaan. '
        'Level pemula tidak apa-apa, yang penting mau konsisten.',
    tagIds: [7, 10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p20-1/800/1000',
    ],
    createdAgo: Duration(days: 2, hours: 6),
    expiresIn: Duration(days: 22),
    up: 8,
  ),
  DummyPost(
    id: 'p21',
    author: 'wts_resmi',
    official: true,
    caption:
        'Tips aman COD di kampus\n'
        'Bertemu di titik ramai (perpustakaan, kantin), periksa barang dulu, dan jangan '
        'membayar sebelum bertemu. Laporkan akun mencurigakan lewat menu titik tiga.',
    tagIds: [2],
    imageUrls: [
      'https://picsum.photos/seed/wts-p21-1/1280/720',
    ],
    createdAgo: Duration(days: 3, hours: 4),
    expiresIn: Duration(days: 25),
    up: 52,
  ),
  // ---- Konten yang terkait moderasi (lihat dummy_reports.dart) -------------
  DummyPost(
    id: 'p16',
    author: 'promo_kilat',
    hidden: true,
    caption:
        'DIJUAL cepat!! Paket data murah, chat WA saja, transfer dulu ya. '
        'Kunjungi bit.ly/paket-murah-banget',
    tagIds: [11],
    imageUrls: [
      'https://picsum.photos/seed/wts-p16-1/1000/1000',
      'https://picsum.photos/seed/wts-p16-2/960/640',
    ],
    createdAgo: Duration(hours: 7),
    expiresIn: Duration(days: 23),
    up: 1,
    down: 14,
  ),
  DummyPost(
    id: 'p17',
    author: 'budi_santoso',
    anonymous: true,
    caption:
        'Ini orangnya yang kemarin tidak mengembalikan buku. '
        'Kosnya di Jl. Mawar No. 4, HP 0812-xxxx-xxxx.',
    tagIds: [10],
    imageUrls: [
      'https://picsum.photos/seed/wts-p17-1/960/640',
    ],
    createdAgo: Duration(hours: 14),
    expiresIn: Duration(days: 16),
    up: 2,
    down: 9,
  ),
  DummyPost(
    id: 'p18',
    author: 'akun_lama',
    hidden: true,
    caption: '(Konten dewasa, disembunyikan moderator)',
    tagIds: [11],
    createdAgo: Duration(days: 4),
    expiresIn: Duration(days: 20),
    down: 20,
  ),
  // ---- Postingan tambahan (dummy_posts_extra.dart) -------------------------
  ...kExtraDummyPosts,
];
