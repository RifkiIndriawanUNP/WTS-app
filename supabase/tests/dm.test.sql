-- =============================================================================
-- WTS | tests/dm.test.sql (pgTAP) : DM online (tahap 7A)
-- Alur yang dipakai aplikasi: start_dm -> kirim 1 pesan (peminta) -> accept_dm ->
-- balas -> mark_read -> hapus pesan (15 menit) -> blokir / ignore_dm / dm_privacy.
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

-- a = peminta | b = penerima | c = orang ketiga | d = menonaktifkan DM
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000000d01', 'd1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000d02', 'd2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000d03', 'd3@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000d04', 'd4@nusaputra.ac.id');
insert into public.profiles (id, username) values
  ('00000000-0000-0000-0000-000000000d01', 'dm_a'),
  ('00000000-0000-0000-0000-000000000d02', 'dm_b'),
  ('00000000-0000-0000-0000-000000000d03', 'dm_c'),
  ('00000000-0000-0000-0000-000000000d04', 'dm_d');

-- ---- pencarian pengguna (profiles_public) ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000d01');
select is((select count(*)::int from public.profiles_public where username = 'dm_b'), 1,
          'profiles_public: username dapat dicari');
select is((select count(*)::int from public.profiles_public where username ilike '%dm\_%'), 4,
          'pencarian ilike username');

-- ---- privasi DM ----
select lives_ok($$update public.profiles set dm_privacy = 'none' where id = '00000000-0000-0000-0000-000000000d01'$$,
                'pengguna mengubah dm_privacy sendiri');
select is((select dm_privacy from public.profiles where id = '00000000-0000-0000-0000-000000000d01'), 'none',
          'dm_privacy tersimpan');
select lives_ok($$update public.profiles set dm_privacy = 'all' where id = '00000000-0000-0000-0000-000000000d01'$$,
                'dm_privacy dikembalikan');
select pg_temp.as_user('00000000-0000-0000-0000-000000000d04');
select lives_ok($$update public.profiles set dm_privacy = 'none' where id = '00000000-0000-0000-0000-000000000d04'$$,
                'd menonaktifkan DM');
select pg_temp.as_user('00000000-0000-0000-0000-000000000d01');
select throws_ok($$select public.start_dm('00000000-0000-0000-0000-000000000d04')$$,
                 'P0001', 'dm_disabled', 'DM ke akun yang menonaktifkan DM ditolak');
select throws_ok($$select public.start_dm('00000000-0000-0000-0000-000000000d01')$$,
                 'P0001', 'invalid_target', 'tidak bisa DM diri sendiri');

-- ---- permintaan pesan ----
select lives_ok($$select public.start_dm('00000000-0000-0000-0000-000000000d02')$$, 'a memulai DM ke b');
select is((select count(*)::int from public.conversations), 1, 'a melihat percakapannya');
select is((select status::text from public.conversations), 'request', 'status awal = request');
select is(public.start_dm('00000000-0000-0000-0000-000000000d02'),
          (select id from public.conversations), 'start_dm kedua kali mengembalikan percakapan yang sama');

select lives_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'text', 'Halo, boleh tanya?')$$,
  'peminta boleh mengirim 1 pesan');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'text', 'Halooo?')$$,
  '42501', null, 'peminta tidak bisa kirim pesan ke-2 sebelum diterima');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d02', 'text', 'palsu')$$,
  '42501', null, 'tidak bisa mengirim atas nama orang lain');
select is((select delete_at is not null and delete_at <= created_at + interval '3 days 1 minute' from public.messages), true,
          'pesan DM otomatis punya batas hapus 3 hari');

-- orang ketiga tidak melihat apa pun
select pg_temp.as_user('00000000-0000-0000-0000-000000000d03');
select is((select count(*)::int from public.conversations), 0, 'c tidak melihat percakapan');
select is((select count(*)::int from public.messages), 0, 'c tidak melihat pesan');
select throws_ok($$select public.accept_dm((select id from public.conversations limit 1))$$,
                 '42501', null, 'c tidak bisa accept (percakapan tak terlihat / bukan anggota)') ;

-- penerima
select pg_temp.as_user('00000000-0000-0000-0000-000000000d02');
select is((select count(*)::int from public.messages), 1, 'b melihat pesan permintaan');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d02', 'text', 'balas dulu')$$,
  '42501', null, 'b belum bisa membalas sebelum menerima');
select lives_ok($$select public.mark_read('dm', (select id from public.conversations))$$, 'b menandai terbaca');
select is((select read_at is not null from public.messages), true, 'pesan a ditandai terbaca');
select lives_ok($$select public.accept_dm((select id from public.conversations))$$, 'b menerima permintaan');
select is((select status::text from public.conversations), 'accepted', 'status menjadi accepted');
select lives_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d02', 'text', 'Boleh, silakan')$$,
  'b membalas setelah menerima');
select is((select last_message_at >= (select min(created_at) from public.messages) from public.conversations), true,
          'last_message_at ikut diperbarui');

-- jenis pesan & validasi
select pg_temp.as_user('00000000-0000-0000-0000-000000000d01');
select lives_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'link', 'https://example.com/x')$$,
  'kirim tautan');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'link', 'javascript:alert(1)')$$,
  'P0001', 'invalid_link', 'tautan non-http ditolak');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'text', '   ')$$,
  'P0001', 'empty_message', 'pesan kosong ditolak');
select lives_ok($$insert into public.messages (dm_conversation_id, sender_id, type, meta)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'location', '{"lat":-6.9,"lng":106.9}')$$,
  'kirim lokasi');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, meta)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'location', '{"lat":200,"lng":0}')$$,
  'P0001', 'invalid_location', 'lokasi di luar jangkauan ditolak');
select lives_ok($$insert into public.messages (dm_conversation_id, sender_id, type, meta)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'contact', '{"phone":"081234567890"}')$$,
  'kirim kontak WhatsApp');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, meta)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'contact', '{"phone":"abc"}')$$,
  'P0001', 'invalid_phone', 'nomor tidak valid ditolak');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'system', 'palsu')$$,
  '42501', null, 'klien tidak bisa membuat pesan sistem');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'offer', '1000')$$,
  '42501', null, 'klien tidak bisa membuat pesan tawaran di DM');

-- ---- hapus pesan (15 menit, hanya pengirim) ----
select is((select count(*)::int from public.messages where body = 'Boleh, silakan'), 1, 'a melihat balasan b');
select lives_ok($$delete from public.messages where body = 'Boleh, silakan'$$, 'a mencoba menghapus pesan b (tanpa efek)');
select is((select count(*)::int from public.messages where body = 'Boleh, silakan'), 1, 'pesan b tidak terhapus oleh a');
select lives_ok($$delete from public.messages where body = 'https://example.com/x'$$, 'a menghapus pesannya sendiri');
select is((select count(*)::int from public.messages where body = 'https://example.com/x'), 0,
          'pesan sendiri (<15 menit) terhapus');
reset role;
update public.messages set created_at = now() - interval '20 minutes' where body = 'Halo, boleh tanya?';
select pg_temp.as_user('00000000-0000-0000-0000-000000000d01');
select lives_ok($$delete from public.messages where body = 'Halo, boleh tanya?'$$, 'hapus pesan lama (tanpa efek)');
select is((select count(*)::int from public.messages where body = 'Halo, boleh tanya?'), 1,
          'pesan > 15 menit tidak bisa dihapus');

-- ---- blokir pada percakapan yang sudah diterima ----
select lives_ok($$insert into public.blocks (blocker_id, blocked_id)
  values ('00000000-0000-0000-0000-000000000d01', '00000000-0000-0000-0000-000000000d02')$$, 'a memblokir b');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d01', 'text', 'masih bisa?')$$,
  '42501', null, 'setelah blokir a tidak bisa mengirim');
select throws_ok($$insert into public.blocks (blocker_id, blocked_id)
  values ('00000000-0000-0000-0000-000000000d01', '00000000-0000-0000-0000-000000000d02')$$,
  '23505', null, 'blokir ganda -> 23505 (diabaikan klien)');
select is((select count(*)::int from public.blocks where blocker_id = '00000000-0000-0000-0000-000000000d01'), 1,
          'a hanya melihat daftar blokirnya');
select pg_temp.as_user('00000000-0000-0000-0000-000000000d02');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d02', 'text', 'halo?')$$,
  '42501', null, 'b juga tidak bisa mengirim ke pemblokirnya');
select is((select count(*)::int from public.blocks), 0, 'b tidak melihat blokir a');
select throws_ok($$select public.start_dm('00000000-0000-0000-0000-000000000d01')$$,
                 'P0001', 'blocked', 'start_dm ke pemblokir ditolak');

-- ---- ignore_dm (+blokir) pada permintaan baru ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000d03');
select lives_ok($$select public.start_dm('00000000-0000-0000-0000-000000000d02')$$, 'c memulai DM ke b');
select lives_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000d03', 'text', 'Permisi')$$,
  'c mengirim permintaan pertama');
select pg_temp.as_user('00000000-0000-0000-0000-000000000d02');
select throws_ok($$select public.ignore_dm((select id from public.conversations where requester_id = '00000000-0000-0000-0000-000000000d02'), false)$$,
                 '42501', null, 'peminta tidak bisa ignore permintaannya sendiri / percakapan lain');
select lives_ok($$select public.ignore_dm((select id from public.conversations where requester_id = '00000000-0000-0000-0000-000000000d03'), true)$$,
                'b mengabaikan permintaan c sekaligus memblokir');
select is((select count(*)::int from public.conversations where requester_id = '00000000-0000-0000-0000-000000000d03'), 0,
          'percakapan dan pesan permintaan terhapus');
select is((select count(*)::int from public.blocks where blocker_id = '00000000-0000-0000-0000-000000000d02'
           and blocked_id = '00000000-0000-0000-0000-000000000d03'), 1, 'c tercatat diblokir b');

select * from finish();
rollback;
