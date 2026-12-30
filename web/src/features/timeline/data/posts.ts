// Dibuat dari lib/dummy (postingan)
import type { Post } from "../domain/post";

export const tags = ["Kuesioner", "Informasi", "Organisasi", "Tugas", "WTB", "Event/Lomba", "Akademik", "Magang/Loker", "Kehilangan/Penemuan", "Diskusi", "Lainnya"];

export const posts: Post[] = [
 {
  "id": "p1",
  "author": "wts_resmi",
  "anonymous": false,
  "official": true,
  "title": "Pengumuman: Jadwal UTS Genap",
  "content": "Jadwal UTS sudah terbit di portal akademik. Cek ruang dan jam ujianmu paling lambat Jumat. Info lengkap: https://nusaputra.ac.id/akademik",
  "tags": [
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p1-1/800/600",
   "https://picsum.photos/seed/wts-p1-2/800/1000"
  ],
  "ageMin": 300,
  "expiresMin": 28800,
  "up": 64,
  "down": 0,
  "comments": 7,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p2",
  "author": "rian_pratama",
  "anonymous": true,
  "official": false,
  "title": "Rekomendasi materi & kisi-kisi UTS Kalkulus Lanjut Pak Bambang?",
  "content": "Ada yang punya catatan atau rangkuman bab 3-5? Boleh dibagikan di sini ya, makasih banyak.",
  "tags": [
   "Akademik",
   "Tugas"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p2-1/800/1000",
   "https://picsum.photos/seed/wts-p2-2/1280/720",
   "https://picsum.photos/seed/wts-p2-3/1000/1000"
  ],
  "ageMin": 15,
  "expiresMin": 41760,
  "up": 45,
  "down": 3,
  "comments": 8,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p3",
  "author": "nadia_putri",
  "anonymous": false,
  "official": false,
  "title": "Mohon bantuan isi kuesioner skripsi",
  "content": "Responden: mahasiswa aktif semua prodi. Cuma ±5 menit, terima kasih banyak! Nanti saya traktir es teh buat 10 responden pertama.",
  "tags": [
   "Kuesioner"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p3-1/1280/720"
  ],
  "ageMin": 120,
  "expiresMin": 5760,
  "up": 21,
  "down": 0,
  "comments": 6,
  "closed": false,
  "edited": false,
  "link": "https://forms.gle/contoh-kuesioner"
 },
 {
  "id": "p4",
  "author": "rian_pratama",
  "anonymous": false,
  "official": false,
  "title": "Cari jas lab ukuran M, bekas juga tidak apa-apa. Area kampus saja, bisa COD. Budget maksimal 60rb.",
  "content": "",
  "tags": [
   "WTB"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p4-1/1000/1000",
   "https://picsum.photos/seed/wts-p4-2/960/640"
  ],
  "ageMin": 420,
  "expiresMin": 8640,
  "up": 6,
  "down": 0,
  "comments": 4,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p5",
  "author": "siti_aisyah",
  "anonymous": false,
  "official": false,
  "title": "Dompet cokelat tertinggal di Gedung B lantai 2",
  "content": "Ada KTM atas nama mahasiswa Manajemen. Sudah dititipkan ke satpam gedung B, silakan diambil dengan menunjukkan KTM.",
  "tags": [
   "Kehilangan/Penemuan"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p5-1/960/640"
  ],
  "ageMin": 540,
  "expiresMin": 17280,
  "up": 33,
  "down": 0,
  "comments": 5,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p6",
  "author": "bem_nusaputra",
  "anonymous": false,
  "official": false,
  "title": "Open recruitment BEM periode baru",
  "content": "BEM membuka pendaftaran staf divisi kominfo, acara, dan kewirausahaan. Pendaftaran sampai 25 November, formulir di link bio kami.",
  "tags": [
   "Organisasi",
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p6-1/800/600",
   "https://picsum.photos/seed/wts-p6-2/800/1000"
  ],
  "ageMin": 1200,
  "expiresMin": 14400,
  "up": 58,
  "down": 0,
  "comments": 7,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p7",
  "author": "dina_kamila",
  "anonymous": false,
  "official": false,
  "title": "Lomba desain poster tingkat nasional",
  "content": "Hadiah total 10 juta, tim maksimal 3 orang. Ada yang mau ikut bareng? Aku butuh satu orang yang jago ilustrasi.",
  "tags": [
   "Event/Lomba"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p7-1/800/1000"
  ],
  "ageMin": 1620,
  "expiresMin": 18720,
  "up": 17,
  "down": 0,
  "comments": 6,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p8",
  "author": "maya_lestari",
  "anonymous": true,
  "official": false,
  "title": "Mending lulus tepat waktu atau punya banyak pengalaman organisasi?",
  "content": "Lagi bimbang nih di semester 5. Boleh minta pendapat kakak-kakak yang sudah lulus atau yang sedang skripsi.",
  "tags": [
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p8-1/1280/720"
  ],
  "ageMin": 1920,
  "expiresMin": 40320,
  "up": 40,
  "down": 5,
  "comments": 10,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p9",
  "author": "fajar_k",
  "anonymous": false,
  "official": false,
  "title": "Info magang backend 3 bulan",
  "content": "Startup lokal di Sukabumi buka magang backend (Node/Go), bisa remote setengah. Ada uang saku. DM aku untuk detailnya.",
  "tags": [
   "Magang/Loker"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p9-1/1000/1000"
  ],
  "ageMin": 2880,
  "expiresMin": 2880,
  "up": 27,
  "down": 0,
  "comments": 5,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p10",
  "author": "budi_santoso",
  "anonymous": false,
  "official": false,
  "title": "WTB buku Struktur Data edisi terbaru, boleh fotokopi bersih. Sudah dapat dari kakak tingkat, terima kasih semua!",
  "content": "",
  "tags": [
   "WTB"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p10-1/960/640",
   "https://picsum.photos/seed/wts-p10-2/800/600"
  ],
  "ageMin": 4320,
  "expiresMin": 7200,
  "up": 4,
  "down": 0,
  "comments": 3,
  "closed": true,
  "edited": true,
  "link": null
 },
 {
  "id": "p11",
  "author": "preview_user",
  "anonymous": false,
  "official": false,
  "title": "Tips lulus praktikum jaringan komputer tanpa begadang? Modul lab minggu ini lumayan berat buatku.",
  "content": "",
  "tags": [
   "Akademik"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p11-1/800/600"
  ],
  "ageMin": 5760,
  "expiresMin": 37440,
  "up": 11,
  "down": 0,
  "comments": 5,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p12",
  "author": "maya_lestari",
  "anonymous": false,
  "official": false,
  "title": "Siapa yang punya akses jurnal IEEE? Butuh 2 paper untuk tinjauan pustaka, nanti saya kirim judulnya lewat chat.",
  "content": "",
  "tags": [
   "Tugas",
   "Akademik"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p12-1/800/1000"
  ],
  "ageMin": 7200,
  "expiresMin": 4320,
  "up": 9,
  "down": 0,
  "comments": 2,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p13",
  "author": "ilham_r",
  "anonymous": false,
  "official": false,
  "title": "Charger laptop ASUS ketinggalan di perpustakaan",
  "content": "Warna hitam, ada stiker bintang di kabel. Kalau ada yang menemukan mohon kabari ya.",
  "tags": [
   "Kehilangan/Penemuan"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p13-1/1280/720"
  ],
  "ageMin": 8640,
  "expiresMin": 1200,
  "up": 5,
  "down": 0,
  "comments": 1,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p14",
  "author": "himpunan_ti",
  "anonymous": false,
  "official": false,
  "title": "Webinar karier data science gratis, Sabtu ini jam 09.00 via Zoom. Dapat e-sertifikat. Daftar lewat link di bawah.",
  "content": "https://contoh.id/webinar-data",
  "tags": [
   "Event/Lomba",
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p14-1/1000/1000",
   "https://picsum.photos/seed/wts-p14-2/960/640",
   "https://picsum.photos/seed/wts-p14-3/800/600"
  ],
  "ageMin": 10080,
  "expiresMin": 12960,
  "up": 36,
  "down": 0,
  "comments": 4,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p15",
  "author": "preview_user",
  "anonymous": false,
  "official": false,
  "title": "Ada yang mau bentuk tim lomba debat antar kampus?",
  "content": "Butuh 2 orang lagi, latihan seminggu dua kali di sore hari. Yang berminat boleh komen.",
  "tags": [
   "Event/Lomba",
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p15-1/960/640"
  ],
  "ageMin": 180,
  "expiresMin": 38880,
  "up": 3,
  "down": 0,
  "comments": 2,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p19",
  "author": "rina_putri",
  "anonymous": false,
  "official": false,
  "title": "Rangkuman Akuntansi Biaya bab 1-4 (gratis)",
  "content": "Sudah saya rapikan jadi satu PDF, ada contoh soal dan pembahasannya. Komen kalau mau, nanti saya kirim lewat chat.",
  "tags": [
   "Akademik",
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p19-1/800/600",
   "https://picsum.photos/seed/wts-p19-2/800/1000"
  ],
  "ageMin": 660,
  "expiresMin": 25920,
  "up": 19,
  "down": 0,
  "comments": 4,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p20",
  "author": "preview_user",
  "anonymous": false,
  "official": false,
  "title": "Cari teman belajar bareng Struktur Data tiap Rabu sore di perpustakaan. Level pemula tidak apa-apa, yang penting mau konsisten.",
  "content": "",
  "tags": [
   "Akademik",
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p20-1/800/1000"
  ],
  "ageMin": 3240,
  "expiresMin": 31680,
  "up": 8,
  "down": 0,
  "comments": 3,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p21",
  "author": "wts_resmi",
  "anonymous": false,
  "official": true,
  "title": "Tips aman COD di kampus",
  "content": "Bertemu di titik ramai (perpustakaan, kantin), periksa barang dulu, dan jangan membayar sebelum bertemu. Laporkan akun mencurigakan lewat menu titik tiga.",
  "tags": [
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p21-1/1280/720"
  ],
  "ageMin": 4560,
  "expiresMin": 36000,
  "up": 52,
  "down": 0,
  "comments": 3,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p17",
  "author": "budi_santoso",
  "anonymous": true,
  "official": false,
  "title": "Ini orangnya yang kemarin tidak mengembalikan buku. Kosnya di Jl. Mawar No. 4, HP 0812-xxxx-xxxx.",
  "content": "",
  "tags": [
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p17-1/960/640"
  ],
  "ageMin": 840,
  "expiresMin": 23040,
  "up": 2,
  "down": 9,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p22",
  "author": "wts_resmi",
  "anonymous": false,
  "official": true,
  "title": "Pembaruan aplikasi WTS v1.3",
  "content": "Fitur simpan postingan dan filter gambar sudah tersedia. Perbarui lewat toko aplikasi, lalu kabari kami kalau menemukan bug.",
  "tags": [
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p22-1/800/600",
   "https://picsum.photos/seed/wts-p22-2/800/1000"
  ],
  "ageMin": 180,
  "expiresMin": 36000,
  "up": 71,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p23",
  "author": "wts_resmi",
  "anonymous": false,
  "official": true,
  "title": "Jadwal layanan kampus saat tanggal merah",
  "content": "Layanan administrasi tutup pada hari libur nasional. Pengajuan surat keterangan aktif kuliah bisa lewat portal sebelum pukul 15.00.",
  "tags": [
   "Informasi",
   "Organisasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p23-1/800/1000"
  ],
  "ageMin": 1560,
  "expiresMin": 17280,
  "up": 48,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p24",
  "author": "bem_nusaputra",
  "anonymous": false,
  "official": false,
  "title": "Bakti sosial desa binaan akhir bulan",
  "content": "Butuh 30 relawan untuk mengajar, membersihkan balai desa, dan membagikan buku bekas. Transport ditanggung panitia. Daftar lewat kolom komentar.",
  "tags": [
   "Organisasi",
   "Event/Lomba"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p24-1/1280/720",
   "https://picsum.photos/seed/wts-p24-2/1000/1000",
   "https://picsum.photos/seed/wts-p24-3/960/640",
   "https://picsum.photos/seed/wts-p24-4/800/600"
  ],
  "ageMin": 360,
  "expiresMin": 20160,
  "up": 39,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p25",
  "author": "bem_nusaputra",
  "anonymous": false,
  "official": false,
  "title": "Hasil survei fasilitas kampus semester ini",
  "content": "Kantin dan wifi masih jadi keluhan terbanyak. Ringkasan lengkap ada di gambar, silakan beri masukan di komentar.",
  "tags": [
   "Informasi",
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p25-1/1000/1000",
   "https://picsum.photos/seed/wts-p25-2/960/640",
   "https://picsum.photos/seed/wts-p25-3/800/600"
  ],
  "ageMin": 1680,
  "expiresMin": 25920,
  "up": 57,
  "down": 2,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p26",
  "author": "himpunan_ti",
  "anonymous": false,
  "official": false,
  "title": "Hackathon internal 24 jam: Bangun Solusi Kampus",
  "content": "Tim 3-4 orang, tema smart campus. Total hadiah 5 juta plus sertifikat. Pendaftaran dibuka sampai Jumat.",
  "tags": [
   "Event/Lomba",
   "Akademik"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p26-1/960/640",
   "https://picsum.photos/seed/wts-p26-2/800/600",
   "https://picsum.photos/seed/wts-p26-3/800/1000",
   "https://picsum.photos/seed/wts-p26-4/1280/720"
  ],
  "ageMin": 540,
  "expiresMin": 8640,
  "up": 44,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p27",
  "author": "himpunan_ti",
  "anonymous": false,
  "official": false,
  "title": "Sharing session: roadmap belajar backend dari nol",
  "content": "Kakak tingkat angkatan 2021 berbagi pengalaman belajar Go dan basis data. Kamis sore di Lab 2, gratis.",
  "tags": [
   "Akademik"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p27-1/800/600",
   "https://picsum.photos/seed/wts-p27-2/800/1000"
  ],
  "ageMin": 2880,
  "expiresMin": 4320,
  "up": 29,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p28",
  "author": "ukm_fotografi",
  "anonymous": false,
  "official": false,
  "title": "Pameran foto Sudut Kampus dibuka untuk umum",
  "content": "Sebanyak 40 karya anggota dipajang di selasar Gedung A. Ada voting karya favorit berhadiah voucher cetak foto.",
  "tags": [
   "Event/Lomba",
   "Organisasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p28-1/800/1000",
   "https://picsum.photos/seed/wts-p28-2/1280/720",
   "https://picsum.photos/seed/wts-p28-3/1000/1000",
   "https://picsum.photos/seed/wts-p28-4/960/640",
   "https://picsum.photos/seed/wts-p28-5/800/600"
  ],
  "ageMin": 720,
  "expiresMin": 11520,
  "up": 62,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p29",
  "author": "ukm_fotografi",
  "anonymous": false,
  "official": false,
  "title": "Photowalk Pelabuhan Ratu Sabtu pagi",
  "content": "Berangkat 05.30 dari gerbang kampus, bawa kamera atau ponsel. Terbuka untuk pemula, nanti ada sesi kurasi hasil foto.",
  "tags": [
   "Event/Lomba"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p29-1/1280/720",
   "https://picsum.photos/seed/wts-p29-2/1000/1000",
   "https://picsum.photos/seed/wts-p29-3/960/640",
   "https://picsum.photos/seed/wts-p29-4/800/600"
  ],
  "ageMin": 1920,
  "expiresMin": 5760,
  "up": 35,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p30",
  "author": "kopma_np",
  "anonymous": false,
  "official": false,
  "title": "Koperasi mahasiswa buka lapak buku murah",
  "content": "Buku bekas dan alat tulis diskon sampai 50 persen selama dua minggu di depan perpustakaan.",
  "tags": [
   "Informasi",
   "Organisasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p30-1/1000/1000",
   "https://picsum.photos/seed/wts-p30-2/960/640",
   "https://picsum.photos/seed/wts-p30-3/800/600"
  ],
  "ageMin": 300,
  "expiresMin": 18720,
  "up": 26,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p31",
  "author": "nadia_putri",
  "anonymous": false,
  "official": false,
  "title": "Kuesioner skripsi: kebiasaan belajar mahasiswa",
  "content": "Responden mahasiswa aktif semester 3-7. Isi sekitar 7 menit, data hanya dipakai untuk penelitian. Terima kasih!",
  "tags": [
   "Kuesioner"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p31-1/960/640"
  ],
  "ageMin": 240,
  "expiresMin": 8640,
  "up": 18,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": "https://forms.gle/contoh-kebiasaan-belajar"
 },
 {
  "id": "p32",
  "author": "rian_pratama",
  "anonymous": true,
  "official": false,
  "title": "Kuliah hybrid lebih efektif atau tidak?",
  "content": "Aku sering ketiduran kalau kuliah online, tapi bolak-balik ke kampus juga capek. Gimana pengalaman kalian?",
  "tags": [
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p32-1/800/600"
  ],
  "ageMin": 90,
  "expiresMin": 40320,
  "up": 33,
  "down": 4,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p33",
  "author": "siti_aisyah",
  "anonymous": false,
  "official": false,
  "title": "Cari panitia seksi dokumentasi dan konsumsi",
  "content": "Acara seminar kewirausahaan bulan depan. Butuh 4 orang lagi, dapat sertifikat panitia dan makan siang.",
  "tags": [
   "Event/Lomba",
   "Organisasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p33-1/800/1000",
   "https://picsum.photos/seed/wts-p33-2/1280/720"
  ],
  "ageMin": 420,
  "expiresMin": 14400,
  "up": 15,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p34",
  "author": "dina_kamila",
  "anonymous": false,
  "official": false,
  "title": "Portofolio ilustrasi: poster edukasi sampah plastik",
  "content": "Baru selesai dua poster untuk lomba. Mohon kritik dan saran soal warna dan tipografinya ya.",
  "tags": [
   "Event/Lomba"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p34-1/1280/720",
   "https://picsum.photos/seed/wts-p34-2/1000/1000",
   "https://picsum.photos/seed/wts-p34-3/960/640",
   "https://picsum.photos/seed/wts-p34-4/800/600"
  ],
  "ageMin": 1440,
  "expiresMin": 28800,
  "up": 41,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p35",
  "author": "dina_kamila",
  "anonymous": false,
  "official": false,
  "title": "WTB kertas A3 dan cat air bekas masih layak",
  "content": "Untuk latihan sketsa tugas ilustrasi. Budget santai, bisa COD di kampus.",
  "tags": [
   "WTB"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p35-1/1000/1000",
   "https://picsum.photos/seed/wts-p35-2/960/640"
  ],
  "ageMin": 3060,
  "expiresMin": 7200,
  "up": 7,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p36",
  "author": "fajar_k",
  "anonymous": false,
  "official": false,
  "title": "Lowongan part-time admin media sosial",
  "content": "UMKM kopi dekat kampus cari 1 orang, jam fleksibel di luar kuliah. Gaji mingguan. Kirim portofolio lewat DM.",
  "tags": [
   "Magang/Loker"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p36-1/960/640",
   "https://picsum.photos/seed/wts-p36-2/800/600"
  ],
  "ageMin": 1740,
  "expiresMin": 10080,
  "up": 31,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p37",
  "author": "fajar_k",
  "anonymous": false,
  "official": false,
  "title": "Info program magang bersertifikat 4 bulan",
  "content": "Buka untuk semester 5 ke atas, ada uang saku dan mentor. Tautan pendaftaran ada di profilku.",
  "tags": [
   "Magang/Loker",
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p37-1/800/600"
  ],
  "ageMin": 4320,
  "expiresMin": 2880,
  "up": 22,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p38",
  "author": "budi_santoso",
  "anonymous": false,
  "official": false,
  "title": "WTB osiloskop bekas untuk praktikum elektronika",
  "content": "Budget sampai 400rb, kondisi masih menyala. Bisa COD di kampus.",
  "tags": [
   "WTB"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p38-1/800/1000",
   "https://picsum.photos/seed/wts-p38-2/1280/720"
  ],
  "ageMin": 600,
  "expiresMin": 12960,
  "up": 8,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p39",
  "author": "maya_lestari",
  "anonymous": false,
  "official": false,
  "title": "Sudah ada yang mengerjakan tugas ERD Sistem Basis Data?",
  "content": "Aku masih bingung relasi 1-N dan N-N di kasus rental buku. Bisa diskusi bareng?",
  "tags": [
   "Tugas",
   "Akademik"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p39-1/1280/720",
   "https://picsum.photos/seed/wts-p39-2/1000/1000"
  ],
  "ageMin": 120,
  "expiresMin": 7200,
  "up": 12,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p40",
  "author": "ilham_r",
  "anonymous": false,
  "official": false,
  "title": "Kunci motor tertinggal di parkiran timur",
  "content": "Gantungan berbentuk robot kecil warna biru. Sudah dititipkan di pos satpam parkir, silakan diambil.",
  "tags": [
   "Kehilangan/Penemuan"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p40-1/1000/1000",
   "https://picsum.photos/seed/wts-p40-2/960/640"
  ],
  "ageMin": 5760,
  "expiresMin": 2880,
  "up": 14,
  "down": 0,
  "comments": 0,
  "closed": true,
  "edited": true,
  "link": null
 },
 {
  "id": "p41",
  "author": "rina_putri",
  "anonymous": false,
  "official": false,
  "title": "Template laporan keuangan UMKM (Excel) gratis",
  "content": "Sudah ada rumus jurnal umum sampai neraca saldo. Komen kalau mau, nanti kukirim lewat chat.",
  "tags": [
   "Akademik",
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p41-1/960/640",
   "https://picsum.photos/seed/wts-p41-2/800/600",
   "https://picsum.photos/seed/wts-p41-3/800/1000"
  ],
  "ageMin": 840,
  "expiresMin": 23040,
  "up": 36,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p42",
  "author": "galih_wicaksono",
  "anonymous": false,
  "official": false,
  "title": "Open tim robot line follower",
  "content": "Butuh 1 orang yang paham PID dan desain PCB untuk kompetisi regional bulan depan. Latihan Rabu dan Sabtu.",
  "tags": [
   "Event/Lomba"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p42-1/800/600",
   "https://picsum.photos/seed/wts-p42-2/800/1000",
   "https://picsum.photos/seed/wts-p42-3/1280/720",
   "https://picsum.photos/seed/wts-p42-4/1000/1000"
  ],
  "ageMin": 480,
  "expiresMin": 15840,
  "up": 27,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p43",
  "author": "anisa_rahma",
  "anonymous": false,
  "official": false,
  "title": "Kuesioner penggunaan dompet digital di kalangan mahasiswa",
  "content": "Cuma 4 menit, bantu aku lulus mata kuliah metodologi penelitian ya.",
  "tags": [
   "Kuesioner"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p43-1/800/1000"
  ],
  "ageMin": 360,
  "expiresMin": 4320,
  "up": 9,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": "https://forms.gle/contoh-dompet-digital"
 },
 {
  "id": "p44",
  "author": "reza_firmansyah",
  "anonymous": false,
  "official": false,
  "title": "Flutter atau React Native untuk proyek akhir?",
  "content": "Lagi mau mulai proyek akhir. Bagaimana pengalaman kalian soal performa dan kemudahan belajar?",
  "tags": [
   "Diskusi",
   "Akademik"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p44-1/1280/720",
   "https://picsum.photos/seed/wts-p44-2/1000/1000"
  ],
  "ageMin": 1560,
  "expiresMin": 34560,
  "up": 38,
  "down": 3,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p45",
  "author": "putri_ayu",
  "anonymous": false,
  "official": false,
  "title": "Workshop desain UI gratis di Studio DKV",
  "content": "Bawa laptop sendiri, kita praktik Figma dari wireframe sampai prototipe. Kuota 25 orang.",
  "tags": [
   "Event/Lomba",
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p45-1/1000/1000",
   "https://picsum.photos/seed/wts-p45-2/960/640",
   "https://picsum.photos/seed/wts-p45-3/800/600"
  ],
  "ageMin": 1080,
  "expiresMin": 7200,
  "up": 46,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p46",
  "author": "dimas_aji",
  "anonymous": false,
  "official": false,
  "title": "Rapat terbuka himpunan soal iuran",
  "content": "Transparansi anggaran semester ini dibahas hari Rabu jam 16.00 di Ruang Seminar. Semua anggota boleh hadir.",
  "tags": [
   "Organisasi",
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p46-1/960/640"
  ],
  "ageMin": 2040,
  "expiresMin": 5760,
  "up": 11,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p47",
  "author": "yoga_pratama",
  "anonymous": false,
  "official": false,
  "title": "Bantu debug rangkaian Arduino sensor ultrasonik",
  "content": "Nilainya selalu 0 padahal wiring sudah dicek berulang. Ada yang pernah mengalami?",
  "tags": [
   "Tugas",
   "Akademik"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p47-1/800/600",
   "https://picsum.photos/seed/wts-p47-2/800/1000",
   "https://picsum.photos/seed/wts-p47-3/1280/720"
  ],
  "ageMin": 210,
  "expiresMin": 12960,
  "up": 10,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p48",
  "author": "hendra_gunawan",
  "anonymous": false,
  "official": false,
  "title": "Cari rekan magang bareng di startup logistik",
  "content": "Kami berdua sudah diterima, butuh 1 orang front end lagi supaya tim lengkap.",
  "tags": [
   "Magang/Loker"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p48-1/800/1000"
  ],
  "ageMin": 3240,
  "expiresMin": 8640,
  "up": 16,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p49",
  "author": "bagas_nugroho",
  "anonymous": false,
  "official": false,
  "title": "WTB kalkulator keuangan HP 12C",
  "content": "Untuk kuliah akuntansi manajemen. Sudah dapat dari kakak tingkat, terima kasih semua!",
  "tags": [
   "WTB"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p49-1/1280/720"
  ],
  "ageMin": 4560,
  "expiresMin": 5760,
  "up": 3,
  "down": 0,
  "comments": 0,
  "closed": true,
  "edited": false,
  "link": null
 },
 {
  "id": "p50",
  "author": "kevin_alamsyah",
  "anonymous": false,
  "official": false,
  "title": "Kartu e-money hilang di area kantin",
  "content": "Warna hitam dengan stiker bola. Kalau ada yang menemukan mohon kabari, ada imbalan es kopi.",
  "tags": [
   "Kehilangan/Penemuan"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p50-1/1000/1000"
  ],
  "ageMin": 1200,
  "expiresMin": 14400,
  "up": 13,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p51",
  "author": "arif_hidayat",
  "anonymous": false,
  "official": false,
  "title": "Catatan Jaringan Komputer: subnetting dan routing",
  "content": "Rangkuman 12 halaman beserta latihan soal. Komen kalau mau, nanti kubagikan filenya.",
  "tags": [
   "Akademik"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p51-1/960/640",
   "https://picsum.photos/seed/wts-p51-2/800/600",
   "https://picsum.photos/seed/wts-p51-3/800/1000"
  ],
  "ageMin": 2160,
  "expiresMin": 27360,
  "up": 34,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p52",
  "author": "fikri_maulana",
  "anonymous": false,
  "official": false,
  "title": "Futsal antar prodi pekan depan",
  "content": "Tim Teknik Komputer masih kurang 2 pemain. Latihan Selasa dan Kamis sore di lapangan belakang.",
  "tags": [
   "Event/Lomba",
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p52-1/800/600",
   "https://picsum.photos/seed/wts-p52-2/800/1000",
   "https://picsum.photos/seed/wts-p52-3/1280/720"
  ],
  "ageMin": 960,
  "expiresMin": 10080,
  "up": 20,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p53",
  "author": "raka_adiputra",
  "anonymous": false,
  "official": false,
  "title": "Kran dan lampu rusak di Gedung C sudah dilaporkan",
  "content": "Terima kasih yang sudah melapor. Teknisi dijadwalkan datang Senin, mohon bersabar.",
  "tags": [
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p53-1/800/1000",
   "https://picsum.photos/seed/wts-p53-2/1280/720"
  ],
  "ageMin": 1320,
  "expiresMin": 8640,
  "up": 24,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p54",
  "author": "bayu_setiawan",
  "anonymous": true,
  "official": false,
  "title": "Tips hemat anak kos akhir bulan",
  "content": "Selain nasi telur, ada saran lain? Aku sedang mencoba meal prep untuk tiga hari sekaligus.",
  "tags": [
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p54-1/1280/720",
   "https://picsum.photos/seed/wts-p54-2/1000/1000",
   "https://picsum.photos/seed/wts-p54-3/960/640"
  ],
  "ageMin": 660,
  "expiresMin": 31680,
  "up": 52,
  "down": 1,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p55",
  "author": "surya_pranata",
  "anonymous": false,
  "official": false,
  "title": "Perlu tidak ikut lebih dari dua organisasi?",
  "content": "Aku mulai kewalahan dengan jadwal rapat. Mohon sharing cara kalian membagi waktu.",
  "tags": [
   "Organisasi",
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p55-1/1000/1000"
  ],
  "ageMin": 3360,
  "expiresMin": 21600,
  "up": 30,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p56",
  "author": "nadia_putri",
  "anonymous": false,
  "official": false,
  "title": "Cari partner baca jurnal berbahasa Inggris",
  "content": "Tiap Jumat sore di taman kampus, 2 jam, bahas satu paper bergantian. Level pemula tidak masalah.",
  "tags": [
   "Akademik",
   "Tugas"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p56-1/960/640",
   "https://picsum.photos/seed/wts-p56-2/800/600"
  ],
  "ageMin": 2520,
  "expiresMin": 30240,
  "up": 17,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p57",
  "author": "rian_pratama",
  "anonymous": false,
  "official": false,
  "title": "WTB power bank 10000 mAh yang masih awet",
  "content": "Bukan yang sudah menggembung ya. Budget 80rb, bisa COD di Kantin.",
  "tags": [
   "WTB"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p57-1/800/600",
   "https://picsum.photos/seed/wts-p57-2/800/1000"
  ],
  "ageMin": 780,
  "expiresMin": 11520,
  "up": 5,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p58",
  "author": "siti_aisyah",
  "anonymous": false,
  "official": false,
  "title": "Lomba esai nasional tema pendidikan digital",
  "content": "Deadline akhir bulan, maksimal 1500 kata, juara 1 mendapat 3 juta. Ada yang mau review draf bareng?",
  "tags": [
   "Event/Lomba"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p58-1/800/1000"
  ],
  "ageMin": 4500,
  "expiresMin": 24480,
  "up": 28,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p59",
  "author": "maya_lestari",
  "anonymous": true,
  "official": false,
  "title": "Kalian pernah burnout semester ini?",
  "content": "Rasanya semua tugas menumpuk. Bagaimana cara kalian pulih tanpa bolos kuliah?",
  "tags": [
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p59-1/1280/720"
  ],
  "ageMin": 1800,
  "expiresMin": 37440,
  "up": 65,
  "down": 2,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p60",
  "author": "ilham_r",
  "anonymous": false,
  "official": false,
  "title": "Magang remote 2 bulan: pengolah data survei",
  "content": "Cocok untuk Teknik Komputer dan Sistem Informasi, bisa dari kos. Uang saku 1,5 juta.",
  "tags": [
   "Magang/Loker",
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p60-1/1000/1000"
  ],
  "ageMin": 3600,
  "expiresMin": 4320,
  "up": 19,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p61",
  "author": "rina_putri",
  "anonymous": false,
  "official": false,
  "title": "Kuesioner kepuasan layanan kantin kampus",
  "content": "Bantu aku mengisi, tiga menit saja. Hasilnya nanti kubagikan di sini.",
  "tags": [
   "Kuesioner"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p61-1/960/640",
   "https://picsum.photos/seed/wts-p61-2/800/600"
  ],
  "ageMin": 540,
  "expiresMin": 7200,
  "up": 21,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": "https://forms.gle/contoh-kantin"
 },
 {
  "id": "p62",
  "author": "budi_santoso",
  "anonymous": false,
  "official": false,
  "title": "Jaket denim ketinggalan di Lab 3",
  "content": "Ukuran L, ada pin kecil bendera di kerah. Sudah kutitipkan ke laboran.",
  "tags": [
   "Kehilangan/Penemuan"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p62-1/800/600",
   "https://picsum.photos/seed/wts-p62-2/800/1000"
  ],
  "ageMin": 5040,
  "expiresMin": 1440,
  "up": 6,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p63",
  "author": "fajar_k",
  "anonymous": false,
  "official": false,
  "title": "Rekomendasi buku clean code dan arsitektur perangkat lunak",
  "content": "Siapa yang pernah membaca? Buku mana yang cocok untuk pemula?",
  "tags": [
   "Akademik",
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p63-1/800/1000",
   "https://picsum.photos/seed/wts-p63-2/1280/720",
   "https://picsum.photos/seed/wts-p63-3/1000/1000"
  ],
  "ageMin": 2640,
  "expiresMin": 33120,
  "up": 25,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p64",
  "author": "galih_wicaksono",
  "anonymous": false,
  "official": false,
  "title": "WTB mikrokontroler STM32 Nucleo",
  "content": "Cari yang masih berfungsi, bonus kabel USB lebih bagus. Budget 250rb.",
  "tags": [
   "WTB"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p64-1/1280/720",
   "https://picsum.photos/seed/wts-p64-2/1000/1000"
  ],
  "ageMin": 1500,
  "expiresMin": 10080,
  "up": 4,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p65",
  "author": "anisa_rahma",
  "anonymous": false,
  "official": false,
  "title": "Bazar kuliner Sabtu depan, stand masih dibuka",
  "content": "Biaya sewa 25rb per stand. Prioritas makanan ringan dan minuman. Daftar lewat komentar.",
  "tags": [
   "Event/Lomba",
   "Organisasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p65-1/1000/1000",
   "https://picsum.photos/seed/wts-p65-2/960/640",
   "https://picsum.photos/seed/wts-p65-3/800/600",
   "https://picsum.photos/seed/wts-p65-4/800/1000",
   "https://picsum.photos/seed/wts-p65-5/1280/720"
  ],
  "ageMin": 900,
  "expiresMin": 8640,
  "up": 49,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p66",
  "author": "dimas_aji",
  "anonymous": false,
  "official": false,
  "title": "Cari freelancer desain logo untuk kedai teh",
  "content": "Budget 200-300rb, revisi dua kali. Kirim portofolio via DM.",
  "tags": [
   "Magang/Loker"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p66-1/960/640",
   "https://picsum.photos/seed/wts-p66-2/800/600"
  ],
  "ageMin": 1980,
  "expiresMin": 5760,
  "up": 23,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p67",
  "author": "putri_ayu",
  "anonymous": false,
  "official": false,
  "title": "Tugas tipografi: mohon feedback komposisi poster",
  "content": "Tema musik tradisional, mana yang paling mudah dibaca menurut kalian?",
  "tags": [
   "Tugas",
   "Event/Lomba"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p67-1/800/600",
   "https://picsum.photos/seed/wts-p67-2/800/1000",
   "https://picsum.photos/seed/wts-p67-3/1280/720",
   "https://picsum.photos/seed/wts-p67-4/1000/1000"
  ],
  "ageMin": 330,
  "expiresMin": 11520,
  "up": 32,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p68",
  "author": "kopma_np",
  "anonymous": false,
  "official": false,
  "title": "Pemadaman listrik terjadwal Minggu pagi",
  "content": "PLN melakukan pemeliharaan jaringan pukul 08.00-12.00. Lab dan ruang kopma tutup selama itu.",
  "tags": [
   "Informasi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p68-1/800/1000"
  ],
  "ageMin": 1200,
  "expiresMin": 2880,
  "up": 40,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p69",
  "author": "hendra_gunawan",
  "anonymous": false,
  "official": false,
  "title": "Study group persiapan sertifikasi dasar jaringan",
  "content": "Tiap Senin dan Kamis malam via Discord, gratis, maksimal 10 orang.",
  "tags": [
   "Akademik"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p69-1/1280/720"
  ],
  "ageMin": 3000,
  "expiresMin": 20160,
  "up": 18,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 },
 {
  "id": "p70",
  "author": "bagas_nugroho",
  "anonymous": false,
  "official": false,
  "title": "Debat santai: kerja dulu atau langsung S2?",
  "content": "Beda pandangan dengan temanku. Kalian pilih yang mana dan kenapa?",
  "tags": [
   "Diskusi"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p70-1/1000/1000"
  ],
  "ageMin": 6120,
  "expiresMin": 28800,
  "up": 37,
  "down": 5,
  "comments": 0,
  "closed": false,
  "edited": true,
  "link": null
 },
 {
  "id": "p71",
  "author": "kevin_alamsyah",
  "anonymous": false,
  "official": false,
  "title": "Lomba CTF tingkat mahasiswa, pendaftaran tim",
  "content": "Tim 3 orang, format jeopardy, online. Aku butuh yang paham kriptografi.",
  "tags": [
   "Event/Lomba",
   "Magang/Loker"
  ],
  "images": [
   "https://picsum.photos/seed/wts-p71-1/960/640",
   "https://picsum.photos/seed/wts-p71-2/800/600"
  ],
  "ageMin": 2340,
  "expiresMin": 12960,
  "up": 26,
  "down": 0,
  "comments": 0,
  "closed": false,
  "edited": false,
  "link": null
 }
];
