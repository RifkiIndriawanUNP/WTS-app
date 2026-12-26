-- =============================================================================
-- WTS | tests/push_notif.test.sql (pgTAP) : tahap 8
-- Pemicu trg_push_notification menyaring push berdasarkan device_tokens dan
-- profiles.notif_prefs (kunci chat / cod / post). invoke_edge diganti pencatat
-- di dalam transaksi ini (otomatis dibatalkan di akhir), jadi tidak ada
-- panggilan jaringan sungguhan. Prasyarat: seed.sql sudah berjalan.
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
  ('00000000-0000-0000-0000-000000000e01', 'pn1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e02', 'pn2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e03', 'pn3@nusaputra.ac.id');
insert into public.profiles (id, username) values
  ('00000000-0000-0000-0000-000000000e01', 'push_a'),
  ('00000000-0000-0000-0000-000000000e02', 'push_b'),
  ('00000000-0000-0000-0000-000000000e03', 'push_tanpa_token');
insert into public.device_tokens (user_id, fcm_token) values
  ('00000000-0000-0000-0000-000000000e01', 'token-pn1'),
  ('00000000-0000-0000-0000-000000000e02', 'token-pn2');

-- pencatat pengganti invoke_edge
create table public.push_log (fn text, body jsonb);
create or replace function public.invoke_edge(fn text, body jsonb default '{}'::jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin insert into public.push_log values (fn, body); end $$;

create function pg_temp.n_push(p_user uuid) returns bigint language sql as $$
  select count(*) from public.push_log l
   join public.notifications n on n.id = (l.body ->> 'notification_id')::uuid
  where n.user_id = p_user $$;

-- ---- tanpa token: tidak ada push ----
select public.notify('00000000-0000-0000-0000-000000000e03', 'comment', '{}');
select is(pg_temp.n_push('00000000-0000-0000-0000-000000000e03'), 0::bigint, 'tanpa device token: tidak ada push');

-- ---- bawaan (notif_prefs kosong): semua kategori terkirim ----
select public.notify('00000000-0000-0000-0000-000000000e01', 'comment', '{}');
select public.notify('00000000-0000-0000-0000-000000000e01', 'message', '{}');
select public.notify('00000000-0000-0000-0000-000000000e01', 'market_offer', '{}');
select is(pg_temp.n_push('00000000-0000-0000-0000-000000000e01'), 3::bigint, 'prefs kosong: comment, message, market_offer terkirim');

-- ---- pemilik mengubah notif_prefs lewat klien ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
update public.profiles set notif_prefs = '{"chat": false}' where id = '00000000-0000-0000-0000-000000000e01';
select is((select notif_prefs ->> 'chat' from public.profiles where id = '00000000-0000-0000-0000-000000000e01'), 'false', 'pemilik bisa mengubah notif_prefs');
reset role;

select public.notify('00000000-0000-0000-0000-000000000e01', 'message', '{}');
select is(pg_temp.n_push('00000000-0000-0000-0000-000000000e01'), 3::bigint, 'chat=false: pesan TIDAK dikirim');
select public.notify('00000000-0000-0000-0000-000000000e01', 'comment', '{}');
select is(pg_temp.n_push('00000000-0000-0000-0000-000000000e01'), 4::bigint, 'chat=false: komentar (post) tetap dikirim');
select public.notify('00000000-0000-0000-0000-000000000e01', 'market_offer', '{}');
select is(pg_temp.n_push('00000000-0000-0000-0000-000000000e01'), 5::bigint, 'chat=false: tawaran (cod) tetap dikirim');

-- ---- cod=false & post=false ----
update public.profiles set notif_prefs = '{"chat": false, "cod": false, "post": false}' where id = '00000000-0000-0000-0000-000000000e01';
select public.notify('00000000-0000-0000-0000-000000000e01', 'market_agreed', '{}');
select public.notify('00000000-0000-0000-0000-000000000e01', 'product_expiring', '{}');
select public.notify('00000000-0000-0000-0000-000000000e01', 'reply', '{}');
select public.notify('00000000-0000-0000-0000-000000000e01', 'post_expiring', '{}');
select is(pg_temp.n_push('00000000-0000-0000-0000-000000000e01'), 5::bigint, 'semua kunci false: cod/post/chat tidak dikirim');

-- ---- tipe penting selalu terkirim ----
select public.notify('00000000-0000-0000-0000-000000000e01', 'moderation', '{}');
select public.notify('00000000-0000-0000-0000-000000000e01', 'appeal_result', '{}');
select public.notify('00000000-0000-0000-0000-000000000e01', 'account_inactive_warning', '{}');
select is(pg_temp.n_push('00000000-0000-0000-0000-000000000e01'), 8::bigint, 'moderation/appeal_result/akun tidak aktif: selalu dikirim');

-- ---- isolasi antar akun ----
select is(pg_temp.n_push('00000000-0000-0000-0000-000000000e02'), 0::bigint, 'pengaturan akun A tidak memengaruhi akun B');
select public.notify('00000000-0000-0000-0000-000000000e02', 'message', '{}');
select is(pg_temp.n_push('00000000-0000-0000-0000-000000000e02'), 1::bigint, 'akun B (prefs kosong) tetap menerima push');

select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
update public.profiles set notif_prefs = '{"chat": false}' where id = '00000000-0000-0000-0000-000000000e01';
reset role;
select is((select notif_prefs ->> 'chat' from public.profiles where id = '00000000-0000-0000-0000-000000000e01'), 'false', 'akun lain tidak bisa mengubah notif_prefs orang lain (tetap seperti semula)');
select is((select notif_prefs ->> 'cod' from public.profiles where id = '00000000-0000-0000-0000-000000000e01'), 'false', 'isi notif_prefs akun A tidak berubah oleh akun B');

-- ---- notifikasi milik orang lain tidak terbaca / tidak bisa ditandai ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select is((select count(*) from public.notifications where user_id = '00000000-0000-0000-0000-000000000e01'), 0::bigint, 'RLS: tidak bisa membaca notifikasi akun lain');
update public.notifications set is_read = true where user_id = '00000000-0000-0000-0000-000000000e01';
reset role;
select is((select count(*) from public.notifications where user_id = '00000000-0000-0000-0000-000000000e01' and is_read), 0::bigint, 'RLS: tidak bisa menandai dibaca notifikasi akun lain');

-- pemilik bisa menandai dibaca, tetapi tidak bisa mengubah isi
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
update public.notifications set is_read = true where user_id = '00000000-0000-0000-0000-000000000e01';
select is((select count(*) from public.notifications where is_read), (select count(*) from public.notifications), 'pemilik bisa menandai semua dibaca');
select throws_ok($$update public.notifications set type = 'x'$$, '42501', null, 'pemilik tidak boleh mengubah kolom type');
reset role;

-- ---- register_device_token ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e03');
select lives_ok($$select public.register_device_token('token-baru-0123456789abcdef', 'android')$$, 'akun aktif bisa mendaftarkan token');
select is((select user_id from public.device_tokens where fcm_token = 'token-baru-0123456789abcdef'), '00000000-0000-0000-0000-000000000e03'::uuid, 'token tercatat atas nama pemanggil');
select throws_ok($$select public.register_device_token('pendek', 'android')$$, 'P0001', null, 'token terlalu pendek ditolak');
select throws_ok($$select public.register_device_token('token-baru-0123456789abcdef', 'windows')$$, 'P0001', null, 'platform tidak dikenal ditolak');
reset role;

-- perangkat yang sama dipakai akun lain: token pindah, tidak ada duplikat
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select lives_ok($$select public.register_device_token('token-baru-0123456789abcdef', 'android')$$, 'token yang sama bisa didaftarkan akun lain');
select is((select user_id from public.device_tokens where fcm_token = 'token-baru-0123456789abcdef'), '00000000-0000-0000-0000-000000000e02'::uuid, 'token pindah ke akun baru');
select is((select count(*) from public.device_tokens where fcm_token = 'token-baru-0123456789abcdef'), 1::bigint, 'tetap satu baris untuk token itu');
-- hapus token sendiri lewat tabel (dipakai saat keluar)
delete from public.device_tokens where fcm_token = 'token-baru-0123456789abcdef';
select is((select count(*) from public.device_tokens where fcm_token = 'token-baru-0123456789abcdef'), 0::bigint, 'pemilik bisa menghapus tokennya');
-- tidak bisa menghapus token orang lain
delete from public.device_tokens where fcm_token = 'token-pn1';
reset role;
select is((select count(*) from public.device_tokens where fcm_token = 'token-pn1'), 1::bigint, 'tidak bisa menghapus token akun lain');

-- anon tidak bisa memanggil
select set_config('request.jwt.claims', '', true);
set local role anon;
select throws_ok($$select public.register_device_token('token-baru-0123456789abcdef', 'android')$$, '42501', null, 'anon tidak bisa mendaftarkan token');
reset role;

select * from finish();
rollback;
