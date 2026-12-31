-- =============================================================================
-- WTS | tests/update_jadwal_admin.test.sql (pgTAP)
-- Jadwal sejak negosiasi, batas H-3 jam, naikkan peran, pesan hubungi admin.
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

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000000e01', 'up_adm@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e02', 'up_jual@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e03', 'up_beli@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e04', 'up_mod@nusaputra.ac.id');
insert into public.profiles (id, username, role) values
  ('00000000-0000-0000-0000-000000000e01', 'up_admin', 'admin'),
  ('00000000-0000-0000-0000-000000000e02', 'up_penjual', 'user'),
  ('00000000-0000-0000-0000-000000000e03', 'up_pembeli', 'user'),
  ('00000000-0000-0000-0000-000000000e04', 'up_moderator', 'moderator');
insert into public.products (id, seller_id, title, description, listing_type, price, condition, meeting_point_id)
  values ('00000000-0000-0000-0000-000000000ec1', '00000000-0000-0000-0000-000000000e02', 'Kalkulator', 'Bagus', 'sell', 50000, 'new',
          (select id from public.meeting_points where name = 'Kantin'));

-- ---- jadwal saat negosiasi ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e03');
select lives_ok($$select public.open_market_chat('00000000-0000-0000-0000-000000000ec1')$$, 'buka chat');
select lives_ok($$select public.set_meetup((select id from public.market_chats), now() + interval '2 days', null, null)$$,
                'jadwal boleh diatur saat negosiasi, tempat boleh kosong');
select is((select mp.name from public.market_chats c join public.meeting_points mp on mp.id = c.meet_place_id), 'Kantin',
          'tempat bawaan = titik temu postingan');
select lives_ok($$select public.send_offer((select id from public.market_chats), 45000)$$, 'tawaran hanya harga');

select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select lives_ok($$select public.respond_offer((select id from public.offers), 'accept')$$, 'penjual menerima');
select ok((select meet_at is not null and meet_place_id is not null from public.market_chats), 'jadwal chat tetap berlaku setelah sepakat');
select throws_ok($$select public.set_chat_progress((select id from public.market_chats), 'departed')$$, 'P0001', 'too_early', 'berangkat H-2 hari ditolak');
select throws_ok($$select public.set_chat_progress((select id from public.market_chats), 'arrived')$$, 'P0001', 'too_early', 'sampai H-2 hari ditolak');
select lives_ok($$select public.set_meetup((select id from public.market_chats), now() + interval '3 hours 1 minute')$$, 'jadwal H-3 jam 1 menit');
select throws_ok($$select public.set_chat_progress((select id from public.market_chats), 'departed')$$, 'P0001', 'too_early', 'masih ditolak');
select lives_ok($$select public.set_meetup((select id from public.market_chats), now() + interval '2 hours 59 minutes')$$, 'jadwal dalam 3 jam');
select lives_ok($$select public.set_chat_progress((select id from public.market_chats), 'departed')$$, 'berangkat dalam H-3 jam');
select lives_ok($$select public.set_meetup((select id from public.market_chats), null)$$, 'jadwal bisa dihapus');
select is((select meet_at from public.market_chats), null, 'meet_at kosong');

-- ---- naikkan peran ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e04');
select throws_ok($$select public.admin_set_role('00000000-0000-0000-0000-000000000e03', 'moderator')$$, '42501', 'admin_only', 'moderator tidak bisa menaikkan peran');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select lives_ok($$select public.admin_set_role('00000000-0000-0000-0000-000000000e03', 'moderator')$$, 'admin menaikkan jadi moderator');
select lives_ok($$select public.admin_set_role('00000000-0000-0000-0000-000000000e03', 'admin')$$, 'moderator jadi admin');
select throws_ok($$select public.admin_set_role('00000000-0000-0000-0000-000000000e03', 'moderator')$$, 'P0001', 'invalid_state', 'tidak bisa menurunkan admin');
select throws_ok($$select public.admin_set_role('00000000-0000-0000-0000-000000000e02', 'user')$$, 'P0001', 'invalid_action', 'hanya moderator/admin');
select throws_ok($$select public.admin_set_role('00000000-0000-0000-0000-000000000e01', 'admin')$$, '42501', 'own_content', 'tidak untuk diri sendiri');

-- ---- hubungi admin ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select lives_ok($$select public.send_admin_message('Transaksi', 'Tolong cek transaksi saya', 'WTS 1.0')$$, 'kirim pesan ke admin');
select is((select count(*)::int from public.admin_messages), 0, 'pengguna biasa tidak bisa membaca');
select throws_ok($$insert into public.admin_messages (user_id, topic, body) values ('00000000-0000-0000-0000-000000000e02', 'Saran', 'langsung insert')$$,
                 '42501', null, 'insert langsung ditolak');
select throws_ok($$select public.handle_admin_message(gen_random_uuid())$$, '42501', 'admin_only', 'bukan admin tidak bisa menandai');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e04');
select is((select count(*)::int from public.admin_messages), 0, 'moderator tidak bisa membaca');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select is((select count(*)::int from public.admin_messages), 1, 'admin membaca pesan');
select lives_ok($$select public.handle_admin_message((select id from public.admin_messages))$$, 'tandai selesai');
select ok((select handled_at is not null from public.admin_messages), 'tersimpan selesai');

select * from finish();
rollback;
