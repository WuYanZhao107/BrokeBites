-- BrokeBites：菜单、用户补充菜品、点评（打分 + 文字 + 照片）
-- 在 0001–0003 之后运行（0003 邮件通知没跑也可以，本文件会自动跳过通知部分）。

-- ---------------------------------------------------------------------------
-- 菜单：由你在 Excel 里录入，或审核用户补充的菜品后加入
-- ---------------------------------------------------------------------------
create table if not exists public.menu_items (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references public.restaurants (id) on delete cascade,
  name           text not null check (char_length(trim(name)) between 1 and 60),
  price          numeric(6, 2) check (price is null or (price > 0 and price < 200)),
  is_signature   boolean not null default false,
  note           text check (note is null or char_length(note) <= 120),
  sort_order     integer not null default 0,
  created_at     timestamptz not null default now(),
  unique (restaurant_id, name)
);

create index if not exists menu_items_restaurant_idx on public.menu_items (restaurant_id, sort_order);

alter table public.menu_items enable row level security;

drop policy if exists "menu is readable by everyone" on public.menu_items;
create policy "menu is readable by everyone"
  on public.menu_items for select
  to anon, authenticated
  using (true);

-- ---------------------------------------------------------------------------
-- 用户补充的菜品：先待审核
-- ---------------------------------------------------------------------------
create table if not exists public.menu_item_submissions (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references public.restaurants (id) on delete cascade,
  name           text not null check (char_length(trim(name)) between 1 and 60),
  price          numeric(6, 2) not null check (price > 0 and price < 200),
  note           text check (note is null or char_length(note) <= 120),
  contact        text check (contact is null or char_length(contact) <= 120),
  status         text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  menu_item_id   uuid references public.menu_items (id) on delete set null,
  created_at     timestamptz not null default now(),
  reviewed_at    timestamptz
);

alter table public.menu_item_submissions enable row level security;

drop policy if exists "anyone can suggest a dish" on public.menu_item_submissions;
create policy "anyone can suggest a dish"
  on public.menu_item_submissions for insert
  to anon, authenticated
  with check (status = 'pending' and menu_item_id is null and reviewed_at is null);

-- 通过一条菜品补充：select public.approve_menu_item('补充的 id');
create or replace function public.approve_menu_item(p_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  s public.menu_item_submissions%rowtype;
  item_id uuid;
begin
  select * into s from public.menu_item_submissions where id = p_id for update;
  if not found then raise exception '找不到这条菜品补充：%', p_id; end if;
  if s.status <> 'pending' then raise exception '这条已经处理过了（%）', s.status; end if;

  insert into public.menu_items (restaurant_id, name, price, note, sort_order)
  values (s.restaurant_id, trim(s.name), s.price, s.note, 100)
  on conflict (restaurant_id, name) do update
    set price = excluded.price, note = coalesce(excluded.note, public.menu_items.note)
  returning id into item_id;

  update public.menu_item_submissions
  set status = 'approved', menu_item_id = item_id, reviewed_at = now()
  where id = p_id;
  return item_id;
end;
$$;

revoke execute on function public.approve_menu_item(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 点评：直接显示；发现垃圾内容时把 hidden 改成 true 即可隐藏
--   update public.reviews set hidden = true where id = '点评 id';
-- ---------------------------------------------------------------------------
create table if not exists public.reviews (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references public.restaurants (id) on delete cascade,
  rating         smallint not null check (rating between 1 and 5),
  comment        text not null check (char_length(trim(comment)) between 5 and 500),
  nickname       text not null default '匿名穷鬼' check (char_length(trim(nickname)) between 1 and 20),
  -- Storage 里 review-photos 桶的对象路径，最多 3 张
  photo_paths    text[] not null default '{}' check (cardinality(photo_paths) <= 3),
  hidden         boolean not null default false,
  created_at     timestamptz not null default now()
);

create index if not exists reviews_restaurant_idx on public.reviews (restaurant_id, created_at desc);

alter table public.reviews enable row level security;

drop policy if exists "visible reviews are public" on public.reviews;
create policy "visible reviews are public"
  on public.reviews for select
  to anon, authenticated
  using (not hidden);

-- 只能提交可见的新点评，照片路径必须是前端上传到 reviews/ 目录下的图片
drop policy if exists "anyone can post a review" on public.reviews;
create policy "anyone can post a review"
  on public.reviews for insert
  to anon, authenticated
  with check (
    not hidden
    and not exists (
      select 1 from unnest(photo_paths) as p
      where p !~ '^reviews/[0-9a-f-]{36}\.(jpg|png|webp)$'
    )
  );

-- 每家店的平均分和点评数（只统计可见点评）
create or replace view public.restaurant_ratings
with (security_invoker = true) as
  select
    restaurant_id,
    round(avg(rating)::numeric, 1) as avg_rating,
    count(*)::int as review_count
  from public.reviews
  where not hidden
  group by restaurant_id;

grant select on public.restaurant_ratings to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 点评照片：公开读取的存储桶，单张最大 5MB，只收图片
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('review-photos', 'review-photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

drop policy if exists "anyone can upload review photos" on storage.objects;
create policy "anyone can upload review photos"
  on storage.objects for insert
  to anon, authenticated
  with check (bucket_id = 'review-photos' and (storage.foldername(name))[1] = 'reviews');

-- ---------------------------------------------------------------------------
-- 管理员收件箱加上点评和菜品补充
-- ---------------------------------------------------------------------------
create or replace view public.admin_inbox
with (security_invoker = true) as
  select s.id, 'new_restaurant'::text as type, s.created_at, s.status = 'pending' as needs_action,
         s.name || ' · $' || s.price_per_person || ' · ' || s.area as title,
         concat_ws(' | ', s.address, s.deal, s.student_deal, s.opening_hours_text, s.notes) as detail,
         s.contact
  from public.restaurant_submissions s
  union all
  select r.id, 'report:' || r.kind, r.created_at, not r.resolved,
         coalesce(rest.name, '（店铺已删除）'), r.message, r.contact
  from public.reports r
  left join public.restaurants rest on rest.id = r.restaurant_id
  union all
  select f.id, 'feedback:' || f.kind, f.created_at, not f.resolved,
         left(f.message, 60), f.message, f.contact
  from public.feedback f
  union all
  select m.id, 'new_dish', m.created_at, m.status = 'pending',
         coalesce(rest.name, '?') || ' · ' || m.name || ' · $' || m.price, m.note, m.contact
  from public.menu_item_submissions m
  left join public.restaurants rest on rest.id = m.restaurant_id
  union all
  select v.id, 'review', v.created_at, false,
         coalesce(rest.name, '?') || ' · ' || repeat('★', v.rating) || ' · ' || v.nickname,
         v.comment || case when cardinality(v.photo_paths) > 0
                           then ' [' || cardinality(v.photo_paths) || ' 张照片]' else '' end,
         null
  from public.reviews v
  left join public.restaurants rest on rest.id = v.restaurant_id;

revoke all on public.admin_inbox from anon, authenticated;

-- ---------------------------------------------------------------------------
-- 邮件通知：0003 跑过时才加触发器
-- ---------------------------------------------------------------------------
do $$
begin
  if exists (
    select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private' and p.proname = 'notify_admin'
  ) then
    drop trigger if exists notify_admin_on_review on public.reviews;
    create trigger notify_admin_on_review
      after insert on public.reviews
      for each row execute function private.notify_admin();

    drop trigger if exists notify_admin_on_dish on public.menu_item_submissions;
    create trigger notify_admin_on_dish
      after insert on public.menu_item_submissions
      for each row execute function private.notify_admin();
  end if;
end;
$$;
