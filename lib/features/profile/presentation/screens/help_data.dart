import 'package:flutter/material.dart';

/// Satu pertanyaan + jawaban di Pusat Bantuan.
class HelpFaq {
  const HelpFaq(
    this.question,
    this.answer, {
    this.tag,
    this.icon = Icons.check_rounded,
    this.callout,
  });

  final String question;
  final String answer;

  /// Chip kecil di samping pertanyaan (mis. "COD").
  final String? tag;
  final IconData icon;

  /// Judul kotak peringatan hijau (mis. "Penting"); null = kotak biasa.
  final String? callout;
}

/// Satu langkah bernomor di halaman panduan.
class HelpStep {
  const HelpStep(
    this.title,
    this.desc,
    this.icon,
    this.color,
    this.bg, {
    this.chip,
  });

  final String title;
  final String desc;
  final IconData icon;
  final Color color;
  final Color bg;

  /// Teks monospace kecil di bawah judul (mis. "@nusaputra.ac.id").
  final String? chip;
}

/// Isi satu halaman panduan topik.
class HelpGuide {
  const HelpGuide({
    required this.id,
    required this.title,
    required this.banner,
    required this.heading,
    this.countLabel,
    this.steps = const [],
    this.stepsInCard = false,
    this.faqs = const [],
    this.faqHeading = 'Pertanyaan sering diajukan',
    this.note,
    this.topicStyle = false,
  });

  final String id;
  final String title;
  final String banner;
  final String heading;
  final String? countLabel;
  final List<HelpStep> steps;

  /// true: judul "heading" berada di dalam kartu langkah (Panduan Singkat,
  /// Verifikasi).
  final bool stepsInCard;
  final List<HelpFaq> faqs;
  final String faqHeading;
  final (String, String)? note;

  /// true: daftar topik berupa akordeon penuh (Keamanan, Anonim).
  final bool topicStyle;
}

const Color _blue = Color(0xFF2563EB);
const Color _blueBg = Color(0xFFEEF2FD);

const List<HelpGuide> kHelpGuides = [
  HelpGuide(
    id: 'mulai',
    title: 'Panduan Singkat',
    banner: 'assets/images/help_banner_pemula.webp',
    heading: 'Langkah Mudah Memulai',
    stepsInCard: true,
    steps: [
      HelpStep(
        'Masuk dengan email kampus',
        'Pakai OTP atau Google @nusaputra.ac.id.',
        Icons.mail_outline_rounded,
        _blue,
        _blueBg,
        chip: '@nusaputra.ac.id',
      ),
      HelpStep(
        'Lengkapi profil',
        'Isi username, prodi, bio, dan foto.',
        Icons.badge_outlined,
        _blue,
        _blueBg,
      ),
      HelpStep(
        'Jelajahi Home',
        'Baca dan bagikan info kampus.',
        Icons.school_outlined,
        _blue,
        _blueBg,
      ),
      HelpStep(
        'Buka Market',
        'Cari, jual, atau sewakan barang.',
        Icons.shopping_bag_outlined,
        _blue,
        _blueBg,
      ),
    ],
    faqs: [
      HelpFaq(
        'Apakah perlu kata sandi?',
        'Ya. Kamu masuk dengan email kampus dan kata sandi, atau lewat Google. Kode OTP dipakai untuk memverifikasi email saat daftar dan saat lupa kata sandi.',
        icon: Icons.lock_open_rounded,
      ),
    ],
  ),
  HelpGuide(
    id: 'jual',
    title: 'Jual dan Beli',
    banner: 'assets/images/help_banner_seller.webp',
    heading: 'Cara memasang barang',
    countLabel: '4 Langkah',
    steps: [
      HelpStep(
        'Tekan tombol jual',
        'Ada di halaman Market.',
        Icons.add_box_outlined,
        Color(0xFF3B4BD8),
        Color(0xFFE2E6FF),
      ),
      HelpStep(
        'Tambah foto',
        'Maksimal 10 foto.',
        Icons.add_a_photo_outlined,
        Color(0xFFC2410C),
        Color(0xFFFDEBDD),
      ),
      HelpStep(
        'Isi detail',
        'Judul, harga, jual atau sewa, kondisi, dan kekurangan.',
        Icons.checklist_rounded,
        Color(0xFF15803D),
        Color(0xFFDDF8E8),
      ),
      HelpStep(
        'Unggah',
        'Perbarui status saat barang terjual atau tersewa.',
        Icons.cloud_upload_outlined,
        Color(0xFFB45309),
        Color(0xFFFFF1BF),
      ),
    ],
    faqs: [
      HelpFaq(
        'Berapa lama barang tayang?',
        '30 hari. Bisa diperpanjang maksimal 3 kali.',
        icon: Icons.calendar_today_outlined,
      ),
    ],
  ),
  HelpGuide(
    id: 'cod',
    title: 'Kesepakatan dan COD',
    banner: 'assets/images/help_banner_cod.webp',
    heading: 'Langkah Transaksi COD',
    countLabel: '5 Langkah',
    steps: [
      HelpStep(
        'Chat penjual',
        'Buka dari halaman detail produk.',
        Icons.chat_outlined,
        _blue,
        _blueBg,
      ),
      HelpStep(
        'Tawar harga',
        'Tawaran menunggu jawaban 24 jam.',
        Icons.handshake_outlined,
        _blue,
        _blueBg,
      ),
      HelpStep(
        'Sepakati titik temu',
        'Pilih tempat ramai di kampus.',
        Icons.location_on_outlined,
        _blue,
        _blueBg,
      ),
      HelpStep(
        'Berangkat dan sampai',
        'Perbarui status agar lawan transaksi tahu.',
        Icons.directions_walk_rounded,
        _blue,
        _blueBg,
      ),
      HelpStep(
        'Periksa lalu bayar',
        'Serah terima langsung, lalu penjual menandai terjual.',
        Icons.payments_outlined,
        _blue,
        _blueBg,
      ),
    ],
    note: (
      'Jangan membayar sebelum bertemu.',
      'Pastikan periksa barang langsung saat COD.',
    ),
  ),
  HelpGuide(
    id: 'aman',
    title: 'Keamanan Akun',
    banner: 'assets/images/help_banner_keamanan.webp',
    heading: 'Keamanan & Privasi',
    countLabel: '5 Topik',
    topicStyle: true,
    faqs: [
      HelpFaq(
        'Bagaimana menjaga akunku?',
        'Jangan bagikan kode OTP kepada siapa pun, termasuk yang mengaku admin.',
        icon: Icons.verified_user_outlined,
        callout: 'Penting',
      ),
      HelpFaq(
        'Bagaimana memblokir pengguna?',
        'Buka profil pengguna, ketuk menu titik tiga, lalu pilih Blokir. '
            'Daftar yang kamu blokir ada di Pengaturan > Pengguna diblokir.',
      ),
      HelpFaq(
        'Bagaimana melaporkan penipuan?',
        'Ketuk menu titik tiga pada postingan, chat, atau profil, pilih '
            'Laporkan, lalu pilih alasannya. Statusnya bisa dilihat di '
            'Pengaturan > Laporan saya.',
      ),
      HelpFaq(
        'Bagaimana menghapus akun?',
        'Buka Pengaturan, pilih Hapus akun, lalu ketik HAPUS untuk konfirmasi.',
      ),
      HelpFaq(
        'Apakah akun tidak aktif dihapus?',
        'Ya. Akun yang tidak masuk selama 6 bulan akan dihapus.',
      ),
    ],
  ),
  HelpGuide(
    id: 'anonim',
    title: 'Postingan dan Anonim',
    banner: 'assets/images/help_banner_anonim.webp',
    heading: 'Postingan & Anonim',
    countLabel: '4 Topik',
    topicStyle: true,
    faqs: [
      HelpFaq(
        'Bisakah postingan anonim dilacak?',
        'Pengguna lain tidak melihat identitasmu. Identitas tetap tersimpan '
            'untuk moderasi jika ada pelanggaran.',
        icon: Icons.chat_bubble_outline_rounded,
      ),
      HelpFaq(
        'Bagaimana membuat postingan anonim?',
        'Saat membuat postingan, aktifkan pilihan Anonim sebelum mengirim.',
      ),
      HelpFaq(
        'Berapa batas gambar dan tag?',
        'Maksimal 5 foto dan 2 tag untuk setiap postingan.',
      ),
      HelpFaq(
        'Kapan postingan dihapus?',
        'Kamu bisa menghapusnya kapan saja lewat menu titik tiga. Postingan '
            'yang melanggar aturan dapat dihapus admin.',
      ),
    ],
  ),
  HelpGuide(
    id: 'verif',
    title: 'Verifikasi',
    banner: 'assets/images/help_banner_verifikasi.webp',
    heading: 'Langkah Verifikasi',
    countLabel: '3 Langkah',
    stepsInCard: true,
    steps: [
      HelpStep(
        'Masukkan email kampus',
        'Harus berakhiran @nusaputra.ac.id.',
        Icons.mail_rounded,
        Color(0xFFDC2626),
        Color(0xFFFDE8E8),
      ),
      HelpStep(
        'Buka kotak masuk',
        'Cek juga folder spam.',
        Icons.inbox_rounded,
        Color(0xFF3B4BD8),
        Color(0xFFE2E6FF),
      ),
      HelpStep(
        'Masukkan kode OTP',
        'Minta kode baru jika belum diterima.',
        Icons.phonelink_lock_outlined,
        Color(0xFF7C3AED),
        Color(0xFFEFE7FF),
      ),
    ],
    faqs: [
      HelpFaq(
        'Kenapa akunku belum terverifikasi?',
        'Periksa ejaan email dan pastikan kode OTP sudah dimasukkan.',
        icon: Icons.info_outline_rounded,
      ),
    ],
  ),
];

/// Pertanyaan umum di halaman utama Pusat Bantuan (tiga pertama tampil dulu).
const List<HelpFaq> kHelpFaqs = [
  HelpFaq(
    'Bagaimana cara COD yang aman?',
    'Bertemu di titik ramai di kampus, periksa barang dulu, lalu bayar '
        'langsung. Jangan membayar sebelum bertemu.',
    tag: 'COD',
    icon: Icons.verified_user_outlined,
  ),
  HelpFaq(
    'Kenapa akunku belum terverifikasi?',
    'Verifikasi memakai OTP ke email kampus. Periksa ejaan email, cek folder '
        'spam, dan minta kode baru bila belum diterima.',
    tag: 'Verifikasi',
  ),
  HelpFaq(
    'Bisakah postingan anonim dilacak?',
    'Pengguna lain tidak melihat identitasmu. Identitas tetap tersimpan '
        'untuk moderasi jika ada pelanggaran.',
    tag: 'Anonim',
  ),
  HelpFaq(
    'Berapa lama tawaran berlaku?',
    'Tawaran menunggu jawaban 24 jam. Setelah itu tawaran kedaluwarsa dan '
        'bisa diajukan lagi, termasuk untuk COD.',
    tag: 'COD',
  ),
  HelpFaq(
    'Bagaimana cara membuat postingan pertama?',
    'Buka tab Home, ketuk tombol buat postingan, pilih 1–2 tag, tulis isinya, '
        'lalu kirim.',
  ),
  HelpFaq(
    'Bagaimana cara menjual barang?',
    'Buka tab Market, pilih tambah barang, isi foto, harga, dan titik temu. '
        'Barang tampil di profilmu pada tab Barang.',
  ),
  HelpFaq(
    'Bagaimana jika akunku diretas?',
    'Segera keluar dari semua perangkat dan hubungi admin lewat tombol '
        'Hubungi admin.',
  ),
];

/// Semua FAQ yang bisa dicari (utama + isi panduan), tanpa duplikat.
List<HelpFaq> allHelpFaqs() {
  final seen = <String>{};
  final out = <HelpFaq>[];
  for (final f in [
    ...kHelpFaqs,
    for (final g in kHelpGuides) ...g.faqs,
  ]) {
    if (seen.add(f.question)) out.add(f);
  }
  return out;
}
