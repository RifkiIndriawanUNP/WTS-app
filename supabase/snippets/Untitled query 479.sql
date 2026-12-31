-- =============================================================================
-- WTS | seed_contoh_konten.sql  -  KONTEN CONTOH UNTUK DATABASE LOKAL SAJA
-- 30 postingan (Home) + 30 produk (Market). JANGAN dijalankan di production.
-- Prasyarat: akun dev1..dev4 sudah ada (seed_dev_users.sql) dan seed.sql
-- (tags, prodi, meeting_points) sudah jalan. Aman dijalankan berulang kali:
-- baris lama bertanda [seed] dihapus dulu.
-- Foto tidak dibuat (butuh upload ke Storage): aplikasi menampilkan placeholder.
-- =============================================================================
do $$
declare
  authors  uuid[] := array[
    '00000000-0000-0000-0000-000000000102',   -- dev2
    '00000000-0000-0000-0000-000000000103',   -- dev3
    '00000000-0000-0000-0000-000000000104'];  -- dev4
  ptags    smallint[];   -- tag timeline
  ctags    smallint[];   -- kategori produk
  mpoints  smallint[];
  prodis   smallint[];
  captions text[] := array[
    'Ada yang punya kisi-kisi UTS Basis Data? Boleh minta tolong share.',
    'Info: perpustakaan buka sampai jam 21.00 selama minggu ujian.',
    'Open recruitment panitia event kampus, daftar sebelum Jumat ya!',
    'Cari teman kelompok tugas besar Pemrograman Web, sisa 2 slot.',
    'WTB: kalkulator scientific bekas, budget maksimal 100rb.',
    'Lomba poster ilmiah tingkat nasional, deadline akhir bulan ini.',
    'Ada yang tahu dosen pembimbing yang cepat respon? Butuh saran.',
    'Mohon isi kuesioner skripsi saya, hanya 5 menit. Terima kasih!',
    'Lowongan magang remote untuk mahasiswa semester 5 ke atas.',
    'Kantin lantai 2 sekarang punya menu baru, enak banget.'];
  titles   text[] := array[
    'Modul Praktikum Basis Data','Jas Lab Putih Ukuran L','ESP32 DevKit V1',
    'Kalkulator Casio fx-991ID','Laptop Lenovo ThinkPad T480','Proyektor Mini Portable',
    'Buku Kalkulus Purcell','Almamater Ukuran M','Breadboard 830 Titik',
    'Mouse Wireless Logitech','Kipas Angin Meja','Rice Cooker Mini',
    'Lampu Belajar LED','Arduino Uno R3','Headset Gaming'];
  i int; pid uuid; seller uuid; kind text; cond text; price bigint; mp smallint;
begin
  select array_agg(id order by sort_order) into ptags from public.tags where scope = 'timeline';
  select array_agg(id order by sort_order) into ctags from public.tags where scope = 'product';
  select array_agg(id order by sort_order) into mpoints from public.meeting_points;
  select array_agg(id order by id) into prodis from public.prodi;

  if ptags is null or ctags is null or mpoints is null then
    raise exception 'tags / meeting_points kosong: jalankan seed.sql dulu';
  end if;

  -- bersihkan seed lama
  delete from public.posts    where caption like '[seed]%';
  delete from public.products where title   like '[seed]%';

  -- ---------------- 30 postingan ----------------
  for i in 1..30 loop
    insert into public.posts (author_id, is_anonymous, caption, upvotes, downvotes, created_at)
    values (
      authors[1 + (i % 3)],
      (i % 6 = 0),                                   -- tiap postingan ke-6 anonim
      '[seed] ' || captions[1 + (i % array_length(captions,1))] || ' (#' || i || ')',
      (random() * 40)::int, (random() * 5)::int,
      now() - make_interval(hours => i * 3))
    returning id into pid;
    insert into public.post_tags (post_id, tag_id) values (pid, ptags[1 + (i % array_length(ptags,1))]);
  end loop;

  -- ---------------- 30 produk ----------------
  for i in 1..30 loop
    seller := authors[1 + (i % 3)];
    kind   := case when i % 4 = 0 then 'rent' else 'sell' end;
    cond   := case when i % 3 = 0 then 'new' else 'used' end;
    price  := (10 + (i * 7) % 90) * 5000;           -- 50rb .. 500rb
    mp     := mpoints[1 + (i % array_length(mpoints,1))];
    insert into public.products (
      seller_id, title, description, listing_type, price, rent_unit, deposit,
      condition, defect_note, usage_note, negotiable, meeting_point_id, prodi_id,
      created_at)
    values (
      seller,
      '[seed] ' || titles[1 + (i % array_length(titles,1))] || ' #' || i,
      'Barang contoh nomor ' || i || '. Kondisi terawat, siap COD di kampus.',
      kind::public.listing_type, price,
      case when kind = 'rent' then 'week'::public.rent_unit end,
      case when kind = 'rent' then price end,
      cond::public.item_condition,
      case when cond = 'used' then 'Ada sedikit lecet pemakaian' end,
      case when cond = 'used' then 'Dipakai 1 semester' end,
      (i % 2 = 0), mp, prodis[1 + (i % array_length(prodis,1))],
      now() - make_interval(hours => i * 5))
    returning id into pid;
    insert into public.product_tags (product_id, tag_id) values (pid, ctags[1 + (i % array_length(ctags,1))]);
  end loop;

  raise notice 'seed_contoh_konten: 30 postingan + 30 produk dibuat';
end $$;