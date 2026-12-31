-- =============================================================================
-- WTS | 0006_features.sql : fitur versi final (Analisis_Backend bab 3.4-3.5, 4, 7, 8, 9)
-- Prasyarat: 0005 (nilai enum 'free' sudah committed). Jalankan seed.sql ULANG sesudah ini.
-- =============================================================================

-- ---------- PROFIL ----------
alter table public.profiles
  add column if not exists angkatan    smallint check (angkatan between 2010 and 2099),
  add column if not exists is_official boolean not null default false;   -- diisi admin lewat SQL

grant insert (angkatan) on public.profiles to authenticated;
grant update (angkatan) on public.profiles to authenticated;

create or replace function public.trg_a_profiles_guard() returns trigger
language plpgsql as $$
declare allowed text[] := array['username','prodi_id','bio','avatar_path','banner_path','angkatan','dm_privacy','notif_prefs'];
begin
  if public.is_internal() then return new; end if;
  if (to_jsonb(new) - allowed) is distinct from (to_jsonb(old) - allowed) then
    raise exception 'immutable_columns';
  end if;
  if new.username is distinct from old.username then
    if old.username_changed_at is not null and old.username_changed_at > now() - interval '30 days' then
      raise exception 'username_change_too_soon';
    end if;
    new.username_changed_at := now();
  end if;
  return new;
end $$;

-- ---------- TITIK TEMU ----------
alter table public.meeting_points
  add column if not exists share_location boolean not null default false,
  add column if not exists sort_order     smallint;
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'meeting_points_name_key') then
    alter table public.meeting_points add constraint meeting_points_name_key unique (name);
  end if;
end $$;

-- ---------- PRODUK ----------
alter table public.products drop constraint if exists products_price_check;
alter table public.products
  add constraint products_price_chk
    check ((listing_type = 'free' and price = 0)
        or (listing_type <> 'free' and price > 0 and price <= 100000000)),
  add constraint products_free_chk
    check (listing_type <> 'free' or (rent_unit is null and deposit is null and negotiable = false)),
  add column if not exists usage_note text check (char_length(usage_note) <= 100);
alter table public.products drop column if exists view_count;

grant update (usage_note) on public.products to authenticated;

create index if not exists product_tags_tag_idx on public.product_tags (tag_id);
create index if not exists products_prodi_idx   on public.products (prodi_id);
create index if not exists posts_official_idx   on public.posts (created_at desc) where is_official;

create or replace function public.trg_a_products_guard() returns trigger
language plpgsql as $$
declare ign text[] := array['search','save_count'];   -- save_count diisi trigger
        allowed text[] := array['title','description','price','rent_unit','deposit','condition',
                                'defect_note','usage_note','negotiable','meeting_point_id','prodi_id'];
begin
  if public.is_internal() then return new; end if;
  if (to_jsonb(new) - ign - allowed) is distinct from (to_jsonb(old) - ign - allowed) then
    raise exception 'immutable_columns';
  end if;
  if old.status not in ('available','booked') then raise exception 'not_editable'; end if;
  if old.status = 'booked' and new.price is distinct from old.price then
    raise exception 'price_locked_while_booked';
  end if;
  return new;
end $$;

-- save_count otomatis
create or replace function public.trg_saved_products_count() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    update products set save_count = save_count + 1 where id = new.product_id;
  else
    update products set save_count = greatest(save_count - 1, 0) where id = old.product_id;
  end if;
  return null;
end $$;
drop trigger if exists trg_saved_products_count on public.saved_products;
create trigger trg_saved_products_count after insert or delete on public.saved_products
  for each row execute function public.trg_saved_products_count();

-- ---------- TAWARAN & CHAT ----------
alter table public.offers drop constraint if exists offers_price_check;
alter table public.offers add constraint offers_price_chk check (price >= 0 and price <= 100000000);

alter table public.market_chats
  add column if not exists meet_at       timestamptz,
  add column if not exists meet_place_id smallint references public.meeting_points(id) on delete set null,
  add column if not exists meet_note     text check (char_length(meet_note) <= 200);

-- Jadwal & titik temu ikut dalam tawaran (satu paket: harga + waktu + tempat).
-- Saat tawaran DITERIMA, nilainya disalin ke market_chats.meet_at / meet_place_id.
alter table public.offers
  add column if not exists meet_at       timestamptz,
  add column if not exists meet_place_id smallint references public.meeting_points(id) on delete set null;

-- Validasi jadwal COD (dipakai send_offer, respond_offer, set_meetup).
create or replace function public.check_meetup(p_meet_at timestamptz, p_place smallint) returns void
language plpgsql stable set search_path = public as $$
begin
  if p_meet_at is null or p_meet_at < now() - interval '5 minutes' or p_meet_at > now() + interval '14 days' then
    raise exception 'invalid_meetup_time';
  end if;
  if not exists (select 1 from meeting_points where id = p_place and is_active) then
    raise exception 'invalid_meetup_place';
  end if;
end $$;

-- ---------- BANDING ----------
alter table public.appeals
  add column if not exists decision_note text,
  add column if not exists handled_at    timestamptz;
create unique index if not exists appeals_one_pending on public.appeals (user_id) where status = 'pending';
grant select (decision_note, handled_at) on public.appeals to authenticated;

-- ---------- VIEW ----------
create or replace view public.posts_public with (security_invoker = false) as
select p.id,
       case when p.is_anonymous then null else p.author_id end        as author_id,
       case when p.is_anonymous then null else pr.username end        as author_username,
       case when p.is_anonymous then null else pr.avatar_path end     as author_avatar,
       p.is_anonymous, p.is_official, p.caption, p.status, p.extra,
       p.upvotes, p.downvotes, p.score, p.hot_score, p.comment_count,
       p.expires_at, p.edited_at, p.created_at,
       (p.author_id = auth.uid())                                     as is_mine,
       (select v.value from post_votes v where v.post_id = p.id and v.user_id = auth.uid()) as my_vote,
       exists (select 1 from saved_posts s where s.post_id = p.id and s.user_id = auth.uid()) as is_saved,
       coalesce((select jsonb_agg(jsonb_build_object('id', t.id, 'name', t.name, 'slug', t.slug))
                   from post_tags pt join tags t on t.id = pt.tag_id where pt.post_id = p.id), '[]'::jsonb) as tags,
       coalesce((select jsonb_agg(jsonb_build_object('path', i.path, 'w', i.width, 'h', i.height) order by i.sort_order)
                   from post_images i where i.post_id = p.id), '[]'::jsonb) as images,
       p.search,
       case when p.is_anonymous then null else (select pd.name from prodi pd where pd.id = pr.prodi_id) end as author_prodi,
       coalesce((select array_agg(pt.tag_id) from post_tags pt where pt.post_id = p.id), '{}'::smallint[]) as tag_ids
  from posts p
  join profiles pr on pr.id = p.author_id
 where p.status in ('active','closed') and p.expires_at > now()
   and (select public.is_active_user())
   and not exists (select 1 from blocks b
                    where (b.blocker_id = auth.uid() and b.blocked_id = p.author_id)
                       or (b.blocker_id = p.author_id and b.blocked_id = auth.uid()));

create or replace view public.profiles_public with (security_invoker = false) as
select p.id, p.username, p.avatar_path, p.prodi_id, pd.name as prodi_name, p.bio, p.created_at, p.sold_total,
       (select round(avg(stars)::numeric, 1) from ratings where ratee_id = p.id) as rating_avg,
       (select count(*) from ratings where ratee_id = p.id)                      as rating_count,
       p.banner_path,
       p.angkatan,
       p.is_official,
       case when p.role <> 'user' then p.role::text else null end                as staff_role
  from profiles p
  left join prodi pd on pd.id = p.prodi_id
 where p.status <> 'banned' and (select public.is_active_user());

-- Feed Market (tahap 6). Tanpa kolom tsvector `search` (pencarian teks pakai ilike di klien).
-- Terlihat: tersedia/dipesan yang belum kedaluwarsa + terjual <= 3 hari (sama dgn is_product_visible);
-- penjual juga melihat produknya sendiri yang expired/hidden (untuk perpanjang/hapus).
create or replace view public.products_public with (security_invoker = false) as
select p.id, p.seller_id,
       pr.username as seller_username, pr.avatar_path as seller_avatar,
       (select pd.name from prodi pd where pd.id = pr.prodi_id) as seller_prodi,
       (select round(avg(r.stars)::numeric, 1) from ratings r where r.ratee_id = p.seller_id) as seller_rating_avg,
       (select count(*) from ratings r where r.ratee_id = p.seller_id)                      as seller_rating_count,
       p.title, p.description, p.listing_type, p.price, p.rent_unit, p.deposit, p.condition,
       p.defect_note, p.usage_note, p.negotiable,
       p.meeting_point_id, (select m.name from meeting_points m where m.id = p.meeting_point_id) as meeting_point,
       p.prodi_id, (select pd.name from prodi pd where pd.id = p.prodi_id) as prodi_name,
       p.status, p.sold_at, p.expires_at, p.extension_count, p.save_count, p.created_at,
       (p.seller_id = auth.uid()) as is_mine,
       exists (select 1 from saved_products s where s.product_id = p.id and s.user_id = auth.uid()) as is_saved,
       coalesce((select jsonb_agg(jsonb_build_object('id', t.id, 'name', t.name, 'slug', t.slug) order by t.sort_order)
                   from product_tags pt join tags t on t.id = pt.tag_id where pt.product_id = p.id), '[]'::jsonb) as tags,
       coalesce((select array_agg(pt.tag_id) from product_tags pt where pt.product_id = p.id), '{}'::smallint[]) as tag_ids,
       coalesce((select jsonb_agg(jsonb_build_object('path', i.path, 'w', i.width, 'h', i.height) order by i.sort_order)
                   from product_images i where i.product_id = p.id), '[]'::jsonb) as images
  from products p
  join profiles pr on pr.id = p.seller_id
 where (select public.is_active_user())
   and pr.status <> 'banned'
   and ((p.status in ('available','booked') and p.expires_at > now())
        or (p.status = 'sold' and p.sold_at > now() - interval '3 days')
        or (p.seller_id = auth.uid() and p.status in ('available','booked','sold','expired','hidden')))
   and not exists (select 1 from blocks b
                    where (b.blocker_id = auth.uid() and b.blocked_id = p.seller_id)
                       or (b.blocker_id = p.seller_id and b.blocked_id = auth.uid()));
grant select on public.products_public to authenticated;

-- ---------- FUNGSI ----------
create or replace function public.fmt_rp(n bigint) returns text
language sql immutable as $$
  select case when n = 0 then 'Gratis' else 'Rp' || replace(to_char(n, 'FM999,999,999,999'), ',', '.') end
$$;

-- create_product: tanda tangan baru (+ p_usage_note) -> hapus yang lama agar tidak ada dua overload
drop function if exists public.create_product(text, text, listing_type, bigint, item_condition, smallint[], jsonb,
                                              rent_unit, bigint, text, boolean, smallint, smallint);
create or replace function public.create_product(
  p_title text, p_description text, p_listing_type listing_type, p_price bigint,
  p_condition item_condition, p_tag_ids smallint[], p_images jsonb,
  p_rent_unit rent_unit default null, p_deposit bigint default null, p_defect_note text default null,
  p_negotiable boolean default true, p_meeting_point smallint default null, p_prodi smallint default null,
  p_usage_note text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare pid uuid; v_rent rent_unit := p_rent_unit; v_dep bigint := p_deposit; v_neg boolean := p_negotiable;
begin
  perform public.require_active_user();
  perform public.require_can_post();
  perform public.rate_limit('product');
  if (select count(*) from products where seller_id = auth.uid() and status in ('available','booked')) >= 20 then
    raise exception 'too_many_active_products';
  end if;
  if p_listing_type = 'free' then
    if coalesce(p_price, -1) <> 0 then raise exception 'free_price_must_be_zero'; end if;
    v_rent := null; v_dep := null; v_neg := false;
  elsif coalesce(p_price, 0) <= 0 then
    raise exception 'price_required';
  end if;
  if coalesce(array_length(p_tag_ids, 1), 0) not between 1 and 2 then raise exception 'tags_required'; end if;
  if (select count(*) from tags where id = any(p_tag_ids) and scope = 'product' and is_active)
       <> array_length(p_tag_ids, 1) then raise exception 'invalid_tag'; end if;
  if jsonb_array_length(p_images) not between 1 and 10 then raise exception 'images_required'; end if;
  insert into products (seller_id, title, description, listing_type, price, rent_unit, deposit, condition,
                        defect_note, usage_note, negotiable, meeting_point_id, prodi_id)
  values (auth.uid(), p_title, p_description, p_listing_type, p_price, v_rent, v_dep, p_condition,
          p_defect_note, p_usage_note, v_neg, p_meeting_point, p_prodi)
  returning id into pid;
  insert into product_tags (product_id, tag_id) select pid, unnest(p_tag_ids);
  insert into product_images (product_id, path, width, height, sort_order)
  select pid, e ->> 'path', (e ->> 'w')::int, (e ->> 'h')::int, (ord - 1)::smallint
    from jsonb_array_elements(p_images) with ordinality as t(e, ord);
  return pid;
end $$;

drop function if exists public.send_offer(uuid, bigint);
create or replace function public.send_offer(p_chat uuid, p_price bigint, p_meet_at timestamptz default null, p_place smallint default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare c market_chats%rowtype; uid uuid := auth.uid(); oid uuid; p products%rowtype; other uuid;
begin
  perform public.require_active_user();
  perform public.rate_limit('offer');
  perform set_config('wts.internal', '1', true);
  select * into c from market_chats where id = p_chat for update;
  if not found or uid not in (c.buyer_id, c.seller_id) then raise exception 'forbidden' using errcode = '42501'; end if;
  if c.status <> 'negotiating' then raise exception 'invalid_state'; end if;
  select * into p from products where id = c.product_id;
  if p.status <> 'available' then raise exception 'product_not_available'; end if;
  if p.listing_type = 'free' then            -- "minta barang": hanya pembeli, harga 0
    if uid <> c.buyer_id then raise exception 'only_buyer_can_request_free'; end if;
    if coalesce(p_price, -1) <> 0 then raise exception 'free_price_must_be_zero'; end if;
  elsif coalesce(p_price, 0) <= 0 then
    raise exception 'invalid_price';
  end if;
  if p_meet_at is not null or p_place is not null then
    perform public.check_meetup(p_meet_at, p_place);
  end if;
  update offers set status = 'expired' where market_chat_id = p_chat and status = 'pending' and expires_at <= now();
  if exists (select 1 from offers where market_chat_id = p_chat and status = 'pending') then
    raise exception 'pending_offer_exists';
  end if;
  insert into offers (market_chat_id, from_user, price, meet_at, meet_place_id)
  values (p_chat, uid, p_price, p_meet_at, p_place) returning id into oid;
  insert into messages (market_chat_id, sender_id, type, body, meta)
  values (p_chat, uid, 'offer', public.fmt_rp(p_price),
          jsonb_build_object('offer_id', oid, 'price', p_price, 'meet_at', p_meet_at, 'place_id', p_place));
  other := case when uid = c.buyer_id then c.seller_id else c.buyer_id end;
  perform public.notify(other, 'market_offer', jsonb_build_object('chat_id', p_chat, 'price', p_price));
  return oid;
end $$;

drop function if exists public.respond_offer(uuid, text, bigint);
create or replace function public.respond_offer(p_offer uuid, p_action text, p_counter bigint default null,
                                                p_meet_at timestamptz default null, p_place smallint default null)
returns void language plpgsql security definer set search_path = public as $$
declare o offers%rowtype; c market_chats%rowtype; p products%rowtype; uid uuid := auth.uid(); new_id uuid; other uuid;
        v_meet timestamptz; v_place smallint;
begin
  perform public.require_active_user();
  perform set_config('wts.internal', '1', true);
  select * into o from offers where id = p_offer for update;
  if not found then raise exception 'not_found'; end if;
  select * into c from market_chats where id = o.market_chat_id for update;
  if uid not in (c.buyer_id, c.seller_id) or uid = o.from_user then raise exception 'forbidden' using errcode = '42501'; end if;
  if o.status <> 'pending' or o.expires_at <= now() or c.status <> 'negotiating' then raise exception 'invalid_state'; end if;
  select * into p from products where id = c.product_id for update;   -- serialisasi per produk
  other := o.from_user;

  if p_action = 'accept' then
    if p.status <> 'available' then raise exception 'product_booked'; end if;
    update offers set status = 'accepted', responded_at = now() where id = o.id;
    -- Jadwal dari menu + (atau dari tawaran) ikut berlaku, kecuali waktunya sudah lewat.
    -- Tempat bawaan = titik temu postingan.
    if o.meet_at is not null and o.meet_at > now() - interval '5 minutes' then
      v_meet := o.meet_at;
    elsif c.meet_at is not null and c.meet_at > now() - interval '5 minutes' then
      v_meet := c.meet_at;
    end if;
    v_place := coalesce(o.meet_place_id, c.meet_place_id, p.meeting_point_id);
    update market_chats set status = 'agreed', agreed_price = o.price, delete_at = null,
           meet_at = v_meet, meet_place_id = v_place where id = c.id;
    update products set status = 'booked' where id = p.id;
    insert into messages (market_chat_id, sender_id, type, body, meta)
    values (c.id, null, 'system',
            case when o.price = 0 then 'Permintaan disetujui. ' else 'Harga disepakati ' || public.fmt_rp(o.price) || '. ' end
            || case when v_meet is null then 'Silakan berangkat kapan saja atau jadwalkan lewat menu +.'
                    else 'Tombol Berangkat aktif 3 jam sebelum jadwal.' end,
            jsonb_build_object('event', 'agreed', 'price', o.price, 'meet_at', v_meet, 'place_id', v_place));
    perform public.notify(other, 'market_agreed', jsonb_build_object('chat_id', c.id, 'price', o.price));
  elsif p_action = 'reject' then
    update offers set status = 'rejected', responded_at = now() where id = o.id;
    insert into messages (market_chat_id, sender_id, type, body, meta)
    values (c.id, null, 'system',
            case when o.price = 0 then 'Permintaan ditolak.' else 'Tawaran ' || public.fmt_rp(o.price) || ' ditolak.' end,
            '{"event":"offer_rejected"}');
    perform public.notify(other, 'market_offer_rejected', jsonb_build_object('chat_id', c.id));
  elsif p_action = 'counter' then
    if p.listing_type = 'free' then raise exception 'free_no_counter'; end if;
    if p_counter is null or p_counter <= 0 then raise exception 'invalid_price'; end if;
    if p_meet_at is not null or p_place is not null then
      perform public.check_meetup(p_meet_at, p_place);
    end if;
    update offers set status = 'countered', responded_at = now() where id = o.id;
    insert into offers (market_chat_id, from_user, price, meet_at, meet_place_id)
    values (c.id, uid, p_counter, p_meet_at, p_place) returning id into new_id;
    insert into messages (market_chat_id, sender_id, type, body, meta)
    values (c.id, uid, 'offer', public.fmt_rp(p_counter),
            jsonb_build_object('offer_id', new_id, 'price', p_counter, 'meet_at', p_meet_at, 'place_id', p_place));
    perform public.notify(other, 'market_offer', jsonb_build_object('chat_id', c.id, 'price', p_counter));
  else
    raise exception 'invalid_action';
  end if;
exception when unique_violation then
  raise exception 'product_booked';
end $$;

create or replace function public.mark_sold(p_product uuid, p_chat uuid default null) returns void
language plpgsql security definer set search_path = public as $$
declare p products%rowtype; c market_chats%rowtype; r market_chats%rowtype; uid uuid := auth.uid(); v_free boolean;
begin
  perform public.require_active_user();
  perform set_config('wts.internal', '1', true);
  select * into p from products where id = p_product for update;
  if not found or p.seller_id <> uid then raise exception 'forbidden' using errcode = '42501'; end if;
  if p.status not in ('available','booked') then raise exception 'invalid_state'; end if;
  v_free := p.listing_type = 'free';
  if p_chat is not null then
    select * into c from market_chats where id = p_chat and product_id = p_product for update;
    if not found or c.status not in ('agreed','on_the_way','arrived') then raise exception 'invalid_chat'; end if;
    update market_chats set status = 'sold', sold_at = now(), delete_at = now() + interval '7 days' where id = p_chat;
    insert into messages (market_chat_id, sender_id, type, body, meta)
    values (p_chat, null, 'system',
            case when v_free then 'Barang sudah diberikan. Terima kasih! Chat tetap terbuka 3 hari, lalu ditutup dan dihapus pada hari ke-7.'
                 else 'Barang terjual. Terima kasih! Chat tetap terbuka 3 hari, lalu ditutup dan dihapus pada hari ke-7.' end,
            '{"event":"sold"}');
    perform public.notify(c.buyer_id, 'market_sold', jsonb_build_object('chat_id', p_chat, 'product_id', p_product));
  end if;
  update products set status = 'sold', sold_at = now() where id = p_product;
  update profiles set sold_total = sold_total + 1 where id = uid;
  for r in select * from market_chats
            where product_id = p_product and id is distinct from p_chat
              and status in ('negotiating','agreed','on_the_way','arrived') loop
    update market_chats set status = 'closed', delete_at = now() + interval '3 days' where id = r.id;
    insert into messages (market_chat_id, sender_id, type, body, meta)
    values (r.id, null, 'system',
            case when v_free then 'Barang ini sudah diberikan kepada orang lain.' else 'Produk ini sudah terjual.' end,
            '{"event":"product_sold"}');
    perform public.notify(r.buyer_id, 'product_sold', jsonb_build_object('chat_id', r.id, 'product_id', p_product));
  end loop;
  update offers set status = 'expired' where status = 'pending'
     and market_chat_id in (select id from market_chats where product_id = p_product);
end $$;

-- Jadwal & tempat COD (menu + di chat). Boleh sejak negosiasi. Yang terakhir berlaku; tiap perubahan = pesan sistem.
-- p_meet_at NULL = tanpa jadwal (boleh berangkat kapan saja). p_place NULL = tempat sebelumnya / titik temu postingan.
create or replace function public.set_meetup(p_chat uuid, p_meet_at timestamptz default null, p_place smallint default null, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
declare c market_chats%rowtype; uid uuid := auth.uid(); mp meeting_points%rowtype; other uuid; v_note text := nullif(btrim(p_note), '');
        v_default smallint; v_place smallint;
begin
  perform public.require_active_user();
  perform public.rate_limit('meetup');
  perform set_config('wts.internal', '1', true);
  select * into c from market_chats where id = p_chat for update;
  if not found or uid not in (c.buyer_id, c.seller_id) then raise exception 'forbidden' using errcode = '42501'; end if;
  if c.status not in ('negotiating','agreed','on_the_way','arrived') then raise exception 'invalid_state'; end if;
  if public.is_blocked_between(c.buyer_id, c.seller_id) then raise exception 'blocked'; end if;
  if p_meet_at is not null and (p_meet_at < now() - interval '5 minutes' or p_meet_at > now() + interval '14 days') then
    raise exception 'invalid_meetup_time';
  end if;
  select meeting_point_id into v_default from products where id = c.product_id;
  v_place := coalesce(p_place, c.meet_place_id, v_default);
  if p_place is not null and p_place is distinct from v_default
     and not exists (select 1 from meeting_points where id = p_place and is_active) then
    raise exception 'invalid_meetup_place';
  end if;
  if char_length(coalesce(v_note, '')) > 200 then raise exception 'invalid_meetup_note'; end if;
  select * into mp from meeting_points where id = v_place;
  update market_chats set meet_at = p_meet_at, meet_place_id = v_place, meet_note = v_note where id = p_chat;
  insert into messages (market_chat_id, sender_id, type, body, meta)
  values (p_chat, null, 'system',
          case when p_meet_at is null
               then 'Titik temu COD: ' || coalesce(mp.name, '-') || '. Tanpa jadwal.'
               else 'Jadwal COD: ' || coalesce(mp.name, '-') || ', '
                    || to_char(p_meet_at at time zone 'Asia/Jakarta', 'DD-MM-YYYY HH24:MI') || ' WIB.' end,
          jsonb_build_object('event', 'meetup', 'by', uid, 'meet_at', p_meet_at, 'place_id', v_place,
                             'share_location', coalesce(mp.share_location, false)));
  other := case when uid = c.buyer_id then c.seller_id else c.buyer_id end;
  perform public.notify(other, 'market_meetup', jsonb_build_object('chat_id', p_chat, 'meet_at', p_meet_at));
end $$;

-- Penerima permintaan pesan: abaikan (dan opsional blokir). Percakapan dihapus total; peminta tidak diberi tahu.
create or replace function public.ignore_dm(p_conv uuid, p_block boolean default false) returns void
language plpgsql security definer set search_path = public as $$
declare cv conversations%rowtype; uid uuid := auth.uid();
begin
  perform public.require_active_user();
  select * into cv from conversations where id = p_conv for update;
  if not found or uid not in (cv.user_a, cv.user_b) or cv.requester_id = uid or cv.status <> 'request' then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_block then
    insert into blocks (blocker_id, blocked_id) values (uid, cv.requester_id) on conflict do nothing;
  end if;
  delete from conversations where id = p_conv;   -- cascade pesan; trigger antrean file untuk gambar
end $$;

-- ---------- JOB: file yatim (mingguan) ----------
create or replace function public.job_sweep_orphans() returns void
language plpgsql security definer set search_path = public as $$
begin
  insert into file_delete_queue (bucket, path)
  select o.bucket_id, o.name
    from storage.objects o
   where o.bucket_id in ('post-images','product-images','chat-images','avatars')
     and o.created_at < now() - interval '24 hours'
     and not exists (select 1 from file_delete_queue q where q.bucket = o.bucket_id and q.path = o.name)
     and not case o.bucket_id
       when 'post-images' then exists (select 1 from post_images i
              where i.path = regexp_replace(o.name, '_t(\.(webp|jpg|png))$', '\1'))
       when 'product-images' then exists (select 1 from product_images i
              where i.path = regexp_replace(o.name, '_t(\.(webp|jpg|png))$', '\1'))
       when 'chat-images' then exists (select 1 from messages m where m.meta ->> 'path' = o.name)
       when 'avatars' then exists (select 1 from profiles pr where pr.avatar_path = o.name or pr.banner_path = o.name)
     end
   order by o.created_at
   limit 500;
end $$;
select cron.schedule('wts_sweep_orphans', '0 21 * * 0', 'select public.job_sweep_orphans()');   -- Minggu 04:00 WIB

-- ---------- PUSH: saring di database (hemat Edge Function) ----------
create or replace function public.trg_push_notification() returns trigger
language plpgsql security definer set search_path = public as $$
declare cat text; pref jsonb;
begin
  if not exists (select 1 from device_tokens where user_id = new.user_id) then return null; end if;
  cat := case
    when new.type = 'message' then 'chat'
    when new.type in ('market_new_chat','market_offer','market_offer_rejected','market_agreed','market_progress',
                      'market_sold','market_cancelled','market_meetup','product_sold','product_expiring') then 'cod'
    when new.type in ('comment','reply','post_expiring') then 'post'
    else null end;   -- report_new (staf), moderation, account_inactive_warning, appeal_result: selalu dikirim
  if cat is not null then
    select notif_prefs into pref from profiles where id = new.user_id;
    if coalesce((pref ->> cat)::boolean, true) = false then return null; end if;
  end if;
  perform public.invoke_edge('send_push', jsonb_build_object('notification_id', new.id));
  return null;
end $$;

-- ---------- PUSH: daftar token perangkat ----------
-- Satu token FCM = satu perangkat. Kalau perangkat dipakai ganti akun (tanpa keluar
-- bersih), token lama milik akun sebelumnya dipindahkan ke akun yang sedang masuk.
-- Klien tidak bisa melakukannya sendiri lewat tabel (RLS menolak mengubah baris milik orang lain).
create or replace function public.register_device_token(p_token text, p_platform text default 'android')
returns void language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); t text := btrim(coalesce(p_token, ''));
begin
  if uid is null then raise exception 'forbidden' using errcode = '42501'; end if;
  perform public.require_active_user();
  if length(t) < 20 or length(t) > 4096 then raise exception 'invalid_token' using errcode = 'P0001'; end if;
  if p_platform not in ('android','ios','web') then raise exception 'invalid_token' using errcode = 'P0001'; end if;
  insert into device_tokens (user_id, fcm_token, platform) values (uid, t, p_platform)
  on conflict (fcm_token) do update set user_id = excluded.user_id, platform = excluded.platform, updated_at = now();
end $$;

-- ---------- HAK AKSES (K14: tertutup secara bawaan) ----------
revoke all on function public.job_sweep_orphans() from public, anon, authenticated;
revoke all on function public.trg_push_notification() from public, anon, authenticated;
revoke all on function public.trg_saved_products_count() from public, anon, authenticated;
revoke all on function public.register_device_token(text, text) from public, anon;
grant execute on function
  public.create_product(text, text, listing_type, bigint, item_condition, smallint[], jsonb, rent_unit, bigint, text, boolean, smallint, smallint, text),
  public.set_meetup(uuid, timestamptz, smallint, text),
  public.ignore_dm(uuid, boolean),
  public.send_offer(uuid, bigint, timestamptz, smallint),
  public.respond_offer(uuid, text, bigint, timestamptz, smallint),
  public.register_device_token(text, text)
  to authenticated;
revoke all on function public.check_meetup(timestamptz, smallint) from public, anon, authenticated;
