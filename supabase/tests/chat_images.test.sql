-- =============================================================================
-- WTS | tests/chat_images.test.sql (pgTAP) : gambar chat (tahap 7C)
-- Bucket chat-images: path {dm|market}/{chat_id}/{uid}/{file}. Hanya anggota chat
-- yang boleh mengunggah (ke folder uid sendiri) dan membaca; pesan bertipe image
-- wajib membawa meta.path berawalan path chat & pengirimnya.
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

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000000e01', 'e1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e02', 'e2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000e03', 'e3@nusaputra.ac.id');
insert into public.profiles (id, username) values
  ('00000000-0000-0000-0000-000000000e01', 'img_a'),
  ('00000000-0000-0000-0000-000000000e02', 'img_b'),
  ('00000000-0000-0000-0000-000000000e03', 'img_c');

-- percakapan a-b yang sudah diterima
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select public.start_dm('00000000-0000-0000-0000-000000000e02');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select public.accept_dm((select id from public.conversations));

-- ---- unggah ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select lives_ok($$insert into storage.objects (bucket_id, name, owner_id)
  values ('chat-images', 'dm/' || (select id from public.conversations) || '/00000000-0000-0000-0000-000000000e01/a1.jpg',
          '00000000-0000-0000-0000-000000000e01')$$, 'anggota mengunggah ke folder uid sendiri');
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id)
  values ('chat-images', 'dm/' || (select id from public.conversations) || '/00000000-0000-0000-0000-000000000e02/a2.jpg',
          '00000000-0000-0000-0000-000000000e01')$$, '42501', null, 'tidak bisa mengunggah ke folder uid orang lain');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e03');
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id)
  values ('chat-images', 'dm/' || (select id from public.conversations limit 1) || '/00000000-0000-0000-0000-000000000e03/c1.jpg',
          '00000000-0000-0000-0000-000000000e03')$$, '42501', null, 'orang luar tidak bisa mengunggah ke chat orang lain');
reset role;
select ok((select count(*) from public.conversations) = 1, 'fixture percakapan ada');
select pg_temp.as_user('00000000-0000-0000-0000-000000000e03');
select is((select count(*)::int from storage.objects where bucket_id = 'chat-images'), 0, 'orang luar tidak melihat gambar chat');

-- ---- pesan gambar ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e01');
select lives_ok($$insert into public.messages (dm_conversation_id, sender_id, type, meta)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000e01', 'image',
          jsonb_build_object('path', 'dm/' || (select id from public.conversations) || '/00000000-0000-0000-0000-000000000e01/a1.jpg', 'w', 800, 'h', 600))$$,
  'pesan gambar dengan path yang benar');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, meta)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000e01', 'image', '{}')$$,
  'P0001', 'invalid_image', 'pesan gambar tanpa path ditolak');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, meta)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000e01', 'image',
          jsonb_build_object('path', 'dm/' || (select id from public.conversations) || '/00000000-0000-0000-0000-000000000e02/a2.jpg'))$$,
  'P0001', 'invalid_image_path', 'path milik orang lain ditolak');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, meta)
  values ((select id from public.conversations), '00000000-0000-0000-0000-000000000e01', 'image',
          '{"path":"dm/00000000-0000-0000-0000-00000000beef/00000000-0000-0000-0000-000000000e01/x.jpg"}')$$,
  'P0001', 'invalid_image_path', 'path chat lain ditolak');

-- ---- baca oleh anggota ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000e02');
select is((select count(*)::int from storage.objects where bucket_id = 'chat-images'), 1, 'lawan bicara dapat melihat gambar chat');

select * from finish();
rollback;
