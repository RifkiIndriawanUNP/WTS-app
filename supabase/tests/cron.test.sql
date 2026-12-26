-- =============================================================================
-- WTS | tests/cron.test.sql (pgTAP) : tahap 10, job terjadwal
-- Tiap job dipanggil manual setelah waktunya dimajukan. Prasyarat: seed.sql sudah berjalan.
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

-- konteks sistem (seperti pg_cron): guard trigger dilewati
create function pg_temp.as_system() returns void language plpgsql as $$
begin
  reset role;
  perform set_config('wts.internal', '1', true);
end $$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000000d01', 'cr1@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000d02', 'cr2@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000d03', 'cr3@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000d04', 'cr4@nusaputra.ac.id'),
  ('00000000-0000-0000-0000-000000000d05', 'cr5@nusaputra.ac.id');
insert into public.profiles (id, username) values
  ('00000000-0000-0000-0000-000000000d01', 'cron_a'),
  ('00000000-0000-0000-0000-000000000d02', 'cron_b'),
  ('00000000-0000-0000-0000-000000000d03', 'cron_c'),
  ('00000000-0000-0000-0000-000000000d04', 'cron_d'),
  ('00000000-0000-0000-0000-000000000d05', 'cron_e');

insert into storage.objects (bucket_id, name, owner_id) values
  ('product-images', '33333333-3333-3333-3333-333333333333.jpg', '00000000-0000-0000-0000-000000000d01');

-- ---- hak akses: pengguna biasa tidak bisa memicu job ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000d01');
select throws_ok($$select public.job_expire_content()$$, '42501', null, 'klien tidak bisa job_expire_content');
select throws_ok($$select public.job_hard_delete()$$, '42501', null, 'klien tidak bisa job_hard_delete');
select throws_ok($$select public.job_cleanup_chats()$$, '42501', null, 'klien tidak bisa job_cleanup_chats');
select throws_ok($$select public.job_reminders()$$, '42501', null, 'klien tidak bisa job_reminders');
select throws_ok($$select public.job_housekeeping()$$, '42501', null, 'klien tidak bisa job_housekeeping');
select throws_ok($$select public.job_recalc_hot()$$, '42501', null, 'klien tidak bisa job_recalc_hot');
select throws_ok($$select public.invoke_edge('purge_files')$$, '42501', null, 'klien tidak bisa invoke_edge');

-- ---- postingan: kedaluwarsa lalu hapus permanen ----
select lives_ok($$select public.create_post('post untuk uji cron', array[(select id from public.tags where scope = 'timeline' limit 1)]::smallint[])$$, 'postingan dibuat');
select pg_temp.as_system();
select is((select status::text from public.posts where author_id = '00000000-0000-0000-0000-000000000d01'), 'active', 'postingan baru aktif');
update public.posts set expires_at = now() - interval '1 minute' where author_id = '00000000-0000-0000-0000-000000000d01';
select public.job_expire_content();
select is((select status::text from public.posts where author_id = '00000000-0000-0000-0000-000000000d01'), 'expired', 'job_expire_content: postingan lewat masa -> expired');
select is((select count(*)::int from public.posts where author_id = '00000000-0000-0000-0000-000000000d01'), 1, 'sebelum 45 hari: baris masih ada (bisa dipulihkan)');
update public.posts set hard_delete_at = now() - interval '1 minute' where author_id = '00000000-0000-0000-0000-000000000d01';
select public.job_hard_delete();
select is((select count(*)::int from public.posts where author_id = '00000000-0000-0000-0000-000000000d01'), 0, 'job_hard_delete: postingan terhapus permanen');

-- ---- produk: pengingat H-3, tidak dobel, lalu kedaluwarsa ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000d01');
select lives_ok($$select public.create_product('Barang cron', 'Uji', 'sell', 10000, 'new',
    array[(select id from public.tags where scope = 'product' and slug = 'lainnya')]::smallint[],
    '[{"path":"33333333-3333-3333-3333-333333333333.jpg","w":100,"h":100}]'::jsonb)$$, 'produk dibuat');
select pg_temp.as_system();
update public.products set expires_at = now() + interval '2 days' where seller_id = '00000000-0000-0000-0000-000000000d01';
select public.job_reminders();
select is((select count(*)::int from public.notifications where user_id = '00000000-0000-0000-0000-000000000d01' and type = 'product_expiring'), 1, 'job_reminders: penjual diingatkan produk akan berakhir');
select public.job_reminders();
select is((select count(*)::int from public.notifications where user_id = '00000000-0000-0000-0000-000000000d01' and type = 'product_expiring'), 1, 'job_reminders: tidak mengingatkan dua kali');
update public.products set expires_at = now() - interval '1 minute' where seller_id = '00000000-0000-0000-0000-000000000d01';
select public.job_expire_content();
select is((select status::text from public.products where seller_id = '00000000-0000-0000-0000-000000000d01'), 'expired', 'job_expire_content: produk lewat masa -> expired');

-- ---- akun: akhir suspend, peringatan, hapus akun tidak aktif ----
update public.profiles set status = 'suspended', suspended_until = now() - interval '1 minute' where id = '00000000-0000-0000-0000-000000000d02';
update public.profiles set last_login_at = now() - interval '6 months 1 day' where id = '00000000-0000-0000-0000-000000000d03';
update public.profiles set status = 'banned', last_login_at = now() - interval '8 months' where id = '00000000-0000-0000-0000-000000000d04';
select public.job_accounts();
select is((select status::text from public.profiles where id = '00000000-0000-0000-0000-000000000d02'), 'active', 'job_accounts: suspend yang berakhir -> aktif lagi');
select isnt((select inactive_warned_at from public.profiles where id = '00000000-0000-0000-0000-000000000d03'), null, 'job_accounts: akun tak aktif diberi peringatan');
select is((select count(*)::int from public.notifications where user_id = '00000000-0000-0000-0000-000000000d03' and type = 'account_inactive_warning'), 1, 'notifikasi peringatan terkirim');
select is((select count(*)::int from auth.users where id = '00000000-0000-0000-0000-000000000d03'), 1, 'belum dihapus pada hari peringatan');
update public.profiles set inactive_warned_at = now() - interval '8 days' where id = '00000000-0000-0000-0000-000000000d03';
select public.job_accounts();
select is((select count(*)::int from auth.users where id = '00000000-0000-0000-0000-000000000d03'), 0, 'dihapus setelah masa tenggang 7 hari');
select is((select count(*)::int from public.profiles where id = '00000000-0000-0000-0000-000000000d03'), 0, 'profilnya ikut terhapus');
select is((select count(*)::int from auth.users where id = '00000000-0000-0000-0000-000000000d04'), 1, 'akun banned tidak ikut dihapus (jejak pelanggaran)');

-- ---- chat: pesan DM lewat batas retensi ----
select pg_temp.as_user('00000000-0000-0000-0000-000000000d01');
select lives_ok($$select public.start_dm('00000000-0000-0000-0000-000000000d05')$$, 'DM dimulai');
select pg_temp.as_system();
insert into public.messages (dm_conversation_id, sender_id, type, body, delete_at) values
  ((select id from public.conversations limit 1), '00000000-0000-0000-0000-000000000d01', 'text', 'lama', now() - interval '1 minute'),
  ((select id from public.conversations limit 1), '00000000-0000-0000-0000-000000000d01', 'text', 'baru', now() + interval '1 day');
update public.messages set delete_at = now() - interval '1 minute' where body = 'lama';
select public.job_cleanup_chats();
select is((select array_agg(body order by body) from public.messages where dm_conversation_id = (select id from public.conversations limit 1)), array['baru'], 'job_cleanup_chats: pesan lewat 3 hari dihapus, yang baru tetap');

-- ---- housekeeping & skor hot ----
insert into public.notifications (user_id, type, created_at) values
  ('00000000-0000-0000-0000-000000000d01', 'comment', now() - interval '40 days'),
  ('00000000-0000-0000-0000-000000000d01', 'reply', now());
select public.job_housekeeping();
select is((select count(*)::int from public.notifications where user_id = '00000000-0000-0000-0000-000000000d01' and type = 'comment'), 0, 'job_housekeeping: notifikasi > 30 hari dihapus');
select is((select count(*)::int from public.notifications where user_id = '00000000-0000-0000-0000-000000000d01' and type = 'reply'), 1, 'notifikasi baru tetap ada');
select lives_ok($$select public.job_recalc_hot()$$, 'job_recalc_hot berjalan');

select * from finish();
rollback;
