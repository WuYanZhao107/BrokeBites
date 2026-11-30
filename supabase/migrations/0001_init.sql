-- BrokeBites 初始数据库结构
-- 在 Supabase 控制台 → SQL Editor 里整段粘贴运行即可。

-- ---------------------------------------------------------------------------
-- 店铺
-- ---------------------------------------------------------------------------
create table if not exists public.restaurants (
  id                  uuid primary key default gen_random_uuid(),
  name                text not null check (char_length(trim(name)) between 1 and 80),
  price_per_person    numeric(6, 2) not null check (price_per_person > 0 and price_per_person < 200),
  cuisine             text not null check (cuisine in (
                        'chinese', 'japanese', 'korean', 'southeast_asian', 'south_asian',
                        'middle_eastern', 'western', 'italian', 'cafe', 'dessert', 'other'
                      )),
  area                text not null check (area in ('CBD', 'Carlton')),
  deal                text,
  deal_hours          text,
  student_deal        text,
  -- 给人看的营业时间，比如"周一至周日 11:00–21:00"
  opening_hours_text  text,
  -- 用来计算"营业中"：{"mon": [["11:00", "21:00"]], ..., "sun": []}
  opening_hours       jsonb,
  address             text,
  lat                 double precision not null check (lat between -38.2 and -37.5),
  lng                 double precision not null check (lng between 144.5 and 145.5),
  free_tram_zone      boolean not null default false,
  google_place_id     text,
  verified_at         date,
  notes               text,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

create index if not exists restaurants_price_idx on public.restaurants (price_per_person);
create index if not exists restaurants_area_idx on public.restaurants (area);

-- 修改时自动更新 updated_at
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists restaurants_touch_updated_at on public.restaurants;
create trigger restaurants_touch_updated_at
  before update on public.restaurants
  for each row execute function public.touch_updated_at();

-- 前端（匿名用户）只能读，不能改。录入数据在 Supabase 控制台里做。
alter table public.restaurants enable row level security;

drop policy if exists "restaurants are readable by everyone" on public.restaurants;
create policy "restaurants are readable by everyone"
  on public.restaurants for select
  to anon, authenticated
  using (true);

-- ---------------------------------------------------------------------------
-- 纠错反馈
-- ---------------------------------------------------------------------------
create table if not exists public.reports (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references public.restaurants (id) on delete cascade,
  kind           text not null check (kind in ('price', 'hours', 'deal', 'closed', 'other')),
  message        text not null check (char_length(trim(message)) between 5 and 500),
  contact        text check (contact is null or char_length(contact) <= 120),
  created_at     timestamptz not null default now(),
  resolved       boolean not null default false
);

create index if not exists reports_restaurant_idx on public.reports (restaurant_id);

-- 匿名用户只能提交，不能读取别人的反馈（反馈里可能有邮箱）。
alter table public.reports enable row level security;

drop policy if exists "anyone can submit a report" on public.reports;
create policy "anyone can submit a report"
  on public.reports for insert
  to anon, authenticated
  with check (resolved = false);
