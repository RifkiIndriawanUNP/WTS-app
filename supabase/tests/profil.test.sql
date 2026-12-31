-- =============================================================================
-- WTS | tests/profil.test.sql (pgTAP) : sampul profil (banner_path) & kepemilikan path foto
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
  ('00000000-0000-0000-0000-0000000000e1', 'e1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-0000000000e2', 'e2@nusaputra.ac.id');
insert into public.profiles (id, username) values
  ('00000000-0000-0000-0000-0000000000e1', 'prof_satu'),
  ('00000000-0000-0000-0000-0000000000e2', 'prof_dua');

select pg_temp.as_user('00000000-0000-0000-0000-0000000000e1');
select lives_ok($$update public.profiles set banner_path = '00000000-0000-0000-0000-0000000000e1/banner-1.jpg'
  where id = '00000000-0000-0000-0000-0000000000e1'$$, 'pengguna boleh mengisi banner_path di foldernya');
select throws_ok($$update public.profiles set banner_path = '00000000-0000-0000-0000-0000000000e2/banner-x.jpg'
  where id = '00000000-0000-0000-0000-0000000000e1'$$, '23514', null, 'banner_path di folder orang lain ditolak');
select throws_ok($$update public.profiles set avatar_path = '00000000-0000-0000-0000-0000000000e2/avatar-x.jpg'
  where id = '00000000-0000-0000-0000-0000000000e1'$$, '23514', null, 'avatar_path di folder orang lain ditolak');
select lives_ok($$update public.profiles set banner_path = '00000000-0000-0000-0000-0000000000e1/banner-2.jpg'
  where id = '00000000-0000-0000-0000-0000000000e1'$$, 'ganti banner');

reset role; select set_config('request.jwt.claims', '{}', true);
select is((select count(*)::int from public.file_delete_queue
            where bucket = 'avatars' and path = '00000000-0000-0000-0000-0000000000e1/banner-1.jpg'),
          1, 'banner lama diantrekan untuk dihapus saat diganti');

select pg_temp.as_user('00000000-0000-0000-0000-0000000000e2');
select is((select banner_path from public.profiles_public where username = 'prof_satu'),
          '00000000-0000-0000-0000-0000000000e1/banner-2.jpg', 'banner tampil di profiles_public');

reset role; select set_config('request.jwt.claims', '{}', true);
delete from public.profiles where id = '00000000-0000-0000-0000-0000000000e1';
select is((select count(*)::int from public.file_delete_queue
            where bucket = 'avatars' and path = '00000000-0000-0000-0000-0000000000e1/banner-2.jpg'),
          1, 'banner ikut diantrekan saat akun dihapus');

select * from finish();
rollback;
