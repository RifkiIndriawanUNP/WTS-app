-- =============================================================================
-- WTS | tests/fitur_0006.test.sql (pgTAP) : migrasi 0006
-- barang GRATIS, usage_note, jadwal COD (set_meetup), ignore_dm, save_count, angkatan,
-- banding 1 pending, job_sweep_orphans, hak eksekusi. Prasyarat: seed.sql sudah berjalan.
-- =============================================================================
begin;
create extension if not exists pgtap with schema extensions;
select * from no_plan();

create function pg_temp.as_user(uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  perform set_config('wts.internal', '', true);
  set local role authenticated;
end $$;

-- s = penjual | b1, b2 = pembeli
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000000f01', 'f1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000f02', 'f2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000f03', 'f3@nusaputra.ac.id');
insert into public.profiles (id, username) values
  ('00000000-0000-0000-0000-000000000f01', 'fitur_penjual'),
  ('00000000-0000-0000-0000-000000000f02', 'fitur_beli1'),
  ('00000000-0000-0000-0000-000000000f03', 'fitur_beli2');
-- berkas gambar milik penjual (dicek trg_check_image_path)
insert into storage.objects (bucket_id, name, owner_id) values
  ('product-images', '11111111-1111-1111-1111-111111111111.jpg', '00000000-0000-0000-0000-000000000f01');

-- ---- format harga ----
select is(public.fmt_rp(0), 'Gratis', 'fmt_rp(0) = Gratis');
select is(public.fmt_rp(45000), 'Rp45.000', 'fmt_rp(45000) = Rp45.000');

-- ---- create_product ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000f01');
select throws_ok($$select public.create_product('Kardus gratis', 'Kardus bekas', 'free', 5000, 'new',
    array[(select id from public.tags where scope = 'product' and slug = 'lainnya')]::smallint[],
    '[{"path":"11111111-1111-1111-1111-111111111111.jpg","w":100,"h":100}]'::jsonb)$$,
  'P0001', 'free_price_must_be_zero', 'gratis dengan harga > 0 ditolak');
select throws_ok($$select public.create_product('Buku mahal', 'Buku', 'sell', 0, 'new',
    array[(select id from public.tags where scope = 'product' and slug = 'lainnya')]::smallint[],
    '[{"path":"11111111-1111-1111-1111-111111111111.jpg","w":100,"h":100}]'::jsonb)$$,
  'P0001', 'price_required', 'jual dengan harga 0 ditolak');
select lives_ok($$select public.create_product('Kardus gratis', 'Kardus bekas', 'free', 0, 'new',
    array[(select id from public.tags where scope = 'product' and slug = 'lainnya')]::smallint[],
    '[{"path":"11111111-1111-1111-1111-111111111111.jpg","w":100,"h":100}]'::jsonb,
    p_negotiable => true, p_deposit => 5000)$$, 'produk GRATIS berhasil dibuat');
select lives_ok($$select public.create_product('Buku kalkulus', 'Buku bekas', 'sell', 20000, 'used',
    array[(select id from public.tags where scope = 'product' and slug = 'buku-modul')]::smallint[],
    '[{"path":"11111111-1111-1111-1111-111111111111.jpg","w":100,"h":100}]'::jsonb,
    p_defect_note => 'ada coretan', p_usage_note => 'Dipakai 1 semester')$$, 'produk second dengan usage_note');

reset role; select set_config('request.jwt.claims', '{}', true);
select is((select negotiable from public.products where title = 'Kardus gratis'), false, 'gratis: nego dipaksa false');
select is((select deposit from public.products where title = 'Kardus gratis'), null, 'gratis: deposit dipaksa NULL');
select is((select usage_note from public.products where title = 'Buku kalkulus'), 'Dipakai 1 semester', 'usage_note tersimpan');
select is((select count(*)::int from pg_proc where proname = 'create_product' and pronamespace = 'public'::regnamespace), 1,
          'create_product hanya satu overload');

-- ---- second tanpa minus ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000f01');
select lives_ok($$select public.create_product('Meja mulus', 'Meja bekas', 'sell', 30000, 'used',
    array[(select id from public.tags where scope = 'product' and slug = 'lainnya')]::smallint[],
    '[{"path":"11111111-1111-1111-1111-111111111111.jpg","w":100,"h":100}]'::jsonb)$$, 'second tanpa minus diterima');
select throws_ok($$select public.create_product('Meja lecet', 'Meja bekas', 'sell', 30000, 'used',
    array[(select id from public.tags where scope = 'product' and slug = 'lainnya')]::smallint[],
    '[{"path":"11111111-1111-1111-1111-111111111111.jpg","w":100,"h":100}]'::jsonb, p_defect_note => 'x')$$,
  '23514', null, 'catatan minus terlalu pendek ditolak');
reset role; select set_config('request.jwt.claims', '{}', true);

-- ---- save_count otomatis ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000f02');
select lives_ok($$insert into public.saved_products (user_id, product_id)
  values ('00000000-0000-0000-0000-000000000f02', (select id from public.products where title = 'Buku kalkulus'))$$, 'simpan produk');
reset role; select set_config('request.jwt.claims', '{}', true);
select is((select save_count::int from public.products where title = 'Buku kalkulus'), 1, 'save_count = 1 setelah disimpan');
select pg_temp.as_user('00000000-0000-0000-0000-000000000f02');
select lives_ok($$delete from public.saved_products where product_id = (select id from public.products where title = 'Buku kalkulus')$$, 'batal simpan');
reset role; select set_config('request.jwt.claims', '{}', true);
select is((select save_count::int from public.products where title = 'Buku kalkulus'), 0, 'save_count kembali 0');

-- ---- alur GRATIS: minta -> terima -> jadwal -> diberikan ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000f02');
select lives_ok($$select public.open_market_chat((select id from public.products where title = 'Kardus gratis'))$$, 'b1 membuka chat');
select throws_ok($$select public.send_offer((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'), 5000)$$,
  'P0001', 'free_price_must_be_zero', 'minta barang gratis dengan harga > 0 ditolak');

reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-000000000f01');
select throws_ok($$select public.send_offer((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'), 0)$$,
  'P0001', 'only_buyer_can_request_free', 'penjual tidak bisa "meminta" barangnya sendiri');

reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-000000000f02');
select lives_ok($$select public.send_offer((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'), 0)$$, 'pembeli minta barang (harga 0)');

reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-000000000f01');
select throws_ok($$select public.respond_offer((select id from public.offers where status = 'pending' limit 1), 'counter', 1000)$$,
  'P0001', 'free_no_counter', 'tawar balik pada barang gratis ditolak');
select lives_ok($$select public.respond_offer((select id from public.offers where status = 'pending' limit 1), 'accept')$$, 'penjual menerima');

reset role; select set_config('request.jwt.claims', '{}', true);
select is((select status::text from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'), 'agreed', 'chat sepakat');
select is((select agreed_price from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'), 0::bigint, 'agreed_price = 0');
select is((select status::text from public.products where title = 'Kardus gratis'), 'booked', 'produk dipesan');

-- pembeli kedua tidak bisa meminta barang yang sudah dipesan
select pg_temp.as_user('00000000-0000-0000-0000-000000000f03');
select lives_ok($$select public.open_market_chat((select id from public.products where title = 'Kardus gratis'))$$, 'b2 membuka chat');
select throws_ok($$select public.send_offer((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f03'), 0)$$,
  'P0001', 'product_not_available', 'b2 tidak bisa meminta barang yang sudah dipesan');

-- ---- set_meetup ----
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-000000000f02');
select throws_ok($$select public.set_meetup((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'),
    now() - interval '1 day', (select id from public.meeting_points where is_active order by id limit 1), null)$$,
  'P0001', 'invalid_meetup_time', 'jadwal di masa lalu ditolak');
select throws_ok($$select public.set_meetup((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'),
    now() + interval '20 days', (select id from public.meeting_points where is_active order by id limit 1), null)$$,
  'P0001', 'invalid_meetup_time', 'jadwal > 14 hari ditolak');
select lives_ok($$select public.set_meetup((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'),
    now() + interval '1 day', (select id from public.meeting_points where is_active order by id limit 1), 'bawa uang pas')$$, 'jadwal COD diatur');
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-000000000f03');
select throws_ok($$select public.set_meetup((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02' limit 1),
    now() + interval '1 day', (select id from public.meeting_points where is_active order by id limit 1), null)$$,
  null, null, 'bukan anggota chat tidak bisa mengatur jadwal');
reset role; select set_config('request.jwt.claims', '{}', true);
select isnt((select meet_at from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'), null, 'meet_at tersimpan');
select is((select count(*)::int from public.messages where meta ->> 'event' = 'meetup'), 1, 'pesan sistem jadwal ditulis');

-- ---- mark_sold pada barang gratis: pesan netral & chat lain ditutup ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000f01');
select lives_ok($$select public.mark_sold((select id from public.products where title = 'Kardus gratis'),
    (select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'))$$, 'penjual menandai diberikan');
reset role; select set_config('request.jwt.claims', '{}', true);
select is((select status::text from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f02'), 'sold', 'chat pemenang = sold');
select is((select status::text from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000f03'), 'closed', 'chat lain ditutup');
select is((select count(*)::int from public.messages
            where body like '%diberikan%' and market_chat_id in (select id from public.market_chats)), 2,
          'pesan sistem memakai kata "diberikan"');

-- ---- ignore_dm ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000f02');
select lives_ok($$select public.start_dm('00000000-0000-0000-0000-000000000f01')$$, 'b1 mengirim permintaan DM');
select throws_ok($$select public.ignore_dm((select id from public.conversations where requester_id = '00000000-0000-0000-0000-000000000f02'), true)$$,
  '42501', null, 'peminta tidak bisa mengabaikan permintaannya sendiri');
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-000000000f01');
select lives_ok($$select public.ignore_dm((select id from public.conversations where requester_id = '00000000-0000-0000-0000-000000000f02'), true)$$,
  'penerima mengabaikan + memblokir');
reset role; select set_config('request.jwt.claims', '{}', true);
select is((select count(*)::int from public.conversations where requester_id = '00000000-0000-0000-0000-000000000f02'), 0, 'percakapan terhapus');
select is((select count(*)::int from public.blocks where blocker_id = '00000000-0000-0000-0000-000000000f01'
             and blocked_id = '00000000-0000-0000-0000-000000000f02'), 1, 'peminta diblokir');

-- ---- profil: angkatan & is_official ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000f02');
select lives_ok($$update public.profiles set angkatan = 2022 where id = '00000000-0000-0000-0000-000000000f02'$$, 'isi angkatan');
select throws_ok($$update public.profiles set angkatan = 2005 where id = '00000000-0000-0000-0000-000000000f02'$$, '23514', null, 'angkatan di luar rentang ditolak');
select throws_ok($$update public.profiles set is_official = true where id = '00000000-0000-0000-0000-000000000f02'$$, '42501', null, 'is_official tidak bisa diubah pengguna');
select is((select angkatan::int from public.profiles_public where username = 'fitur_beli1'), 2022, 'angkatan tampil di profiles_public');
select is((select staff_role from public.profiles_public where username = 'fitur_beli1'), null, 'pengguna biasa: staff_role NULL');
select is((select count(*)::int from information_schema.columns where table_name = 'posts_public'
             and column_name in ('author_prodi', 'tag_ids')), 2, 'posts_public punya author_prodi & tag_ids');

-- ---- banding: satu pending per pengguna ----
select lives_ok($$insert into public.appeals (user_id, message) values ('00000000-0000-0000-0000-000000000f02', 'mohon ditinjau ulang')$$, 'banding pertama');
select throws_ok($$insert into public.appeals (user_id, message) values ('00000000-0000-0000-0000-000000000f02', 'banding kedua saya')$$,
  '23505', null, 'banding pending kedua ditolak');

-- ---- job_sweep_orphans & hak eksekusi ----
reset role; select set_config('request.jwt.claims', '{}', true);
insert into storage.objects (bucket_id, name, owner_id, created_at) values
  ('post-images', 'aaaaaaaa-0000-0000-0000-000000000001.jpg', '00000000-0000-0000-0000-000000000f01', now() - interval '2 days'),
  ('post-images', 'aaaaaaaa-0000-0000-0000-000000000002.jpg', '00000000-0000-0000-0000-000000000f01', now());
select public.job_sweep_orphans();
select is((select count(*)::int from public.file_delete_queue where path = 'aaaaaaaa-0000-0000-0000-000000000001.jpg'), 1,
          'file yatim > 24 jam diantrekan');
select is((select count(*)::int from public.file_delete_queue where path = 'aaaaaaaa-0000-0000-0000-000000000002.jpg'), 0,
          'file baru (< 24 jam) tidak disentuh');
select ok(not has_function_privilege('authenticated', 'public.job_sweep_orphans()', 'execute'), 'job_sweep_orphans tertutup untuk klien');
select ok(has_function_privilege('authenticated', 'public.set_meetup(uuid, timestamptz, smallint, text)', 'execute'), 'set_meetup boleh dipanggil klien');
select ok(has_function_privilege('authenticated', 'public.ignore_dm(uuid, boolean)', 'execute'), 'ignore_dm boleh dipanggil klien');

select * from finish();
rollback;
