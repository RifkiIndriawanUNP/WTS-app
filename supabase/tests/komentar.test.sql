-- =============================================================================
-- WTS | tests/komentar.test.sql (pgTAP) : thread maks 3 tingkat + tag balasan (reply_to_id)
-- Prasyarat: seed.sql berjalan (rate_limits terisi: komentar 5/menit per pengguna).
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

-- ---- data awal ----
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000c1', 'k1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-0000000000c2', 'k2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-0000000000c3', 'k3@nusaputra.ac.id');
insert into public.profiles (id, username) values
  ('00000000-0000-0000-0000-0000000000c1', 'kom_satu'),
  ('00000000-0000-0000-0000-0000000000c2', 'kom_dua'),
  ('00000000-0000-0000-0000-0000000000c3', 'kom_tiga');
insert into public.posts (id, author_id, caption, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c1', 'post biasa', false),
  ('00000000-0000-0000-0000-0000000000d2', '00000000-0000-0000-0000-0000000000c1', 'post anonim', true);

-- ---- rantai: k0(c2) <- k1(c3) <- k2(c2) <- k3(c3) <- k4(c2) ----
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c2');
select lives_ok($$insert into public.comments (post_id, author_id, body)
  values ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c2', 'k0')$$, 'k0 komentar utama');

reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c3');
select lives_ok($$insert into public.comments (post_id, author_id, parent_id, body)
  values ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c3',
          (select id from public.comments_public where body = 'k0'), 'k1')$$, 'k1 membalas k0');

reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c2');
select lives_ok($$insert into public.comments (post_id, author_id, parent_id, body)
  values ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c2',
          (select id from public.comments_public where body = 'k1'), 'k2')$$, 'k2 membalas k1 (tingkat 3)');

reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c3');
select lives_ok($$insert into public.comments (post_id, author_id, parent_id, body)
  values ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c3',
          (select id from public.comments_public where body = 'k2'), 'k3')$$, 'k3 membalas komentar tingkat 3 (boleh)');
select throws_ok($$insert into public.comments (post_id, author_id, body, reply_to_id)
  values ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c3', 'curang',
          (select id from public.comments_public where body = 'k0'))$$,
  '42501', null, 'klien tidak bisa mengisi reply_to_id sendiri');

reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c2');
select lives_ok($$insert into public.comments (post_id, author_id, parent_id, body)
  values ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c2',
          (select id from public.comments_public where body = 'k3'), 'k4')$$, 'k4 membalas k3');

-- ---- hasil (konteks internal) ----
reset role; select set_config('request.jwt.claims', '{}', true);
select is((select max(depth)::int from public.comments where post_id = '00000000-0000-0000-0000-0000000000d1'), 2,
          'tidak ada tingkat ke-4: kedalaman maksimal 2');
select is((select depth::int from public.comments where body = 'k3'), 2, 'k3 tetap di tingkat 3');
select is((select parent_id from public.comments where body = 'k3'),
          (select id from public.comments where body = 'k1'), 'k3 sejajar dengan yang dibalas (induk = k1)');
select is((select reply_to_id from public.comments where body = 'k3'),
          (select id from public.comments where body = 'k2'), 'k3 menandai k2 sebagai yang dibalas');
select is((select reply_to_id from public.comments where body = 'k4'),
          (select id from public.comments where body = 'k3'), 'k4 menandai k3');
select is((select reply_to_id from public.comments where body = 'k0'), null, 'komentar utama tanpa tag balasan');
select is((select count(*)::int from public.notifications
            where user_id = '00000000-0000-0000-0000-0000000000c2' and type = 'reply'
              and payload ->> 'comment_id' = (select id::text from public.comments where body = 'k3')),
          1, 'notifikasi balasan ke orang yang dibalas (k2), bukan ke induk thread');

-- ---- tampilan: nama yang dibalas ----
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c1');
select is((select reply_to_username from public.comments_public where body = 'k3'), 'kom_dua',
          'view: k3 menampilkan @kom_dua');
select is((select reply_to_username from public.comments_public where body = 'k0'), null, 'view: komentar utama tanpa nama');

-- ---- anonim: yang dibalas penulis anonim tidak boleh bocor ----
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c1');
select lives_ok($$insert into public.comments (post_id, author_id, body)
  values ('00000000-0000-0000-0000-0000000000d2', '00000000-0000-0000-0000-0000000000c1', 'a0')$$, 'OP anonim berkomentar');
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c2');
select lives_ok($$insert into public.comments (post_id, author_id, parent_id, body)
  values ('00000000-0000-0000-0000-0000000000d2', '00000000-0000-0000-0000-0000000000c2',
          (select id from public.comments_public where body = 'a0'), 'a1')$$, 'membalas OP anonim');
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c3');
select is((select reply_to_username from public.comments_public where body = 'a1'), null,
          'anonim: nama OP anonim tidak muncul di tag balasan');
select is((select reply_to_is_anonymous from public.comments_public where body = 'a1'), true,
          'anonim: ditandai reply_to_is_anonymous');

select * from finish();
rollback;
