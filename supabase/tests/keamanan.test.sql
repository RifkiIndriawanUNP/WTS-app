-- =============================================================================
-- WTS | tests/keamanan.test.sql (pgTAP) : H1, H2, H3, H4 + celah tambahan T1-T3
-- Konvensi semua berkas tes:
--   * pg_temp.as_user(uuid)  = jadi pengguna login (HARUS dipanggil saat role = postgres)
--   * kembali ke postgres    = "reset role" + bersihkan klaim JWT (agar is_internal() = true lagi)
--   * wts.internal bocor antar-RPC dalam SATU transaksi tes (di produksi tiap request = 1 transaksi),
--     maka as_user() mengosongkannya.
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

-- ---- Data awal ----
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000a1', 'a1@nusaputra.ac.id'),   -- penulis anonim
  ('00000000-0000-0000-0000-0000000000a2', 'a2@nusaputra.ac.id'),   -- pelapor
  ('00000000-0000-0000-0000-0000000000a3', 'a3@nusaputra.ac.id'),   -- pengguna biasa
  ('00000000-0000-0000-0000-0000000000a4', 'a4@nusaputra.ac.id'),   -- admin
  ('00000000-0000-0000-0000-0000000000a5', 'a5@nusaputra.ac.id');   -- belum punya profil
insert into public.profiles (id, username, role) values
  ('00000000-0000-0000-0000-0000000000a1', 'user_a1', 'user'),
  ('00000000-0000-0000-0000-0000000000a2', 'user_a2', 'user'),
  ('00000000-0000-0000-0000-0000000000a3', 'user_a3', 'user'),
  ('00000000-0000-0000-0000-0000000000a4', 'admin_a4', 'admin');
insert into public.posts (id, author_id, is_anonymous, caption) values
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a1', true,  'post anonim rahasia'),
  ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000a2', false, 'post biasa');

-- =========================== H1: fungsi internal ===========================
select is_empty($$
  select f from unnest(array[
    'public.job_expire_content()','public.job_hard_delete()','public.job_cleanup_chats()',
    'public.job_accounts()','public.job_reminders()','public.job_housekeeping()','public.job_recalc_hot()',
    'public.invoke_edge(text, jsonb)','public.trg_push_notification()','public.calc_hot(int, timestamptz)',
    'public.rate_limit(text)','public.notify(uuid, text, jsonb)','public.build_snapshot(report_target, uuid)',
    'public.require_active_user()','public.require_can_post()']) f
   where has_function_privilege('authenticated', f, 'execute') or has_function_privilege('anon', f, 'execute')
$$, 'H1: fungsi internal tidak bisa dieksekusi authenticated/anon');

-- Invarian jangka panjang: HANYA fungsi dalam allowlist yang boleh dieksekusi klien.
-- Menambah RPC baru di 0006/0007 => tambahkan namanya di sini (disengaja, bukan kebetulan).
select is_empty($$
  select p.oid::regprocedure::text
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.prokind = 'f'
     and (has_function_privilege('authenticated', p.oid, 'execute') or has_function_privilege('anon', p.oid, 'execute'))
     and p.proname <> all (array[
       'is_staff','is_admin','is_super_admin','is_muted','is_anon_author','is_active_user','is_internal','is_blocked_between','is_dm_member','is_market_member',
       'is_chat_member','is_post_visible','can_comment','is_comment_visible','is_product_visible','can_send_dm',
       'can_send_market','fmt_rp','ping',
       'touch_last_login','delete_my_account','create_post','delete_comment','create_product','extend_product',
       'delete_product','start_dm','accept_dm','mark_read','open_market_chat','send_offer','respond_offer',
       'set_chat_progress','mark_sold','cancel_market_chat','rate_deal','moderate_action','admin_reveal_author',
       'set_meetup','ignore_dm','register_device_token','staff_act','admin_restore_user','decide_appeal',
       'admin_set_role','send_admin_message','handle_admin_message'])
$$, 'H1: tidak ada fungsi public di luar allowlist yang bisa dieksekusi klien');

select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select throws_ok($$select public.job_accounts()$$, '42501', null, 'H1: pengguna biasa tidak bisa memicu job_accounts()');
select throws_ok($$select public.invoke_edge('send_push')$$, '42501', null, 'H1: pengguna biasa tidak bisa memanggil invoke_edge()');

-- =========================== H2: anonimitas lewat reports ===========================
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a2');
select lives_ok($$insert into public.reports (reporter_id, target_type, target_id, reason)
                  values ('00000000-0000-0000-0000-0000000000a2', 'post', '00000000-0000-0000-0000-0000000000b1', 'spam')$$,
                'pelapor boleh membuat laporan');
select throws_ok($$select target_user_id from public.reports$$, '42501', null, 'H2: pelapor tidak bisa membaca target_user_id');
select throws_ok($$select snapshot from public.reports$$,       '42501', null, 'H2: pelapor tidak bisa membaca snapshot (memuat author_id)');
select is((select count(*)::int from public.reports), 1, 'pelapor tetap melihat laporannya sendiri (kolom aman)');
select is((select count(*)::int from public.reports_staff), 0, 'H2: bukan staf -> reports_staff kosong');
select throws_ok($$select created_by from public.user_strikes$$, '42501', null, 'H2: created_by pada user_strikes tertutup');
select throws_ok($$select handled_by from public.appeals$$,      '42501', null, 'H2: handled_by pada appeals tertutup');

reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a4');
select is((select count(*)::int from public.reports_staff), 1, 'H2: admin melihat laporan lewat reports_staff');
select is((select target_user_id from public.reports_staff limit 1), null,
          'H2: admin TIDAK melihat target_user_id untuk target anonim (lewat admin_reveal_author)');
select is((select report_count::int from public.reports_staff limit 1), 1, 'H2: report_count tersedia untuk staf');

-- =========================== H3: cooldown username ===========================
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select throws_ok($$update public.profiles set username_changed_at = null where id = '00000000-0000-0000-0000-0000000000a3'$$,
                 '42501', null, 'H3: klien tidak bisa mengubah username_changed_at');
select lives_ok($$update public.profiles set username = 'user_a3_baru' where id = '00000000-0000-0000-0000-0000000000a3'$$,
                'ganti username pertama boleh');
select isnt((select username_changed_at from public.profiles where id = '00000000-0000-0000-0000-0000000000a3'), null,
            'trigger mengisi username_changed_at');
select throws_ok($$update public.profiles set username = 'user_a3_lagi' where id = '00000000-0000-0000-0000-0000000000a3'$$,
                 'username_change_too_soon', 'H3: ganti username kedua dalam 30 hari ditolak');

-- =========================== H4: insert profil terbatas ===========================
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a5');
select throws_ok($$insert into public.profiles (id, username, last_login_at)
                   values ('00000000-0000-0000-0000-0000000000a5', 'user_a5', now() + interval '10 years')$$,
                 '42501', null, 'H4: klien tidak bisa mengisi last_login_at');
select throws_ok($$insert into public.profiles (id, username, role)
                   values ('00000000-0000-0000-0000-0000000000a5', 'user_a5', 'admin')$$,
                 '42501', null, 'H4: klien tidak bisa mengisi role saat insert');
select lives_ok($$insert into public.profiles (id, username, bio)
                  values ('00000000-0000-0000-0000-0000000000a5', 'user_a5', 'halo')$$,
                'insert profil dengan kolom normal tetap boleh');

-- =========================== T1-T3: celah tambahan ===========================
reset role; select set_config('request.jwt.claims', '{}', true);
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select throws_ok($$insert into public.comments (post_id, author_id, body, upvotes)
                   values ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000a3', 'x', 999)$$,
                 '42501', null, 'T1: klien tidak bisa mengisi upvotes komentar');
select lives_ok($$insert into public.comments (post_id, author_id, body)
                  values ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000a3', 'komentar sah')$$,
                'T1: komentar normal tetap bisa dikirim');
select throws_ok($$insert into public.reports (reporter_id, target_type, target_id, reason, status)
                   values ('00000000-0000-0000-0000-0000000000a3', 'post', '00000000-0000-0000-0000-0000000000b2', 'spam', 'rejected')$$,
                 '42501', null, 'T2: klien tidak bisa membuat laporan berstatus selesai');
select throws_ok($$insert into public.appeals (user_id, message, status)
                   values ('00000000-0000-0000-0000-0000000000a3', 'banding saya', 'accepted')$$,
                 '42501', null, 'T3: klien tidak bisa membuat banding berstatus accepted');
select lives_ok($$insert into public.appeals (user_id, message)
                  values ('00000000-0000-0000-0000-0000000000a3', 'mohon tinjau ulang')$$,
                'T3: banding normal bisa dibuat');
select throws_ok($$update public.appeals set status = 'accepted' where user_id = '00000000-0000-0000-0000-0000000000a3'$$,
                 '42501', null, 'T3: klien tidak bisa memutuskan banding');

-- =========================== Invarian global ===========================
reset role; select set_config('request.jwt.claims', '{}', true);
select is_empty($$
  select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind in ('r','v')
     and (has_table_privilege('anon', c.oid, 'select,insert,update,delete')
          or has_any_column_privilege('anon', c.oid, 'select,insert,update'))
$$, 'anon tidak punya hak apa pun pada tabel/view public');

select is_empty($$
  select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relname in ('banned_emails','file_delete_queue','rate_limits')
     and (has_table_privilege('authenticated', c.oid, 'select,insert,update,delete')
          or has_any_column_privilege('authenticated', c.oid, 'select,insert,update'))
$$, 'authenticated tidak punya hak pada banned_emails/file_delete_queue/rate_limits');

select is_empty($$
  select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity
$$, 'RLS aktif di semua tabel public');

select * from finish();
rollback;