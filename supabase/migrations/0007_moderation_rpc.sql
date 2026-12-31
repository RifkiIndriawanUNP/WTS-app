-- =============================================================================
-- WTS | 0007_moderation_rpc.sql : staff_act, decide_appeal, admin_restore_user (bab 7, 8.4-8.5)
-- =============================================================================

-- Laporan internal staf (reporter NULL) tidak boleh menghabiskan rate limit 'report' staf.
create or replace function public.trg_report_before_insert() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.reporter_id is not null then perform public.rate_limit('report'); end if;
  -- H7: pelapor pesan wajib anggota chat tempat pesan itu berada (laporan staf internal: reporter NULL, dilewati)
  if new.target_type = 'message' and new.reporter_id is not null then
    if not exists (select 1 from messages where id = new.target_id) then
      raise exception 'target_not_found';
    end if;
    if not exists (select 1 from messages m
                    where m.id = new.target_id
                      and public.is_chat_member(case when m.dm_conversation_id is not null then 'dm' else 'market' end,
                                                coalesce(m.dm_conversation_id, m.market_chat_id))) then
      raise exception 'not_chat_member';
    end if;
  end if;
  new.snapshot := public.build_snapshot(new.target_type, new.target_id);
  if new.snapshot is null then raise exception 'target_not_found'; end if;
  new.target_user_id := case new.target_type
    when 'post'    then (select author_id from posts where id = new.target_id)
    when 'comment' then (select author_id from comments where id = new.target_id)
    when 'product' then (select seller_id from products where id = new.target_id)
    when 'user'    then new.target_id
    when 'message' then (select sender_id from messages where id = new.target_id) end;
  if new.target_user_id = new.reporter_id then raise exception 'cannot_report_self'; end if;
  return new;
end $$;

-- Tindakan staf langsung (satu jalur kode dengan laporan warga, K20)
create or replace function public.staff_act(p_type report_target, p_id uuid, p_action text, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
declare rid uuid;
begin
  if not public.is_staff() then raise exception 'forbidden' using errcode = '42501'; end if;
  if p_type = 'message' then raise exception 'invalid_target'; end if;
  if p_action = 'dismiss' then raise exception 'invalid_action'; end if;
  insert into reports (reporter_id, target_type, target_id, reason, note)
  values (null, p_type, p_id, 'other', 'tindakan staf langsung')
  returning id into rid;
  perform public.moderate_action(rid, p_action, p_note);   -- batas peran, strike, audit log ikut
end $$;

-- Pulihkan akun (suspend/ban). Konten yang disembunyikan karena ban dipulihkan MANUAL oleh admin.
create or replace function public.admin_restore_user(p_user uuid, p_note text default null) returns void
language plpgsql security definer set search_path = public as $$
declare st account_status; v_email text;
begin
  if not public.is_admin() then raise exception 'admin_only' using errcode = '42501'; end if;
  select status into st from profiles where id = p_user;
  if not found then raise exception 'user_not_found'; end if;
  perform set_config('wts.internal', '1', true);
  update profiles set status = 'active', suspended_until = null where id = p_user;
  if st = 'banned' then
    select email into v_email from auth.users where id = p_user;
    delete from banned_emails where email_hash = encode(sha256(convert_to(lower(v_email), 'utf8')), 'hex');
  end if;
  insert into audit_logs (actor_id, action, target_type, target_id, detail)
  values (auth.uid(), 'admin_restore_user', 'user', p_user::text, jsonb_build_object('note', p_note, 'was', st));
end $$;

create or replace function public.decide_appeal(p_appeal uuid, p_accept boolean, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
declare a appeals%rowtype;
begin
  if not public.is_admin() then raise exception 'admin_only' using errcode = '42501'; end if;
  select * into a from appeals where id = p_appeal for update;
  if not found then raise exception 'not_found'; end if;
  if a.status <> 'pending' then raise exception 'invalid_state'; end if;
  update appeals set status = case when p_accept then 'accepted' else 'rejected' end,
         decision_note = p_note, handled_by = auth.uid(), handled_at = now()
   where id = p_appeal;
  if p_accept then perform public.admin_restore_user(a.user_id, p_note); end if;
  perform public.notify(a.user_id, 'appeal_result', jsonb_build_object('appeal_id', a.id, 'accepted', p_accept));
  insert into audit_logs (actor_id, action, target_type, target_id, detail)
  values (auth.uid(), 'decide_appeal', 'user', a.user_id::text,
          jsonb_build_object('appeal_id', a.id, 'accepted', p_accept, 'note', p_note));
end $$;

-- Kebersihan: laporan internal staf lama ikut dihapus (bukti ada di audit_logs)
create or replace function public.job_housekeeping() returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from notifications where created_at < now() - interval '30 days';
  delete from rate_limits   where bucket < now() - interval '2 days';
  update reports set snapshot = null
   where snapshot is not null and handled_at is not null and handled_at < now() - interval '30 days';
  delete from reports
   where reporter_id is null and note = 'tindakan staf langsung'
     and handled_at is not null and handled_at < now() - interval '30 days';
  delete from audit_logs where created_at < now() - interval '1 year';
end $$;

revoke all on function public.trg_report_before_insert() from public, anon, authenticated;
revoke all on function public.job_housekeeping() from public, anon, authenticated;
grant execute on function
  public.staff_act(report_target, uuid, text, text),
  public.admin_restore_user(uuid, text),
  public.decide_appeal(uuid, boolean, text)
  to authenticated;

-- ---------- PERAN STAF ----------
-- Admin menaikkan peran orang lain (hanya naik: user -> moderator/admin, moderator -> admin).
create or replace function public.admin_set_role(p_user uuid, p_role user_role)
returns void language plpgsql security definer set search_path = public as $$
declare t profiles%rowtype;
begin
  if not public.is_admin() then raise exception 'admin_only' using errcode = '42501'; end if;
  if p_user = auth.uid() then raise exception 'own_content' using errcode = '42501'; end if;
  if p_role is null or p_role not in ('moderator','admin') then raise exception 'invalid_action'; end if;
  select * into t from profiles where id = p_user for update;
  if not found then raise exception 'user_not_found'; end if;
  if t.status <> 'active' or t.role = 'admin' or t.role = p_role then raise exception 'invalid_state'; end if;
  perform set_config('wts.internal', '1', true);
  update profiles set role = p_role where id = p_user;
  insert into audit_logs (actor_id, action, target_type, target_id, detail)
  values (auth.uid(), 'admin_set_role', 'user', p_user::text, jsonb_build_object('from', t.role, 'to', p_role));
end $$;

-- ---------- HUBUNGI ADMIN ----------
create or replace function public.send_admin_message(p_topic text, p_body text, p_device_info text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare mid uuid;
begin
  if auth.uid() is null then raise exception 'forbidden' using errcode = '42501'; end if;
  perform public.require_active_user();
  perform public.rate_limit('admin_message');
  insert into admin_messages (user_id, topic, body, device_info)
  values (auth.uid(), p_topic, btrim(p_body), nullif(btrim(p_device_info), ''))
  returning id into mid;
  return mid;
end $$;

create or replace function public.handle_admin_message(p_id uuid, p_done boolean default true)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'admin_only' using errcode = '42501'; end if;
  update admin_messages
     set handled_at = case when p_done then now() end,
         handled_by = case when p_done then auth.uid() end
   where id = p_id;
  if not found then raise exception 'not_found'; end if;
end $$;

revoke all on function public.admin_set_role(uuid, user_role),
  public.send_admin_message(text, text, text), public.handle_admin_message(uuid, boolean) from public, anon;
grant execute on function public.admin_set_role(uuid, user_role),
  public.send_admin_message(text, text, text), public.handle_admin_message(uuid, boolean) to authenticated;
