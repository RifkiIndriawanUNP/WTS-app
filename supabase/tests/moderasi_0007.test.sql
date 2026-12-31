-- =============================================================================
-- WTS | tests/moderasi_0007.test.sql (pgTAP) : staff_act, decide_appeal, admin_restore_user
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

-- a1 admin | m1 moderator | v1, v2 korban | u1 pengguna biasa
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000000a01', 'adm@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000a02', 'mod@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000a03', 'v1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000a04', 'v2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000a05', 'u1@nusaputra.ac.id');
insert into public.profiles (id, username, role) values
  ('00000000-0000-0000-0000-000000000a01', 'mod_admin', 'admin'),
  ('00000000-0000-0000-0000-000000000a02', 'mod_staf', 'moderator'),
  ('00000000-0000-0000-0000-000000000a03', 'mod_korban1', 'user'),
  ('00000000-0000-0000-0000-000000000a04', 'mod_korban2', 'user'),
  ('00000000-0000-0000-0000-000000000a05', 'mod_biasa', 'user');
insert into public.posts (id, author_id, caption) values
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-000000000a03', 'post bermasalah');

-- ---- staff_act ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000a05');
select throws_ok($$select public.staff_act('post', '00000000-0000-0000-0000-0000000000b1', 'hide', 'x')$$,
  '42501', null, 'pengguna biasa tidak bisa staff_act');
reset role; select set_config('request.jwt.claims', '{}', true);

select pg_temp.as_user('00000000-0000-0000-0000-000000000a02');
select throws_ok($$select public.staff_act('post', '00000000-0000-0000-0000-0000000000b1', 'dismiss', null)$$,
  'P0001', 'invalid_action', 'staff_act tidak menerima dismiss');
select throws_ok($$select public.staff_act('message', '00000000-0000-0000-0000-0000000000b1', 'hide', null)$$,
  'P0001', 'invalid_target', 'staff_act tidak untuk pesan');
select throws_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000a03', 'ban', 'spam')$$,
  '42501', 'admin_only', 'moderator tidak bisa ban (batas peran)');
select lives_ok($$select public.staff_act('post', '00000000-0000-0000-0000-0000000000b1', 'hide', 'melanggar aturan')$$,
  'moderator menyembunyikan postingan langsung');
reset role; select set_config('request.jwt.claims', '{}', true);
select is((select status::text from public.posts where id = '00000000-0000-0000-0000-0000000000b1'), 'hidden', 'postingan tersembunyi');
select is((select count(*)::int from public.reports where reporter_id is null and target_id = '00000000-0000-0000-0000-0000000000b1'
             and status = 'resolved' and action = 'hide'), 1, 'laporan internal dibuat & selesai');
select is((select count(*)::int from public.audit_logs where action = 'moderate:hide'
             and target_id = '00000000-0000-0000-0000-0000000000b1'), 1, 'audit log tercatat');
select is((select count(*)::int from public.rate_limits where user_id = '00000000-0000-0000-0000-000000000a02' and action = 'report'), 0,
          'laporan internal tidak memakai rate limit laporan staf');

-- ---- ban oleh admin ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000a01');
select lives_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000a03', 'ban', 'spam berat')$$, 'admin mem-ban v1');
select lives_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000a04', 'ban', 'spam berat')$$, 'admin mem-ban v2');
reset role; select set_config('request.jwt.claims', '{}', true);
select is((select status::text from public.profiles where id = '00000000-0000-0000-0000-000000000a03'), 'banned', 'v1 banned');
select is((select count(*)::int from public.banned_emails
            where email_hash = encode(sha256(convert_to('v1@nusaputra.ac.id', 'utf8')), 'hex')), 1, 'hash email v1 tercatat');

-- ---- banding ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000a03');
select lives_ok($$insert into public.appeals (user_id, message) values ('00000000-0000-0000-0000-000000000a03', 'saya mohon ditinjau ulang')$$,
  'pengguna banned boleh mengajukan banding');
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-000000000a04');
select lives_ok($$insert into public.appeals (user_id, message) values ('00000000-0000-0000-0000-000000000a04', 'ini kesalahan, tolong cek')$$,
  'v2 juga mengajukan banding');
reset role; select set_config('request.jwt.claims', '{}', true);

select pg_temp.as_user('00000000-0000-0000-0000-000000000a02');
select throws_ok($$select public.decide_appeal((select id from public.appeals where user_id = '00000000-0000-0000-0000-000000000a03'), true, 'ok')$$,
  '42501', 'admin_only', 'moderator tidak bisa memutuskan banding');
reset role; select set_config('request.jwt.claims', '{}', true);

select pg_temp.as_user('00000000-0000-0000-0000-000000000a01');
select lives_ok($$select public.decide_appeal((select id from public.appeals where user_id = '00000000-0000-0000-0000-000000000a03'), true, 'salah paham')$$,
  'admin menerima banding v1');
select lives_ok($$select public.decide_appeal((select id from public.appeals where user_id = '00000000-0000-0000-0000-000000000a04'), false, 'bukti kuat')$$,
  'admin menolak banding v2');
select throws_ok($$select public.decide_appeal((select id from public.appeals where user_id = '00000000-0000-0000-0000-000000000a03'), true, null)$$,
  'P0001', 'invalid_state', 'banding yang sudah diputus tidak bisa diputus lagi');
reset role; select set_config('request.jwt.claims', '{}', true);

select is((select status::text from public.profiles where id = '00000000-0000-0000-0000-000000000a03'), 'active', 'v1 aktif lagi');
select is((select count(*)::int from public.banned_emails
            where email_hash = encode(sha256(convert_to('v1@nusaputra.ac.id', 'utf8')), 'hex')), 0, 'hash email v1 dihapus');
select is((select status::text from public.profiles where id = '00000000-0000-0000-0000-000000000a04'), 'banned', 'v2 tetap banned');
select is((select status from public.appeals where user_id = '00000000-0000-0000-0000-000000000a03'), 'accepted', 'status banding v1 accepted');
select is((select decision_note from public.appeals where user_id = '00000000-0000-0000-0000-000000000a04'), 'bukti kuat', 'catatan keputusan tersimpan');
select is((select count(*)::int from public.notifications
            where user_id = '00000000-0000-0000-0000-000000000a03' and type = 'appeal_result'), 1, 'notifikasi hasil banding');
select is((select status::text from public.posts where id = '00000000-0000-0000-0000-0000000000b1'), 'hidden',
          'konten tidak otomatis dipulihkan (manual oleh admin)');

-- ---- admin_restore_user ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000a01');
select throws_ok($$select public.admin_restore_user('00000000-0000-0000-0000-00000000ffff', null)$$, 'P0001', 'user_not_found', 'pengguna tidak ada');
reset role; select set_config('request.jwt.claims', '{}', true);

select ok(not has_function_privilege('authenticated', 'public.trg_report_before_insert()', 'execute'), 'trigger laporan tertutup untuk klien');
select * from finish();
rollback;
