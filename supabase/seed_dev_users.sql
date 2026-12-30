-- =============================================================================
-- WTS | seed_dev_users.sql  -  AKUN UJI UNTUK DATABASE LOKAL SAJA
-- Dijalankan otomatis oleh `supabase db reset` (lihat config.toml -> [db.seed]).
-- JANGAN dijalankan di Supabase cloud/production.
-- Hasil: dev1..dev4@nusaputra.ac.id   password: Dev12345!   username dev1..dev4
--        dev1 = admin, dev2 = moderator, dev3 & dev4 = user biasa
--        (dev2 moderator dipakai menguji batas peran: moderator tidak boleh ban/suspend_7/suspend_30)
-- Idempoten. Dibungkus DO + EXCEPTION agar kegagalan tidak menggagalkan db reset,
-- tetapi kegagalan dicetak sebagai WARNING (bukan NOTICE) supaya tidak terlewat.
-- =============================================================================
do $$
declare
  n    int;
  uid  uuid;
  em   text;
  rl   public.user_role;
begin
  for n in 1..4 loop
    em  := 'dev' || n || '@nusaputra.ac.id';
    uid := ('00000000-0000-0000-0000-00000000010' || n)::uuid;
    rl  := (case n when 1 then 'admin' when 2 then 'moderator' else 'user' end)::public.user_role;

    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, recovery_token, email_change_token_new, email_change)
    values (
      '00000000-0000-0000-0000-000000000000', uid, 'authenticated', 'authenticated', em,
      extensions.crypt('Dev12345!', extensions.gen_salt('bf')), now(),
      '{"provider":"email","providers":["email"]}', '{"has_password":true}', now(), now(),
      '', '', '', '')
    on conflict (id) do update                              -- kata sandi selalu sesuai daftar
      set encrypted_password = excluded.encrypted_password,
          raw_user_meta_data = excluded.raw_user_meta_data;

    insert into auth.identities (
      id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    values (
      gen_random_uuid(), uid, uid::text,
      jsonb_build_object('sub', uid::text, 'email', em, 'email_verified', true),
      'email', now(), now(), now())
    on conflict do nothing;

    insert into public.profiles (id, username, role)
    values (uid, 'dev' || n, rl)
    on conflict (id) do update set role = excluded.role;   -- peran selalu sesuai daftar di atas
    update public.profiles set is_super_admin = (n = 1) where id = uid;   -- dev1 = super admin (khusus dev lokal)
  end loop;
exception when others then
  raise warning 'seed_dev_users GAGAL (akun uji tidak terbuat): % [%]', sqlerrm, sqlstate;
end $$;
