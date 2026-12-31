-- =============================================================================
-- WTS | tests/market_feed.test.sql (pgTAP) : tahap 6, feed Market (products_public)
-- + batas produk aktif, harga terkunci saat dipesan, perpanjang maks 3x.
-- Prasyarat: seed.sql sudah berjalan.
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

-- s = penjual | b = pembeli | x = pengguna lain
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000000e01', 'e1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e02', 'e2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e03', 'e3@nusaputra.ac.id');
insert into public.profiles (id, username) values
  ('00000000-0000-0000-0000-000000000e01', 'feed_penjual'),
  ('00000000-0000-0000-0000-000000000e02', 'feed_beli'),
  ('00000000-0000-0000-0000-000000000e03', 'feed_lain');
insert into storage.objects (bucket_id, name, owner_id) values
  ('product-images', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa.jpg', '00000000-0000-0000-0000-000000000e01');

-- ---- bentuk view ----
select is((select count(*)::int from information_schema.columns
            where table_schema = 'public' and table_name = 'products_public' and column_name = 'search'), 0,
          'products_public tidak membuka kolom tsvector search');
select ok(has_table_privilege('authenticated', 'public.products_public', 'select'), 'authenticated boleh select products_public');
select ok(not has_table_privilege('anon', 'public.products_public', 'select'), 'anon tidak boleh select products_public');

-- ---- buat produk (penjual) ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select lives_ok($$select public.create_product('Buku Feed', 'Buku bekas rapi', 'sell', 30000, 'used',
    array[(select id from public.tags where scope = 'product' and slug = 'buku-modul')]::smallint[],
    '[{"path":"aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa.jpg","w":100,"h":100}]'::jsonb,
    p_defect_note => 'ada coretan', p_usage_note => 'Dipakai 1 semester',
    p_meeting_point => (select id from public.meeting_points where name = 'Kantin'))$$, 'penjual membuat produk');
select lives_ok($$select public.create_product('Modul Gratis Feed', 'Ambil saja', 'free', 0, 'new',
    array[(select id from public.tags where scope = 'product' and slug = 'lainnya')]::smallint[],
    '[{"path":"aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa.jpg","w":100,"h":100}]'::jsonb)$$, 'penjual membuat produk gratis');

select is((select count(*)::int from public.products_public where seller_username = 'feed_penjual'), 2, 'penjual melihat 2 produknya');
select is((select is_mine from public.products_public where title = 'Buku Feed'), true, 'is_mine = true untuk penjual');
select is((select meeting_point from public.products_public where title = 'Buku Feed'), 'Kantin', 'nama titik temu ikut view');
select is((select usage_note from public.products_public where title = 'Buku Feed'), 'Dipakai 1 semester', 'usage_note ikut view');
select is((select tags -> 0 ->> 'name' from public.products_public where title = 'Buku Feed'), 'Buku/Modul', 'tag ikut view');
select is((select jsonb_array_length(images) from public.products_public where title = 'Buku Feed'), 1, 'gambar ikut view');

-- ---- pembeli ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select is((select count(*)::int from public.products_public where seller_username = 'feed_penjual'), 2, 'pembeli melihat 2 produk');
select is((select is_mine from public.products_public where title = 'Buku Feed'), false, 'is_mine = false untuk pembeli');
select is((select is_saved from public.products_public where title = 'Buku Feed'), false, 'belum disimpan');
insert into public.saved_products (user_id, product_id)
  select '00000000-0000-0000-0000-000000000e02', id from public.products_public where title = 'Buku Feed';
select is((select is_saved from public.products_public where title = 'Buku Feed'), true, 'is_saved = true setelah disimpan');
select is((select save_count::int from public.products_public where title = 'Buku Feed'), 1, 'save_count bertambah');

-- ---- status / kedaluwarsa ----
reset role; select set_config('request.jwt.claims', '{}', true);
update public.products set status = 'expired', expires_at = now() - interval '1 day' where title = 'Modul Gratis Feed';
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select is((select count(*)::int from public.products_public where title = 'Modul Gratis Feed'), 0, 'produk expired tidak tampil untuk orang lain');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select is((select count(*)::int from public.products_public where title = 'Modul Gratis Feed'), 1, 'penjual masih melihat produk expired miliknya');

reset role; select set_config('request.jwt.claims', '{}', true);
update public.products set status = 'sold', sold_at = now() - interval '1 day' where title = 'Modul Gratis Feed';
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select is((select count(*)::int from public.products_public where title = 'Modul Gratis Feed'), 1, 'terjual < 3 hari masih tampil');
reset role; select set_config('request.jwt.claims', '{}', true);
update public.products set sold_at = now() - interval '4 days' where title = 'Modul Gratis Feed';
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select is((select count(*)::int from public.products_public where title = 'Modul Gratis Feed'), 0, 'terjual > 3 hari hilang dari feed');

reset role; select set_config('request.jwt.claims', '{}', true);
update public.products set status = 'hidden' where title = 'Buku Feed';
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select is((select count(*)::int from public.products_public where title = 'Buku Feed'), 0, 'produk hidden (takedown) tidak tampil untuk orang lain');
reset role; select set_config('request.jwt.claims', '{}', true);
update public.products set status = 'available' where title = 'Buku Feed';

-- ---- blokir ----
insert into public.blocks (blocker_id, blocked_id) values
  ('00000000-0000-0000-0000-000000000e02', '00000000-0000-0000-0000-000000000e01');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select is((select count(*)::int from public.products_public where seller_username = 'feed_penjual'), 0, 'produk penjual yang diblokir tidak tampil');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select is((select count(*)::int from public.products_public where title = 'Buku Feed'), 1, 'penjual tetap melihat produknya sendiri');
reset role; select set_config('request.jwt.claims', '{}', true);
delete from public.blocks where blocker_id = '00000000-0000-0000-0000-000000000e02';

-- ---- penjual yang dibanned ----
update public.profiles set status = 'banned' where id = '00000000-0000-0000-0000-000000000e01';
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select is((select count(*)::int from public.products_public where seller_username = 'feed_penjual'), 0, 'produk penjual banned tidak tampil');
reset role; select set_config('request.jwt.claims', '{}', true);
update public.profiles set status = 'active' where id = '00000000-0000-0000-0000-000000000e01';

-- ---- harga terkunci saat dipesan ----
update public.products set status = 'booked' where title = 'Buku Feed';
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select throws_ok($$update public.products set price = 1000 where title = 'Buku Feed'$$,
  'P0001', 'price_locked_while_booked', 'harga tidak bisa diubah saat dipesan');
reset role; select set_config('request.jwt.claims', '{}', true);
update public.products set status = 'available' where title = 'Buku Feed';

-- ---- perpanjang maks 3x ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select lives_ok($$select public.extend_product((select id from public.products where title = 'Buku Feed'))$$, 'perpanjang ke-1');
select lives_ok($$select public.extend_product((select id from public.products where title = 'Buku Feed'))$$, 'perpanjang ke-2');
select lives_ok($$select public.extend_product((select id from public.products where title = 'Buku Feed'))$$, 'perpanjang ke-3');
select throws_ok($$select public.extend_product((select id from public.products where title = 'Buku Feed'))$$,
  'P0001', 'max_extensions', 'perpanjang ke-4 ditolak');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select throws_ok($$select public.extend_product((select id from public.products where title = 'Buku Feed'))$$,
  '42501', 'forbidden', 'bukan penjual tidak bisa memperpanjang');

-- ---- batas 20 produk aktif ----
reset role; select set_config('request.jwt.claims', '{}', true);
insert into public.products (seller_id, title, description, listing_type, price, condition)
  select '00000000-0000-0000-0000-000000000e03', 'Isi ' || g, 'x', 'sell', 1000, 'new' from generate_series(1, 20) g;
select pg_temp.as_user('00000000-0000-0000-0000-000000000e03');
select throws_ok($$select public.create_product('Ke-21', 'x', 'sell', 1000, 'new',
    array[(select id from public.tags where scope = 'product' and slug = 'lainnya')]::smallint[],
    '[{"path":"aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa.jpg","w":100,"h":100}]'::jsonb)$$,
  'P0001', 'too_many_active_products', 'produk aktif ke-21 ditolak');

select * from finish();
rollback;
