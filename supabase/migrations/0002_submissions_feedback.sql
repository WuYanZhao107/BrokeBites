-- BrokeBites：用户推荐新店 + 意见反馈 + 管理员收件箱
-- 在 0001_init.sql 之后运行（Supabase 控制台 → SQL Editor）。

-- ---------------------------------------------------------------------------
-- 用户推荐的新店：先进入待审核状态，你确认后才会出现在地图上
-- ---------------------------------------------------------------------------
create table if not exists public.restaurant_submissions (
  id                  uuid primary key default gen_random_uuid(),
  name                text not null check (char_length(trim(name)) between 1 and 80),
  price_per_person    numeric(6, 2) not null check (price_per_person > 0 and price_per_person < 200),
  cuisine             text not null check (cuisine in (
                        'chinese', 'japanese', 'korean', 'southeast_asian', 'south_asian',
                        'middle_eastern', 'western', 'italian', 'cafe', 'dessert', 'other'
                      )),
  area                text not null check (area in ('CBD', 'Carlton')),
  address             text not null check (char_length(trim(address)) between 3 and 200),
  -- 用户在店里时可以一键带上当前位置；没有的话审核时再补
  lat                 double precision check (lat is null or lat between -38.2 and -37.5),
  lng                 double precision check (lng is null or lng between 144.5 and 145.5),
  deal                text check (deal is null or char_length(deal) <= 200),
  student_deal        text check (student_deal is null or char_length(student_deal) <= 200),
  opening_hours_text  text check (opening_hours_text is null or char_length(opening_hours_text) <= 200),
  -- 表单里用下拉选出来的结构化营业时间，格式同 restaurants.opening_hours
  opening_hours       jsonb,
  notes               text check (notes is null or char_length(notes) <= 500),
  contact             text check (contact is null or char_length(contact) <= 120),
  status              text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  restaurant_id       uuid references public.restaurants (id) on delete set null,
  review_note         text,
  created_at          timestamptz not null default now(),
  reviewed_at         timestamptz
);

create index if not exists restaurant_submissions_status_idx
  on public.restaurant_submissions (status, created_at desc);

alter table public.restaurant_submissions enable row level security;

-- 匿名用户只能提交待审核的推荐，读不到、改不了
drop policy if exists "anyone can submit a restaurant" on public.restaurant_submissions;
create policy "anyone can submit a restaurant"
  on public.restaurant_submissions for insert
  to anon, authenticated
  with check (status = 'pending' and restaurant_id is null and reviewed_at is null);

-- ---------------------------------------------------------------------------
-- 意见反馈（针对整个 App，不针对某家店）
-- ---------------------------------------------------------------------------
create table if not exists public.feedback (
  id          uuid primary key default gen_random_uuid(),
  kind        text not null check (kind in ('idea', 'bug', 'data', 'other')),
  message     text not null check (char_length(trim(message)) between 5 and 1000),
  contact     text check (contact is null or char_length(contact) <= 120),
  -- 屏幕宽度等环境信息，方便排查界面问题
  context     jsonb,
  resolved    boolean not null default false,
  created_at  timestamptz not null default now()
);

create index if not exists feedback_created_idx on public.feedback (created_at desc);

alter table public.feedback enable row level security;

drop policy if exists "anyone can send feedback" on public.feedback;
create policy "anyone can send feedback"
  on public.feedback for insert
  to anon, authenticated
  with check (resolved = false);

-- ---------------------------------------------------------------------------
-- 管理员收件箱：把新店推荐、店铺纠错、意见反馈合在一起，按时间倒序
-- 在 Table Editor 里打开 admin_inbox 即可查看。
-- security_invoker + 收回匿名权限，保证前端读不到（里面有用户邮箱）。
-- ---------------------------------------------------------------------------
create or replace view public.admin_inbox
with (security_invoker = true) as
  select
    s.id,
    'new_restaurant'::text                                       as type,
    s.created_at,
    s.status = 'pending'                                         as needs_action,
    s.name || ' · $' || s.price_per_person || ' · ' || s.area     as title,
    concat_ws(' | ', s.address, s.deal, s.student_deal, s.opening_hours_text, s.notes) as detail,
    s.contact
  from public.restaurant_submissions s
  union all
  select
    r.id,
    'report:' || r.kind,
    r.created_at,
    not r.resolved,
    coalesce(rest.name, '（店铺已删除）'),
    r.message,
    r.contact
  from public.reports r
  left join public.restaurants rest on rest.id = r.restaurant_id
  union all
  select
    f.id,
    'feedback:' || f.kind,
    f.created_at,
    not f.resolved,
    left(f.message, 60),
    f.message,
    f.contact
  from public.feedback f;

revoke all on public.admin_inbox from anon, authenticated;

-- ---------------------------------------------------------------------------
-- 一键通过推荐：把推荐复制到 restaurants 表，并标记为已通过
--
-- 用法（SQL Editor）：
--   select public.approve_submission('推荐的 id');
--   -- 推荐里没有坐标时，补上坐标：
--   select public.approve_submission('推荐的 id', -37.8105, 144.9649);
-- 拒绝：
--   update public.restaurant_submissions
--   set status = 'rejected', reviewed_at = now(), review_note = '重复了'
--   where id = '推荐的 id';
-- ---------------------------------------------------------------------------
create or replace function public.approve_submission(
  p_id  uuid,
  p_lat double precision default null,
  p_lng double precision default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  s public.restaurant_submissions%rowtype;
  new_id uuid;
begin
  select * into s from public.restaurant_submissions where id = p_id for update;
  if not found then
    raise exception '找不到这条推荐：%', p_id;
  end if;
  if s.status <> 'pending' then
    raise exception '这条推荐已经处理过了（%）', s.status;
  end if;
  if coalesce(p_lat, s.lat) is null or coalesce(p_lng, s.lng) is null then
    raise exception '缺少坐标：请在 approve_submission 里传入纬度和经度';
  end if;

  insert into public.restaurants (
    name, price_per_person, cuisine, area, deal, student_deal,
    opening_hours_text, opening_hours, address, lat, lng, notes, verified_at
  ) values (
    trim(s.name), s.price_per_person, s.cuisine, s.area, s.deal, s.student_deal,
    s.opening_hours_text, s.opening_hours, s.address, coalesce(p_lat, s.lat), coalesce(p_lng, s.lng),
    s.notes, current_date
  )
  returning id into new_id;

  update public.restaurant_submissions
  set status = 'approved', restaurant_id = new_id, reviewed_at = now()
  where id = p_id;

  return new_id;
end;
$$;

-- 只有你（控制台 / service role）能调用，前端调用不了
revoke execute on function public.approve_submission(uuid, double precision, double precision)
  from public, anon, authenticated;
