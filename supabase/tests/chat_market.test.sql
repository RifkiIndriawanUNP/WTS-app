-- =============================================================================
-- WTS | tests/chat_market.test.sql (pgTAP) : Chat Market online (tahap 7B)
-- Alur yang dipakai aplikasi: open_market_chat -> pesan -> tawaran (+jadwal) ->
-- tawar balik -> terima -> set_meetup -> berangkat/sampai -> mark_sold -> rate_deal,
-- serta batal, produk terjual (chat lain ditutup), dan batas akses.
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

-- s = penjual | b1, b2 = pembeli | x = orang luar
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000000c01', 'c1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000c02', 'c2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000c03', 'c3@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000c04', 'c4@nusaputra.ac.id');
insert into public.profiles (id, username) values
  ('00000000-0000-0000-0000-000000000c01', 'cm_penjual'),
  ('00000000-0000-0000-0000-000000000c02', 'cm_beli1'),
  ('00000000-0000-0000-0000-000000000c03', 'cm_beli2'),
  ('00000000-0000-0000-0000-000000000c04', 'cm_luar');
insert into storage.objects (bucket_id, name, owner_id) values
  ('product-images', '22222222-2222-2222-2222-222222222222.jpg', '00000000-0000-0000-0000-000000000c01');

select pg_temp.as_user('00000000-0000-0000-0000-000000000c01');
select lives_ok($$select public.create_product('Multimeter bekas', 'Masih bagus', 'sell', 50000, 'used',
    array[(select id from public.tags where scope = 'product' and slug = 'lainnya')]::smallint[],
    '[{"path":"22222222-2222-2222-2222-222222222222.jpg","w":100,"h":100}]'::jsonb, null, null, 'baret kecil')$$,
  'penjual membuat barang');

-- ---- referensi titik temu terbaca klien ----
select ok((select count(*) from public.meeting_points where is_active) >= 1, 'meeting_points terbaca klien');

-- ---- buka chat ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000c02');
select throws_ok($$select public.open_market_chat('00000000-0000-0000-0000-00000000dead')$$,
                 'P0001', 'product_unavailable', 'produk tak ada ditolak');
select lives_ok($$select public.open_market_chat((select id from public.products where title = 'Multimeter bekas'))$$,
                'b1 membuka chat');
select is(public.open_market_chat((select id from public.products where title = 'Multimeter bekas')),
          (select id from public.market_chats), 'membuka lagi mengembalikan chat yang sama');
select is((select count(*)::int from public.messages where type = 'system'), 1, 'pesan sistem "Chat dimulai"');
select is((select meta ->> 'event' from public.messages where type = 'system'), 'started', 'event started');

-- ---- pesan biasa ----
select lives_ok($$insert into public.messages (market_chat_id, sender_id, type, body)
  values ((select id from public.market_chats), '00000000-0000-0000-0000-000000000c02', 'text', 'Masih ada kak?')$$,
  'pembeli mengirim pesan');
select lives_ok($$insert into public.messages (market_chat_id, sender_id, type, meta)
  values ((select id from public.market_chats), '00000000-0000-0000-0000-000000000c02', 'location', '{"lat":-6.9,"lng":106.9}')$$,
  'pembeli kirim lokasi di chat market');
select throws_ok($$insert into public.messages (market_chat_id, sender_id, type, body)
  values ((select id from public.market_chats), '00000000-0000-0000-0000-000000000c02', 'offer', '1')$$,
  '42501', null, 'klien tidak bisa membuat pesan tawaran langsung');

-- orang luar tidak melihat apa pun
select pg_temp.as_user('00000000-0000-0000-0000-000000000c04');
select is((select count(*)::int from public.market_chats), 0, 'orang luar tidak melihat chat');
select is((select count(*)::int from public.messages), 0, 'orang luar tidak melihat pesan');
select is((select count(*)::int from public.offers), 0, 'orang luar tidak melihat tawaran');

-- ---- tawaran + jadwal ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000c02');
select throws_ok($$select public.send_offer((select id from public.market_chats), 40000, now() - interval '2 days', (select min(id) from public.meeting_points))$$,
                 'P0001', 'invalid_meetup_time', 'jadwal lampau ditolak');
select throws_ok($$select public.send_offer((select id from public.market_chats), 40000, now() + interval '1 day', 32000::smallint)$$,
                 'P0001', 'invalid_meetup_place', 'titik temu tidak dikenal ditolak');
select throws_ok($$select public.send_offer((select id from public.market_chats), 40000, now() + interval '1 day', null)$$,
                 'P0001', 'invalid_meetup_place', 'jadwal tanpa tempat ditolak');
select lives_ok($$select public.send_offer((select id from public.market_chats), 40000, now() + interval '1 day', (select min(id) from public.meeting_points))$$,
                'b1 menawar 40.000 + jadwal');
select throws_ok($$select public.send_offer((select id from public.market_chats), 41000)$$,
                 'P0001', 'pending_offer_exists', 'tidak boleh dua tawaran tertunda');
select is((select meta ->> 'price' from public.messages where type = 'offer'), '40000', 'pesan tawaran membawa harga');
select ok((select meta ->> 'offer_id' from public.messages where type = 'offer') is not null, 'pesan tawaran membawa offer_id');
select ok((select meet_at is not null from public.offers), 'tawaran menyimpan jadwal');
select throws_ok($$select public.respond_offer((select id from public.offers), 'accept')$$,
                 '42501', null, 'pengirim tidak bisa menerima tawarannya sendiri');

-- penjual tawar balik
select pg_temp.as_user('00000000-0000-0000-0000-000000000c01');
select lives_ok($$select public.respond_offer((select id from public.offers where status = 'pending'), 'counter', 45000,
    now() + interval '2 days', (select min(id) from public.meeting_points))$$, 'penjual counter 45.000 + jadwal baru');
select is((select count(*)::int from public.offers), 2, 'dua tawaran tercatat');
select is((select count(*)::int from public.offers where status = 'countered'), 1, 'tawaran lama = countered');

-- pembeli menerima -> kesepakatan + jadwal berlaku
select pg_temp.as_user('00000000-0000-0000-0000-000000000c02');
select lives_ok($$select public.respond_offer((select id from public.offers where status = 'pending'), 'accept')$$,
                'pembeli menerima counter');
select is((select status::text from public.market_chats), 'agreed', 'status chat = agreed');
select is((select agreed_price from public.market_chats), 45000::bigint, 'harga sepakat 45.000');
select ok((select meet_at is not null and meet_place_id is not null from public.market_chats), 'jadwal dari tawaran berlaku');
select is((select status::text from public.products where title = 'Multimeter bekas'), 'booked', 'produk jadi booked');
-- Semua pesan dalam satu transaksi punya created_at yang sama, jadi urutan "terakhir" tidak pasti:
-- periksa keberadaan pesannya, bukan posisinya.
select is((select count(*) from public.messages where type = 'system' and meta ->> 'event' = 'agreed'), 1::bigint,
          'pesan sistem agreed (tepat satu)');

-- chat kedua pada produk yang sama tidak bisa sepakat
select pg_temp.as_user('00000000-0000-0000-0000-000000000c03');
select lives_ok($$select public.open_market_chat((select id from public.products where title = 'Multimeter bekas'))$$,
                'b2 membuka chat saat produk booked');
select throws_ok($$select public.send_offer((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c03'), 30000)$$,
                 'P0001', 'product_not_available', 'b2 tidak bisa menawar saat produk booked');

-- ---- jadwal COD & progres ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000c01');
select lives_ok($$select public.set_meetup((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'),
    now() + interval '5 hours', (select min(id) from public.meeting_points), 'dekat pintu')$$, 'penjual mengubah jadwal');
select throws_ok($$select public.set_chat_progress((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'), 'departed')$$,
                 'P0001', 'too_early', 'berangkat sebelum jadwal ditolak');
select lives_ok($$select public.set_meetup((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'),
    now(), (select min(id) from public.meeting_points), 'dekat pintu')$$, 'jadwal dimajukan ke sekarang');
select lives_ok($$select public.set_chat_progress((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'), 'departed')$$,
                'penjual berangkat');
select is((select status::text from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'), 'on_the_way', 'status on_the_way');
select is((select meta ->> 'by' from public.messages where meta ->> 'event' = 'departed'), '00000000-0000-0000-0000-000000000c01',
          'pesan berangkat mencatat pelaku (by)');
select throws_ok($$select public.set_chat_progress((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'), 'terbang')$$,
                 'P0001', 'invalid_step', 'langkah tidak dikenal ditolak');
select pg_temp.as_user('00000000-0000-0000-0000-000000000c04');
select throws_ok($$select public.set_chat_progress((select id from public.market_chats limit 1), 'arrived')$$,
                 '42501', null, 'orang luar tidak bisa mengubah progres') ;
select pg_temp.as_user('00000000-0000-0000-0000-000000000c02');
select lives_ok($$select public.set_chat_progress((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'), 'arrived')$$,
                'pembeli sampai');
select is((select status::text from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'), 'arrived', 'status arrived');
select lives_ok($$select public.mark_read('market', (select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'))$$,
                'mark_read untuk chat market');
select is((select count(*)::int from public.messages where sender_id = '00000000-0000-0000-0000-000000000c02' and read_at is not null), 0,
          'pesan sendiri tidak ditandai terbaca oleh diri sendiri');

-- ---- terjual ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000c02');
select throws_ok($$select public.mark_sold((select id from public.products where title = 'Multimeter bekas'),
    (select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'))$$,
                 '42501', null, 'pembeli tidak bisa menandai terjual');
select pg_temp.as_user('00000000-0000-0000-0000-000000000c01');
select lives_ok($$select public.mark_sold((select id from public.products where title = 'Multimeter bekas'),
    (select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'))$$,
                'penjual menandai terjual');
select is((select status::text from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'), 'sold', 'chat sold');
select ok((select delete_at is not null and delete_at > now() + interval '6 days' from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'),
          'chat terjual dihapus 7 hari lagi');
select is((select status::text from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c03'), 'closed',
          'chat pembeli lain ditutup');
select ok((select delete_at is not null and delete_at < now() + interval '4 days' from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c03'),
          'chat yang ditutup dihapus 3 hari lagi');

-- ---- rating ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000c02');
select lives_ok($$select public.rate_deal((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'), 5::smallint, 'ramah')$$,
                'pembeli memberi rating');
select is((select count(*)::int from public.ratings where rater_id = '00000000-0000-0000-0000-000000000c02'), 1, 'rating tercatat dan terbaca pemberinya');
select throws_ok($$select public.rate_deal((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'), 4::smallint, null)$$,
                 '23505', null, 'rating ganda ditolak (unik per chat & pemberi)');
select pg_temp.as_user('00000000-0000-0000-0000-000000000c03');
select throws_ok($$select public.rate_deal((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c02'), 5::smallint, null)$$,
                 '42501', null, 'bukan peserta tidak bisa memberi rating');

-- ---- batal ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000c03');
select throws_ok($$select public.cancel_market_chat((select id from public.market_chats where buyer_id = '00000000-0000-0000-0000-000000000c03'), 'x')$$,
                 'P0001', 'invalid_state', 'chat yang sudah closed tidak bisa dibatalkan');

select * from finish();
rollback;
