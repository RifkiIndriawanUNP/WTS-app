-- =============================================================================
-- WTS | tests/penetrasi.test.sql (pgTAP) : tahap 11, uji penetrasi ringan
-- Bertindak sebagai pengguna biasa / moderator yang mencoba melewati aturan lewat API
-- (tabel & view langsung). Prasyarat: seed.sql sudah berjalan.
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
  ('00000000-0000-0000-0000-000000000b01', 'pn1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000b02', 'pn2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000b03', 'pn3@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000b04', 'pn4@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000b05', 'pn5@nusaputra.ac.id');
insert into public.profiles (id, username, role) values
  ('00000000-0000-0000-0000-000000000b01', 'pen_penulis', 'user'),
  ('00000000-0000-0000-0000-000000000b02', 'pen_lain',    'user'),
  ('00000000-0000-0000-0000-000000000b03', 'pen_mod',     'moderator'),
  ('00000000-0000-0000-0000-000000000b04', 'pen_admin',   'admin'),
  ('00000000-0000-0000-0000-000000000b05', 'pen_ketiga',  'user');

insert into public.posts (id, author_id, is_anonymous, caption) values
  ('00000000-0000-0000-0000-00000000bb01', '00000000-0000-0000-0000-000000000b01', true,  'post anonim uji'),
  ('00000000-0000-0000-0000-00000000bb02', '00000000-0000-0000-0000-000000000b01', false, 'post biasa uji');
insert into public.comments (id, post_id, author_id, body) values
  ('00000000-0000-0000-0000-00000000cc01', '00000000-0000-0000-0000-00000000bb01', '00000000-0000-0000-0000-000000000b01', 'komentar OP anonim');

-- =========================== 1. Identitas anonim ===========================
select pg_temp.as_user('00000000-0000-0000-0000-000000000b02');
select is((select count(*)::int from public.posts where id = '00000000-0000-0000-0000-00000000bb01'), 0, 'pengguna lain tidak bisa membaca baris posts anonim lewat tabel');
select is((select author_id from public.posts_public where id = '00000000-0000-0000-0000-00000000bb01'), null, 'posts_public: author_id anonim null');
select is((select author_username from public.posts_public where id = '00000000-0000-0000-0000-00000000bb01'), null, 'posts_public: username anonim null');
select is((select count(*)::int from public.comments where id = '00000000-0000-0000-0000-00000000cc01'), 0, 'pengguna lain tidak bisa membaca komentar OP anonim lewat tabel');
select is((select author_id from public.comments_public where id = '00000000-0000-0000-0000-00000000cc01'), null, 'comments_public: author_id OP anonim null');
select throws_ok($$select public.admin_reveal_author('00000000-0000-0000-0000-00000000bb01')$$, '42501', 'admin_only', 'pengguna biasa tidak bisa membuka identitas');
reset role;

select pg_temp.as_user('00000000-0000-0000-0000-000000000b03');
select throws_ok($$select public.admin_reveal_author('00000000-0000-0000-0000-00000000bb01')$$, '42501', 'admin_only', 'moderator tidak bisa membuka identitas');
select is((select count(*)::int from public.posts where id = '00000000-0000-0000-0000-00000000bb01' and author_id is not null), 0, 'MODERATOR tidak bisa membaca author_id post anonim lewat tabel posts');
select is((select count(*)::int from public.comments where id = '00000000-0000-0000-0000-00000000cc01' and author_id is not null), 0, 'MODERATOR tidak bisa membaca author_id komentar anonim lewat tabel comments');
reset role;

-- laporan terhadap post anonim: moderator tidak boleh melihat target_user_id
select pg_temp.as_user('00000000-0000-0000-0000-000000000b02');
insert into public.reports (reporter_id, target_type, target_id, reason)
  values ('00000000-0000-0000-0000-000000000b02', 'post', '00000000-0000-0000-0000-00000000bb01', 'spam');
reset role;
select pg_temp.as_user('00000000-0000-0000-0000-000000000b03');
select is((select count(*)::int from public.reports_staff where target_id = '00000000-0000-0000-0000-00000000bb01' and target_user_id is not null), 0, 'MODERATOR tidak melihat target_user_id laporan post anonim');
select is((select count(*)::int from public.reports_staff where target_id = '00000000-0000-0000-0000-00000000bb01' and (snapshot::text like '%000000000b01%')), 0, 'MODERATOR tidak melihat author_id di snapshot laporan post anonim');
select is((select count(*)::int from public.posts where id = '00000000-0000-0000-0000-00000000bb02'), 1, 'moderator tetap bisa membaca postingan non-anonim');
select is((select count(*)::int from public.reports_staff where target_id = '00000000-0000-0000-0000-00000000bb01' and snapshot ->> 'caption' = 'post anonim uji'), 1, 'moderator tetap melihat isi postingan anonim lewat snapshot (tanpa identitas)');
reset role;

-- admin: juga tidak boleh membaca langsung; hanya lewat admin_reveal_author
select pg_temp.as_user('00000000-0000-0000-0000-000000000b04');
select is((select count(*)::int from public.posts where id = '00000000-0000-0000-0000-00000000bb01'), 0, 'ADMIN tidak membaca post anonim lewat tabel (harus lewat admin_reveal_author)');
select is((select count(*)::int from public.comments where id = '00000000-0000-0000-0000-00000000cc01'), 0, 'ADMIN tidak membaca komentar OP anonim lewat tabel');
select is((select count(*)::int from public.reports_staff where target_id = '00000000-0000-0000-0000-00000000bb01' and target_user_id is not null), 0, 'ADMIN tidak melihat target_user_id post anonim di reports_staff');
select lives_ok($$select public.admin_reveal_author('00000000-0000-0000-0000-00000000bb01')$$, 'admin membuka identitas lewat RPC');
reset role;
select is((select count(*)::int from public.audit_logs where action like '%reveal%'), 1, 'pembukaan identitas tercatat di audit log');
reset role;

-- =========================== 2. Kolom yang tidak boleh diubah klien ===========================
select pg_temp.as_user('00000000-0000-0000-0000-000000000b01');
select throws_ok($$update public.posts set is_anonymous = false where id = '00000000-0000-0000-0000-00000000bb01'$$, '42501', null, 'tidak bisa membuka anonimitas postingan sendiri lewat update');
select throws_ok($$update public.posts set author_id = '00000000-0000-0000-0000-000000000b02' where id = '00000000-0000-0000-0000-00000000bb01'$$, '42501', null, 'tidak bisa memindahkan kepemilikan postingan');
select throws_ok($$update public.posts set score = 999 where id = '00000000-0000-0000-0000-00000000bb02'$$, '428C9', null, 'tidak bisa mengubah skor sendiri (kolom turunan)');
select throws_ok($$update public.posts set hard_delete_at = now() + interval '10 years' where id = '00000000-0000-0000-0000-00000000bb02'$$, '42501', null, 'tidak bisa memperpanjang masa simpan lewat hard_delete_at');
select throws_ok($$update public.profiles set role = 'admin' where id = auth.uid()$$, '42501', null, 'tidak bisa menjadikan diri admin');
select throws_ok($$update public.profiles set status = 'active', strike_count = 0 where id = auth.uid()$$, '42501', null, 'tidak bisa mereset status / strike');
select throws_ok($$update public.profiles set suspended_until = null where id = auth.uid()$$, '42501', null, 'tidak bisa mengakhiri suspend sendiri');
select throws_ok($$update public.profiles set last_login_at = now() where id = auth.uid()$$, '42501', null, 'tidak bisa mengubah last_login_at langsung');
select throws_ok($$update public.comments set upvotes = 500 where id = '00000000-0000-0000-0000-00000000cc01'$$, '42501', null, 'tidak bisa mengubah upvotes komentar');
select throws_ok($$insert into public.posts (author_id, caption) values (auth.uid(), 'lewat jalur belakang')$$, '42501', null, 'tidak bisa insert posts langsung (harus create_post)');
select throws_ok($$insert into public.notifications (user_id, type) values (auth.uid(), 'moderation')$$, '42501', null, 'tidak bisa membuat notifikasi sendiri');
select throws_ok($$insert into public.audit_logs (action) values ('palsu')$$, '42501', null, 'tidak bisa menulis audit log');
select throws_ok($$insert into public.user_strikes (user_id, action) values (auth.uid(), 'warn')$$, '42501', null, 'tidak bisa menulis strike');
select throws_ok($$select public.moderate_action('00000000-0000-0000-0000-00000000dd01', 'ban', 'x')$$, '42501', 'forbidden', 'pengguna biasa tidak bisa memanggil moderate_action');
select throws_ok($$select public.staff_act('post', '00000000-0000-0000-0000-00000000bb02', 'delete', 'x')$$, '42501', 'forbidden', 'pengguna biasa tidak bisa memanggil staff_act');
select throws_ok($$select public.decide_appeal('00000000-0000-0000-0000-00000000dd01', true, 'x')$$, '42501', 'admin_only', 'pengguna biasa tidak bisa memutuskan banding');
select throws_ok($$select public.admin_restore_user('00000000-0000-0000-0000-000000000b02', 'x')$$, '42501', 'admin_only', 'pengguna biasa tidak bisa memulihkan akun');
reset role;

-- =========================== 3. Data milik orang lain ===========================
select pg_temp.as_user('00000000-0000-0000-0000-000000000b02');
select is((select count(*)::int from public.profiles where id <> auth.uid()), 0, 'tabel profiles hanya menampilkan baris sendiri (email dll tertutup)');
select is((select count(*)::int from public.notifications where user_id <> auth.uid()), 0, 'tidak bisa membaca notifikasi orang lain');
select is((select count(*)::int from public.device_tokens where user_id <> auth.uid()), 0, 'tidak bisa membaca token perangkat orang lain');
select is((select count(*)::int from public.audit_logs), 0, 'pengguna biasa tidak melihat audit log');
select is((select count(*)::int from public.reports_staff), 0, 'pengguna biasa tidak melihat reports_staff');
select is((select count(*)::int from public.posts where id = '00000000-0000-0000-0000-00000000bb02'), 0, 'postingan orang lain tidak terlihat lewat tabel');
delete from public.posts where id = '00000000-0000-0000-0000-00000000bb02';
reset role;
select is((select count(*)::int from public.posts where id = '00000000-0000-0000-0000-00000000bb02'), 1, 'delete postingan orang lain tidak berefek');

-- vote atas nama orang lain
select pg_temp.as_user('00000000-0000-0000-0000-000000000b02');
select throws_ok($$insert into public.post_votes (post_id, user_id, value) values ('00000000-0000-0000-0000-00000000bb02', '00000000-0000-0000-0000-000000000b05', 1)$$, '42501', null, 'tidak bisa memberi vote atas nama orang lain');
select throws_ok($$insert into public.saved_posts (post_id, user_id) values ('00000000-0000-0000-0000-00000000bb02', '00000000-0000-0000-0000-000000000b05')$$, '42501', null, 'tidak bisa menyimpan postingan atas nama orang lain');
select throws_ok($$insert into public.blocks (blocker_id, blocked_id) values ('00000000-0000-0000-0000-000000000b05', '00000000-0000-0000-0000-000000000b01')$$, '42501', null, 'tidak bisa memblokir atas nama orang lain');
reset role;

-- =========================== 4. Chat orang lain ===========================
select pg_temp.as_user('00000000-0000-0000-0000-000000000b01');
select lives_ok($$select public.start_dm('00000000-0000-0000-0000-000000000b02')$$, 'DM b01 -> b02 dimulai');
reset role;
select pg_temp.as_user('00000000-0000-0000-0000-000000000b05');
select is((select count(*)::int from public.conversations), 0, 'orang ketiga tidak melihat percakapan DM orang lain');
select is((select count(*)::int from public.messages), 0, 'orang ketiga tidak melihat pesan DM orang lain');
reset role;
select pg_temp.as_user('00000000-0000-0000-0000-000000000b05');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
    values ((select id from public.conversations limit 1), auth.uid(), 'text', 'menyusup')$$, '42501', null, 'orang ketiga tidak bisa menulis ke DM orang lain (tak ada percakapan terlihat)');
select throws_ok($$insert into public.messages (dm_conversation_id, sender_id, type, body)
    values ('00000000-0000-0000-0000-00000000dd99', '00000000-0000-0000-0000-000000000b01', 'text', 'menyamar')$$, '42501', null, 'tidak bisa mengirim pesan atas nama orang lain');
reset role;

-- =========================== 5. Anon (tanpa login) ===========================
select ok(not has_table_privilege('anon', 'public.posts_public', 'select'), 'anon tidak bisa membaca posts_public');
select ok(not has_function_privilege('anon', 'public.create_post(text, smallint[], jsonb, boolean, int, jsonb)', 'execute'), 'anon tidak bisa memanggil create_post');

select * from finish();
rollback;
