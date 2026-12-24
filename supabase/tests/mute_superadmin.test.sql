-- =============================================================================
-- WTS | tests/mute_superadmin.test.sql (pgTAP) : bisu (mute), super admin, notifikasi staf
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
  ('00000000-0000-0000-0000-000000000e01', 'ms_super@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e02', 'ms_admin@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e03', 'ms_mod@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e04', 'ms_user@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e05', 'ms_rep1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e06', 'ms_rep2@nusaputra.ac.id');
insert into public.profiles (id, username, role) values
  ('00000000-0000-0000-0000-000000000e01', 'ms_super', 'admin'),
  ('00000000-0000-0000-0000-000000000e02', 'ms_admin', 'admin'),
  ('00000000-0000-0000-0000-000000000e03', 'ms_mod', 'moderator'),
  ('00000000-0000-0000-0000-000000000e04', 'ms_biasa', 'user'),
  ('00000000-0000-0000-0000-000000000e05', 'ms_pelapor1', 'user'),
  ('00000000-0000-0000-0000-000000000e06', 'ms_pelapor2', 'user');
select set_config('wts.internal', '1', true);
update public.profiles set is_super_admin = true where id = '00000000-0000-0000-0000-000000000e01';

-- kolom baru tidak bisa diubah klien
select pg_temp.as_user('00000000-0000-0000-0000-000000000e04');
select throws_ok($$select set_config('wts.internal', '1', true);
update public.profiles set is_super_admin = true where id = auth.uid()$$, '42501', null, 'user tidak bisa menjadikan dirinya super admin');
select throws_ok($$update public.profiles set muted_until = null where id = auth.uid()$$, '42501', null, 'user tidak bisa membuka bisunya sendiri');
select lives_ok($$select public.create_post('post sebelum dibisukan', array[(select id from public.tags where scope = 'timeline' limit 1)]::smallint[])$$, 'user belum bisu bisa posting');
reset role;

-- notifikasi staf: laporan warga pertama pada target -> semua staf; laporan kedua pada target sama -> tidak lagi
select pg_temp.as_user('00000000-0000-0000-0000-000000000e05');
insert into public.reports (reporter_id, target_type, target_id, reason)
  values ('00000000-0000-0000-0000-000000000e05', 'user', '00000000-0000-0000-0000-000000000e04', 'spam');
reset role;
select is((select count(*)::int from public.notifications where type = 'report_new' and user_id in
  ('00000000-0000-0000-0000-000000000e01','00000000-0000-0000-0000-000000000e02','00000000-0000-0000-0000-000000000e03')),
  3, 'laporan pertama memberi notifikasi ke 3 staf');
select is((select count(*)::int from public.notifications where type = 'report_new' and user_id = '00000000-0000-0000-0000-000000000e04'),
  0, 'pengguna biasa tidak dapat notifikasi laporan');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e06');
insert into public.reports (reporter_id, target_type, target_id, reason)
  values ('00000000-0000-0000-0000-000000000e06', 'user', '00000000-0000-0000-0000-000000000e04', 'spam');
reset role;
select is((select count(*)::int from public.notifications where type = 'report_new' and user_id = '00000000-0000-0000-0000-000000000e01'),
  1, 'laporan kedua pada target yang sama tidak menambah notifikasi');

-- moderator membisukan 3 hari
select pg_temp.as_user('00000000-0000-0000-0000-000000000e03');
select lives_ok($$select public.moderate_action((select id from public.reports_staff where target_id = '00000000-0000-0000-0000-000000000e04' limit 1), 'mute_3', 'tes bisu')$$,
  'moderator boleh membisukan 3 hari');
reset role;
select ok((select muted_until from public.profiles where id = '00000000-0000-0000-0000-000000000e04') between now() + interval '2 days 23 hours' and now() + interval '3 days 1 hour',
  'muted_until = sekitar 3 hari ke depan');
select is((select strike_count::int from public.profiles where id = '00000000-0000-0000-0000-000000000e04'), 1, 'bisu dihitung sebagai strike');
select is((select status::text from public.profiles where id = '00000000-0000-0000-0000-000000000e04'), 'active', 'akun tetap aktif (hanya dibisukan)');

-- efek bisu
select pg_temp.as_user('00000000-0000-0000-0000-000000000e04');
select throws_ok($$select public.create_post('post saat bisu', array[(select id from public.tags where scope = 'timeline' limit 1)]::smallint[])$$, '42501', 'account_muted', 'user bisu tidak bisa posting');
select throws_ok($$select public.create_product('Buku bisu', 'Buku', 'sell', 20000, 'used',
    array[(select id from public.tags where scope = 'product' and slug = 'buku-modul')]::smallint[],
    '[{"path":"11111111-1111-1111-1111-111111111111.jpg","w":100,"h":100}]'::jsonb)$$, '42501', 'account_muted', 'user bisu tidak bisa jual produk');
select throws_ok($$insert into public.comments (post_id, author_id, body)
    values ((select id from public.posts where author_id = auth.uid() limit 1), auth.uid(), 'komentar saat bisu')$$, '42501', null, 'user bisu tidak bisa komentar');
select ok((select count(*) from public.posts_public) >= 1, 'user bisu tetap bisa membaca');
reset role;

-- bisu berakhir
select set_config('wts.internal', '1', true);
update public.profiles set muted_until = now() - interval '1 minute' where id = '00000000-0000-0000-0000-000000000e04';
select pg_temp.as_user('00000000-0000-0000-0000-000000000e04');
select lives_ok($$select public.create_post('post setelah bisu berakhir', array[(select id from public.tags where scope = 'timeline' limit 1)]::smallint[])$$, 'bisu kadaluarsa -> bisa posting lagi');
reset role;

-- super admin
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select throws_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000e01', 'warn', 'tes')$$, '42501', 'forbidden', 'admin biasa tidak bisa menindak super admin');
select throws_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000e02', 'warn', 'tes')$$, '42501', 'own_content', 'admin biasa tidak bisa menindak diri sendiri');
reset role;
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select lives_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000e02', 'warn', 'tes')$$, 'super admin bisa menindak admin lain');
select lives_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000e03', 'suspend_7', 'tes')$$, 'super admin bisa menindak moderator');
select throws_ok($$select public.staff_act('user', '00000000-0000-0000-0000-000000000e01', 'warn', 'tes')$$, '42501', 'own_content', 'super admin tidak bisa menindak diri sendiri');
select is(public.is_super_admin(), true, 'is_super_admin() true untuk super admin');
reset role;
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select is(public.is_super_admin(), false, 'is_super_admin() false untuk admin biasa');
reset role;

select * from finish();
rollback;
