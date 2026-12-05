-- =============================================================================
-- WTS | tests/posts.test.sql (pgTAP) : H5 (umur maks 45 hari), thumbnail, touch_last_login, create_post
-- Prasyarat: seed.sql sudah berjalan (tag linimasa dipakai create_post).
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

-- ---- Data awal (postgres = konteks internal, guard dilewati) ----
insert into auth.users (id, email) values ('00000000-0000-0000-0000-0000000000a1', 'p1@nusaputra.ac.id');
insert into public.profiles (id, username, last_login_at, inactive_warned_at) values
  ('00000000-0000-0000-0000-0000000000a1', 'penulis_1', now() - interval '2 days', now() - interval '1 day');

-- P1: umur 20 hari, kedaluwarsa 10 hari lagi (aktif)
-- P2: umur 40 hari, kedaluwarsa 5 hari lagi (= created + 45 hari)
-- P3: umur 2 hari, sudah expired (belum dipulihkan)
-- P4: umur 50 hari, expired, masa pemulihan sudah lewat
insert into public.posts (id, author_id, caption, status, created_at, expires_at) values
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a1', 'p1', 'active',  now() - interval '20 days', now() + interval '10 days'),
  ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000a1', 'p2', 'active',  now() - interval '40 days', now() + interval '5 days'),
  ('00000000-0000-0000-0000-0000000000b3', '00000000-0000-0000-0000-0000000000a1', 'p3', 'expired', now() - interval '2 days',  now() - interval '1 day'),
  ('00000000-0000-0000-0000-0000000000b4', '00000000-0000-0000-0000-0000000000a1', 'p4', 'expired', now() - interval '50 days', now() - interval '20 days');

select is((select hard_delete_at from public.posts where id = '00000000-0000-0000-0000-0000000000b2'),
          (select created_at + interval '45 days' from public.posts where id = '00000000-0000-0000-0000-0000000000b2'),
          'H5: hard_delete_at = LEAST(expires+15 hari, created+45 hari)');

-- ---- sebagai penulis ----
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');

select throws_ok($$update public.posts set expires_at = now() + interval '30 days' where id = '00000000-0000-0000-0000-0000000000b1'$$,
                 'invalid_expiry', 'H5: perpanjangan melewati created+30 hari ditolak');
select lives_ok($$update public.posts set expires_at = now() + interval '5 days' where id = '00000000-0000-0000-0000-0000000000b1'$$,
                'H5: perpanjangan dalam batas created+30 hari boleh');
select throws_ok($$update public.posts set expires_at = now() + interval '5 days' where id = '00000000-0000-0000-0000-0000000000b3'$$,
                 'invalid_expiry', 'H5: post expired tidak bisa diperpanjang tanpa dipulihkan');
select lives_ok($$update public.posts set status = 'active', expires_at = now() + interval '29 days' where id = '00000000-0000-0000-0000-0000000000b3'$$,
                'H5: pemulihan post expired boleh');
select is((select expires_at from public.posts where id = '00000000-0000-0000-0000-0000000000b3'),
          now() + interval '7 days', 'H5: expires_at dari klien diabaikan, dipaksa now()+7 hari');
select ok((select hard_delete_at <= created_at + interval '45 days' from public.posts where id = '00000000-0000-0000-0000-0000000000b3'),
          'H5: setelah pemulihan umur post tetap <= 45 hari');
select throws_ok($$update public.posts set status = 'active' where id = '00000000-0000-0000-0000-0000000000b4'$$,
                 'too_late_to_restore', 'H5: pemulihan setelah hard_delete_at ditolak');

-- ---- thumbnail (10.5): {uuid}_t.webp diterima, nama lain ditolak ----
select lives_ok($$insert into storage.objects (bucket_id, name, owner_id)
                  values ('post-images', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa_t.webp', '00000000-0000-0000-0000-0000000000a1')$$,
                'thumbnail {uuid}_t.webp diterima policy storage');
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id)
                   values ('post-images', 'bukan-uuid.webp', '00000000-0000-0000-0000-0000000000a1')$$,
                 '42501', null, 'nama file bukan uuid ditolak');
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id)
                   values ('post-images', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa_x.webp', '00000000-0000-0000-0000-0000000000a1')$$,
                 '42501', null, 'akhiran selain _t ditolak');

-- ---- create_post end-to-end (juga menguji view dengan (select is_active_user())) ----
select lives_ok($$select public.create_post('Halo dari pgTAP',
                    (select array_agg(id) from (select id from public.tags where scope = 'timeline' and is_active order by sort_order limit 1) t),
                    '[]'::jsonb, false, 7, '{}'::jsonb)$$, 'create_post berjalan');
select is((select count(*)::int from public.posts_public where caption = 'Halo dari pgTAP'), 1, 'post baru tampil di posts_public');
select ok((select hard_delete_at = expires_at + interval '15 days' from public.posts where caption = 'Halo dari pgTAP'),
          'post baru: hard_delete_at = expires_at + 15 hari');

-- ---- touch_last_login (dulu ditolak guard profiles) ----
select lives_ok($$select public.touch_last_login()$$, 'touch_last_login tidak lagi ditolak guard profiles');

-- ---- kembali ke postgres ----
reset role; select set_config('request.jwt.claims', '{}', true);
select is((select inactive_warned_at from public.profiles where id = '00000000-0000-0000-0000-0000000000a1'), null,
          'touch_last_login mereset inactive_warned_at');
select ok((select last_login_at >= now() - interval '1 minute' from public.profiles where id = '00000000-0000-0000-0000-0000000000a1'),
          'touch_last_login memperbarui last_login_at');

-- ---- hapus post bergambar -> file asli + thumbnail masuk antrean ----
insert into public.posts (id, author_id, caption) values
  ('00000000-0000-0000-0000-0000000000b5', '00000000-0000-0000-0000-0000000000a1', 'post bergambar');
insert into public.post_images (post_id, path) values
  ('00000000-0000-0000-0000-0000000000b5', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb.webp');
delete from public.posts where id = '00000000-0000-0000-0000-0000000000b5';
select is((select count(*)::int from public.file_delete_queue
            where bucket = 'post-images'
              and path in ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb.webp', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb_t.webp')),
          2, 'hapus post mengantrekan file asli DAN thumbnail');

select * from finish();
rollback;
