-- =============================================================================
-- WTS | seed.sql : data referensi awal. IDEMPOTEN (aman dijalankan berulang kali).
-- Sumber: Analisis_Backend_WTS bagian 3. Kompatibel dengan skema 0001-0004.
-- CATATAN: kolom meeting_points.share_location & sort_order baru ada di 0006;
--          setelah 0006 jalan, ganti blok titik temu dengan versi final (bagian 3.6 analisis).
-- =============================================================================

-- ---------- Tag (11 linimasa, 10 produk) ----------
insert into public.tags (scope, name, slug, sort_order) values
  ('timeline','Kuesioner','kuesioner',1),
  ('timeline','Informasi','informasi',2),
  ('timeline','Organisasi','organisasi',3),
  ('timeline','Tugas','tugas',4),
  ('timeline','WTB','wtb',5),
  ('timeline','Event/Lomba','event-lomba',6),
  ('timeline','Akademik','akademik',7),
  ('timeline','Magang/Loker','magang-loker',8),
  ('timeline','Kehilangan/Penemuan','kehilangan-penemuan',9),
  ('timeline','Diskusi','diskusi',10),
  ('timeline','Lainnya','lainnya',11),
  ('product','Buku/Modul','buku-modul',1),
  ('product','Alat Praktikum','alat-praktikum',2),
  ('product','IoT','iot',3),
  ('product','Laptop & Aksesoris','laptop-aksesoris',4),
  ('product','Elektronik','elektronik',5),
  ('product','ATK','atk',6),
  ('product','Perlengkapan Kos','perlengkapan-kos',7),
  ('product','Pakaian/Almamater','pakaian-almamater',8),
  ('product','Jasa','jasa',9),
  ('product','Lainnya','lainnya',10)
on conflict (scope, slug) do update
  set name = excluded.name, sort_order = excluded.sort_order;

-- ---------- Prodi (17; "Lainnya" paling akhir karena urutan identity = urutan tampil) ----------
-- faculty sengaja NULL sampai ada data resmi.
insert into public.prodi (name) values
  ('Manajemen'),('Akuntansi'),('Teknik Sipil'),('Teknik Elektro'),('Teknik Mesin'),
  ('Teknologi Pangan'),('Bioteknologi'),('Teknik Informatika'),('Sistem Informasi'),
  ('Desain Komunikasi Visual'),('Administrasi Kesehatan'),('Ilmu Gizi'),('Fisioterapi'),
  ('Hukum'),('Pendidikan Guru Sekolah Dasar'),('Keperawatan'),('Lainnya')
on conflict (name) do nothing;

-- ---------- Titik temu COD (5) ----------
-- ---------- Titik temu COD (final; butuh 0006: share_location, sort_order, UNIQUE(name)) ----------
insert into public.meeting_points (name, description, share_location, sort_order) values
  ('Lobby Gedung Utama', 'Area ramai dekat resepsionis',                         false, 1),
  ('Perpustakaan',       'Area depan perpustakaan',                              false, 2),
  ('Kantin',             'Area kantin kampus, siang hari',                       false, 3),
  ('Dekat Pos Satpam',   'Area gerbang/parkir yang diawasi satpam',              false, 4),
  ('Luar Kampus',        'Area ramai di luar kampus, siang hari; saling kirim lokasi di chat', true, 5)
on conflict (name) do update
  set description = excluded.description, share_location = excluded.share_location, sort_order = excluded.sort_order;

-- ---------- Konfigurasi ----------
-- DO NOTHING: nilai yang sudah disetel admin di staging/produksi tidak ditimpa ulang.
-- (H8) rate_limit() tidak membatasi apa pun bila kunci/aksi tidak ada -> semua aksi WAJIB terisi.
insert into public.app_config (key, value) values
  ('min_app_version', '"1.0.0"'::jsonb),
  ('rate_limits', $json${
    "post":            {"max": 10, "window": "1 day"},
    "comment":         {"max": 5,  "window": "1 minute"},
    "message":         {"max": 30, "window": "1 minute"},
    "report":          {"max": 10, "window": "1 day"},
    "dm_new":          {"max": 20, "window": "1 day"},
    "market_chat_new": {"max": 20, "window": "1 day"},
    "offer":           {"max": 20, "window": "1 hour"},
    "product":         {"max": 5,  "window": "1 day"},
    "meetup":          {"max": 20, "window": "1 hour"},
    "admin_message":   {"max": 5,  "window": "1 day"}
  }$json$::jsonb)
on conflict (key) do nothing;
