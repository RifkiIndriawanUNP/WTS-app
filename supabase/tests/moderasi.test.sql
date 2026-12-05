-- =============================================================================
-- WTS | tests/moderasi.test.sql (pgTAP) : H6 (moderasi per target), H7 (laporan pesan), batas peran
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

-- c1 penulis | c2,c3,c4 pelapor | c5 admin | c6 moderator
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000c1', 'c1@nusaputra.ac.id'), ('00000000-0000-0000-0000-0000000000c2', 'c2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-0000000000c3', 'c3@nusaputra.ac.id'), ('00000000-0000-0000-0000-0000000000c4', 'c4@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-0000000000c5', 'c5@nusaputra.ac.id'), ('00000000-0000-0000-0000-0000000000c6', 'c6@nusaputra.ac.id');
insert into public.profiles (id, username, role) values
  ('00000000-0000-0000-0000-0000000000c1', 'penulis_c1', 'user'),  ('00000000-0000-0000-0000-0000000000c2', 'pelapor_c2', 'user'),
  ('00000000-0000-0000-0000-0000000000c3', 'pelapor_c3', 'user'),  ('00000000-0000-0000-0000-0000000000c4', 'pelapor_c4', 'user'),
  ('00000000-0000-0000-0000-0000000000c5', 'admin_c5', 'admin'),   ('00000000-0000-0000-0000-0000000000c6', 'mod_c6', 'moderator');

insert into public.posts (id, author_id, caption) values
  ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000c1', 'post dilaporkan 3 orang'),
  ('00000000-0000-0000-0000-0000000000e2', '00000000-0000-0000-0000-0000000000c1', 'post yang akan di-dismiss');

-- 3 laporan pada tiap post (reporter berbeda) -> auto-hide
insert into public.reports (id, reporter_id, target_type, target_id, reason) values
  ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c2', 'post', '00000000-0000-0000-0000-0000000000e1', 'spam'),
  ('00000000-0000-0000-0000-0000000000d2', '00000000-0000-0000-0000-0000000000c3', 'post', '00000000-0000-0000-0000-0000000000e1', 'spam'),
  ('00000000-0000-0000-0000-0000000000d3', '00000000-0000-0000-0000-0000000000c4', 'post', '00000000-0000-0000-0000-0000000000e1', 'spam'),
  ('00000000-0000-0000-0000-0000000000d4', '00000000-0000-0000-0000-0000000000c2', 'post', '00000000-0000-0000-0000-0000000000e2', 'spam'),
  ('00000000-0000-0000-0000-0000000000d5', '00000000-0000-0000-0000-0000000000c3', 'post', '00000000-0000-0000-0000-0000000000e2', 'spam'),
  ('00000000-0000-0000-0000-0000000000d6', '00000000-0000-0000-0000-0000000000c4', 'post', '00000000-0000-0000-0000-0000000000e2', 'spam');

select is((select status::text from public.posts where id = '00000000-0000-0000-0000-0000000000e1'), 'hidden',
          'auto-hide setelah 3 laporan');

-- ---- batas peran: moderator tidak boleh ban ----
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c6');
select throws_ok($$select public.moderate_action('00000000-0000-0000-0000-0000000000d1', 'ban', 'x')$$,
                 'admin_only', 'moderator tidak boleh ban');

-- ---- H6: satu keputusan menutup semua laporan pada target yang sama, strike hanya sekali ----
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c5');
select lives_ok($$select public.moderate_action('00000000-0000-0000-0000-0000000000d1', 'warn', 'pelanggaran')$$,
                'admin memproses 1 laporan');
select throws_ok($$select public.moderate_action('00000000-0000-0000-0000-0000000000d2', 'warn', 'lagi')$$,
                 'report_not_pending', 'H6: laporan lain pada target yang sama sudah selesai');

reset role; select set_config('request.jwt.claims', '{}', true);
select is((select count(*)::int from public.reports where target_id = '00000000-0000-0000-0000-0000000000e1' and status = 'resolved'),
          3, 'H6: ketiga laporan resolved sekaligus');
select is((select count(*)::int from public.reports where target_id = '00000000-0000-0000-0000-0000000000e1' and status = 'pending'),
          0, 'H6: tidak ada laporan pending tersisa');
select is((select strike_count::int from public.profiles where id = '00000000-0000-0000-0000-0000000000c1'), 1,
          'H6: strike_count hanya +1');
select is((select count(*)::int from public.user_strikes where user_id = '00000000-0000-0000-0000-0000000000c1'), 1,
          'H6: hanya satu baris user_strikes');
select is((select count(*)::int from public.audit_logs where action = 'moderate:warn'), 1, 'H6: satu entri audit log');

-- ---- dismiss: konten dipulihkan, semua laporan rejected, tanpa strike tambahan ----
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c5');
select lives_ok($$select public.moderate_action('00000000-0000-0000-0000-0000000000d4', 'dismiss')$$, 'admin dismiss');
reset role; select set_config('request.jwt.claims', '{}', true);
select is((select status::text from public.posts where id = '00000000-0000-0000-0000-0000000000e2'), 'active',
          'dismiss memulihkan post yang di-hide otomatis');
select is((select count(*)::int from public.reports where target_id = '00000000-0000-0000-0000-0000000000e2' and status = 'rejected'),
          3, 'dismiss menutup ketiga laporan');
select is((select strike_count::int from public.profiles where id = '00000000-0000-0000-0000-0000000000c1'), 1,
          'dismiss tidak menambah strike');

-- ---- H7: laporan pesan wajib dari anggota chat ----
insert into public.conversations (id, user_a, user_b, requester_id, status) values
  ('00000000-0000-0000-0000-0000000000f0', '00000000-0000-0000-0000-0000000000c1',
   '00000000-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000c1', 'accepted');
insert into public.messages (id, dm_conversation_id, sender_id, type, body) values
  ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000f0',
   '00000000-0000-0000-0000-0000000000c1', 'text', 'pesan kasar');

select pg_temp.as_user('00000000-0000-0000-0000-0000000000c3');   -- bukan anggota chat
select throws_ok($$insert into public.reports (reporter_id, target_type, target_id, reason)
                   values ('00000000-0000-0000-0000-0000000000c3', 'message', '00000000-0000-0000-0000-0000000000f1', 'harassment')$$,
                 'not_chat_member', 'H7: non-anggota tidak bisa melaporkan pesan chat orang lain');

reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c2');   -- anggota chat
select throws_ok($$insert into public.reports (reporter_id, target_type, target_id, reason)
                   values ('00000000-0000-0000-0000-0000000000c2', 'message', '00000000-0000-0000-0000-0000000000ff', 'harassment')$$,
                 'target_not_found', 'H7: pesan yang tidak ada ditolak');
select lives_ok($$insert into public.reports (reporter_id, target_type, target_id, reason)
                  values ('00000000-0000-0000-0000-0000000000c2', 'message', '00000000-0000-0000-0000-0000000000f1', 'harassment')$$,
                'H7: anggota chat boleh melaporkan pesan');

reset role; select set_config('request.jwt.claims', '{}', true);
select is((select target_user_id from public.reports where reporter_id = '00000000-0000-0000-0000-0000000000c2' and target_type = 'message'),
          '00000000-0000-0000-0000-0000000000c1'::uuid, 'target_user_id laporan pesan = pengirim pesan');

select * from finish();
rollback;
