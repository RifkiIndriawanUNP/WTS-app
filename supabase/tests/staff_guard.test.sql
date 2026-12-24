-- =============================================================================
-- WTS | tests/staff_guard.test.sql (pgTAP) : tahap 9C
-- Staf tidak boleh menindak diri sendiri / staf yang setara atau lebih tinggi.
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
  ('00000000-0000-0000-0000-000000000f01', 'sg_adm@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000f02', 'sg_mod1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000f03', 'sg_mod2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000f04', 'sg_user@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000f05', 'sg_rep@nusaputra.ac.id');
insert into public.profiles (id, username, role) values
  ('00000000-0000-0000-0000-000000000f01', 'sg_admin', 'admin'),
  ('00000000-0000-0000-0000-000000000f02', 'sg_mod_satu', 'moderator'),
  ('00000000-0000-0000-0000-000000000f03', 'sg_mod_dua', 'moderator'),
  ('00000000-0000-0000-0000-000000000f04', 'sg_biasa', 'user'),
  ('00000000-0000-0000-0000-000000000f05', 'sg_pelapor', 'user');

-- pelapor melaporkan admin dan moderator (laporan akun)
select pg_temp.as_user('00000000-0000-0000-0000-000000000f05');
insert into public.reports (reporter_id, target_type, target_id, reason)
  values ('00000000-0000-0000-0000-000000000f05', 'user', '00000000-0000-0000-0000-000000000f01', 'spam'),
         ('00000000-0000-0000-0000-000000000f05', 'user', '00000000-0000-0000-0000-000000000f03', 'spam');
reset role;

-- moderator 1
select pg_temp.as_user('00000000-0000-0000-0000-000000000f02');
select throws_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000f01', 'warn', 'tes sanksi')$$, '42501', 'forbidden', 'moderator tidak bisa menindak admin');
select throws_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000f03', 'warn', 'tes sanksi')$$, '42501', 'forbidden', 'moderator tidak bisa menindak moderator lain');
select throws_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000f02', 'warn', 'tes sanksi')$$, '42501', 'own_content', 'moderator tidak bisa menindak diri sendiri');
select lives_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000f04', 'warn', 'tes sanksi')$$, 'moderator tetap bisa menindak pengguna biasa');
select lives_ok($$select public.moderate_action((select id from public.reports_staff where target_id = '00000000-0000-0000-0000-000000000f01' limit 1), 'dismiss', null)$$,
  'mengabaikan laporan terhadap admin tetap boleh');
reset role;

-- admin
select pg_temp.as_user('00000000-0000-0000-0000-000000000f01');
select throws_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000f01', 'warn', 'tes sanksi')$$, '42501', 'own_content', 'admin tidak bisa menindak diri sendiri');
select lives_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000f03', 'warn', 'tes sanksi')$$, 'admin bisa menindak moderator');
reset role;
select is((select count(*) from public.user_strikes where user_id = '00000000-0000-0000-0000-000000000f01'), 0::bigint, 'tidak ada strike pada admin');

select * from finish();
rollback;
