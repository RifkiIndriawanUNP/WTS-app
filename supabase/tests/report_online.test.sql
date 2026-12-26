-- =============================================================================
-- WTS | tests/report_online.test.sql (pgTAP) : tahap 9
-- Memeriksa tepat query/RPC yang dipakai SupabaseReportRepository di aplikasi:
-- kolom yang boleh dibaca/ditulis tiap peran, kasus komentar anonim, tindakan,
-- banding, audit. Prasyarat: seed.sql sudah berjalan.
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

-- adm admin | mdr moderator | pen penulis | r1, r2, r3 pelapor
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000000c01', 'ro_adm@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000c02', 'ro_mdr@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000c03', 'ro_pen@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000c04', 'ro_r1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000c05', 'ro_r2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000c06', 'ro_r3@nusaputra.ac.id');
insert into public.profiles (id, username, role) values
  ('00000000-0000-0000-0000-000000000c01', 'ro_admin', 'admin'),
  ('00000000-0000-0000-0000-000000000c02', 'ro_mod', 'moderator'),
  ('00000000-0000-0000-0000-000000000c03', 'ro_penulis', 'user'),
  ('00000000-0000-0000-0000-000000000c04', 'ro_lapor1', 'user'),
  ('00000000-0000-0000-0000-000000000c05', 'ro_lapor2', 'user'),
  ('00000000-0000-0000-0000-000000000c06', 'ro_lapor3', 'user');
insert into public.posts (id, author_id, caption, is_anonymous) values
  ('00000000-0000-0000-0000-000000000d01', '00000000-0000-0000-0000-000000000c03', 'postingan anonim bermasalah', true),
  ('00000000-0000-0000-0000-000000000d02', '00000000-0000-0000-0000-000000000c03', 'postingan kedua', false);
insert into public.comments (id, post_id, author_id, body) values
  ('00000000-0000-0000-0000-000000000e01', '00000000-0000-0000-0000-000000000d01', '00000000-0000-0000-0000-000000000c03', 'komentar OP anonim');

-- ---- pelapor ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000c04');
select lives_ok($$insert into public.reports (reporter_id, target_type, target_id, reason, note)
  values ('00000000-0000-0000-0000-000000000c04', 'post', '00000000-0000-0000-0000-000000000d01', 'spam', 'iklan terus')$$,
  'pelapor bisa melapor postingan (kolom yang diizinkan saja)');
select throws_ok($$insert into public.reports (reporter_id, target_type, target_id, reason)
  values ('00000000-0000-0000-0000-000000000c04', 'post', '00000000-0000-0000-0000-000000000d01', 'spam')$$,
  '23505', null, 'laporan ganda ditolak (kode 23505 -> already_reported)');
select throws_ok($$select snapshot from public.reports$$, '42501', null, 'pelapor tidak boleh membaca kolom snapshot');
select is((select count(*) from public.reports_staff), 0::bigint, 'pelapor tidak melihat antrean staf');
reset role;

select pg_temp.as_user('00000000-0000-0000-0000-000000000c03');
select throws_ok($$insert into public.reports (reporter_id, target_type, target_id, reason)
  values ('00000000-0000-0000-0000-000000000c03', 'post', '00000000-0000-0000-0000-000000000d02', 'spam')$$,
  'P0001', null, 'tidak bisa melaporkan konten sendiri');
reset role;

select pg_temp.as_user('00000000-0000-0000-0000-000000000c05');
select lives_ok($$insert into public.reports (reporter_id, target_type, target_id, reason)
  values ('00000000-0000-0000-0000-000000000c05', 'comment', '00000000-0000-0000-0000-000000000e01', 'harassment')$$,
  'pelapor bisa melapor komentar');
select lives_ok($$insert into public.reports (reporter_id, target_type, target_id, reason)
  values ('00000000-0000-0000-0000-000000000c05', 'user', '00000000-0000-0000-0000-000000000c06', 'spam')$$,
  'pelapor bisa melapor akun');
reset role;

-- ---- staf membaca antrean ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000c02');
select is((select count(*) from public.reports_staff where status = 'pending'), 3::bigint, 'moderator melihat 3 laporan menunggu');
select ok((select snapshot is not null and target_user_id is null and not (snapshot ? 'author_id')
             from public.reports_staff where target_type = 'post' and target_id = '00000000-0000-0000-0000-000000000d01'),
          'antrean staf: snapshot tersedia, identitas penulis anonim disamarkan');
select is((select author_username from public.comments_public where id = '00000000-0000-0000-0000-000000000e01'), null,
          'komentar OP anonim: username penulis tetap tersamar untuk moderator');
select is((select count(*) from public.profiles where id in ('00000000-0000-0000-0000-000000000c03','00000000-0000-0000-0000-000000000c04')), 2::bigint,
          'moderator bisa membaca username (id, username) untuk tampilan antrean');
select throws_ok($$select public.admin_reveal_author('00000000-0000-0000-0000-000000000d01')$$, '42501', null, 'moderator tidak bisa membuka identitas anonim');
select is((select count(*) from public.audit_logs), 0::bigint, 'moderator tidak membaca audit log');

-- ---- tindakan ----
select throws_ok($$select public.moderate_action((select id from public.reports where target_type = 'post' limit 1), 'mute_30', 'x')$$,
  'P0001', 'invalid_action', 'durasi bisu di luar 1/3/7 hari ditolak server');
select throws_ok($$select public.moderate_action((select id from public.reports_staff where target_type = 'post' limit 1), 'suspend_7', 'tes')$$,
  '42501', 'admin_only', 'moderator tidak boleh suspend_7');
select lives_ok($$select public.moderate_action((select id from public.reports_staff where target_type = 'post' limit 1), 'hide', 'iklan berulang')$$,
  'moderator bisa menyembunyikan');
select is((select status::text from public.reports_staff where target_type = 'post' limit 1), 'resolved', 'laporan postingan jadi resolved');
select lives_ok($$select public.moderate_action((select id from public.reports_staff where target_type = 'comment' limit 1), 'warn', 'kata kasar')$$,
  'moderator bisa memberi peringatan');
select is((select count(*) from public.user_strikes where user_id = '00000000-0000-0000-0000-000000000c03'), 1::bigint,
          'strike terhitung (dibaca aplikasi sebagai pelanggaran sebelumnya)');
select throws_ok($$select public.moderate_action((select id from public.reports_staff where target_type = 'comment' limit 1), 'hide', 'lagi')$$,
  'P0001', 'report_not_pending', 'laporan yang sudah ditangani tidak bisa ditindak lagi');
reset role;

-- ---- admin: suspend, audit, buka identitas ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000c01');
select lives_ok($$select public.moderate_action((select id from public.reports_staff where target_type = 'user' limit 1), 'suspend_3', 'perilaku buruk')$$,
  'admin bisa suspend akun lewat laporan akun');
select is((select status::text from public.profiles where id = '00000000-0000-0000-0000-000000000c06'), 'suspended', 'akun terlapor ter-suspend');
select is((select public.admin_reveal_author('00000000-0000-0000-0000-000000000d01')), '00000000-0000-0000-0000-000000000c03'::uuid,
          'admin bisa membuka identitas penulis anonim (post)');
select ok((select count(*) from public.audit_logs where action in ('reveal_anonymous_author') ) >= 1, 'pembukaan identitas tercatat di audit');
select ok((select count(*) from public.audit_logs) >= 3, 'admin membaca audit log lengkap');
reset role;

-- ---- banding ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000c06');
select lives_ok($$insert into public.appeals (user_id, message) values ('00000000-0000-0000-0000-000000000c06', 'saya tidak melakukan itu')$$,
  'akun suspend tetap bisa mengajukan banding');
select throws_ok($$insert into public.appeals (user_id, message) values ('00000000-0000-0000-0000-000000000c06', 'banding kedua saya')$$,
  '23505', null, 'banding kedua saat masih menunggu ditolak (-> already_appealed)');
reset role;

select pg_temp.as_user('00000000-0000-0000-0000-000000000c02');
select is((select count(*) from public.appeals where status = 'pending'), 1::bigint, 'moderator melihat daftar banding (kolom yang dipakai aplikasi)');
select throws_ok($$select public.decide_appeal((select id from public.appeals limit 1), true, 'ok')$$, '42501', 'admin_only', 'moderator tidak bisa memutuskan banding');
reset role;

select pg_temp.as_user('00000000-0000-0000-0000-000000000c01');
select lives_ok($$select public.decide_appeal((select id from public.appeals limit 1), true, 'diterima')$$, 'admin menerima banding');
select is((select status from public.appeals limit 1), 'accepted', 'status banding accepted');
select is((select status::text from public.profiles where id = '00000000-0000-0000-0000-000000000c06'), 'active', 'banding diterima: akun aktif lagi');
reset role;
select is((select count(*) from public.notifications where user_id = '00000000-0000-0000-0000-000000000c06' and type = 'appeal_result'), 1::bigint,
          'pengguna menerima notifikasi hasil banding');

select * from finish();
rollback;
