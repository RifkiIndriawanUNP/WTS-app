-- =============================================================================
-- WTS | tests/seed.test.sql (pgTAP) : isi seed.sql. Prasyarat: supabase db reset (seed sudah jalan).
-- Idempotensi seed (jalankan 2x tanpa error/duplikat) diuji terpisah, lihat CATATAN_MINGGU1.md.
-- =============================================================================
begin;
create extension if not exists pgtap with schema extensions;
select * from no_plan();

select is((select count(*)::int from public.tags where scope = 'timeline' and is_active), 11, 'tag linimasa = 11');
select is((select count(*)::int from public.tags where scope = 'product'  and is_active), 10, 'tag produk = 10');
select is((select count(*)::int from public.prodi), 17, 'prodi = 17');
select is((select count(*)::int from public.meeting_points where is_active), 5, 'titik temu = 5');
select is((select count(*)::int from public.tags where scope = 'product' and slug in ('iot','jasa','atk')), 3,
          'tag produk baru: IoT, Jasa, ATK');
select is((select count(*)::int from public.tags where slug in ('jas-lab','alat-tulis-gambar')), 0,
          'tag lama (Jas Lab, Alat Tulis/Gambar) tidak ada');
select is((select name from public.tags where scope = 'product' and slug = 'jasa'), 'Jasa', 'penulisan tag "Jasa"');
select is((select name from public.prodi order by id desc limit 1), 'Lainnya', 'prodi "Lainnya" paling akhir');
select is((select count(*)::int from public.prodi where name = 'Teknik Mesin'), 1, 'Teknik Mesin tidak duplikat');

-- H8: semua aksi punya konfigurasi rate limit (tanpa konfigurasi = tanpa pembatasan)
select is_empty($$
  select a from unnest(array['post','comment','message','report','dm_new','market_chat_new','offer','product','meetup','admin_message']) a
   where not exists (select 1 from public.app_config
                      where key = 'rate_limits' and jsonb_exists(value, a)
                        and (value -> a ->> 'max') is not null and (value -> a ->> 'window') is not null)
$$, 'H8: semua aksi punya max & window di rate_limits');
select is((select value #>> '{}' from public.app_config where key = 'min_app_version'), '1.0.0', 'min_app_version terisi');

select * from finish();
rollback;
