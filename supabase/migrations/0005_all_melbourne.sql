-- BrokeBites：收录范围从 CBD + Carlton 扩大到全墨尔本
-- 在 0004 之后运行（Supabase 控制台 → SQL Editor），可以重复运行。
--
-- 1. 区域不再限定 CBD / Carlton，改成任意 suburb 名字（比如 Box Hill、Maribyrnong）
-- 2. 审核推荐时，如果已有同名店（连锁店的另一家分店），自动在名字后面加上区域

alter table public.restaurants drop constraint if exists restaurants_area_check;
alter table public.restaurants
  add constraint restaurants_area_check check (char_length(trim(area)) between 1 and 40);

alter table public.restaurant_submissions drop constraint if exists restaurant_submissions_area_check;
alter table public.restaurant_submissions
  add constraint restaurant_submissions_area_check check (char_length(trim(area)) between 1 and 40);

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
  new_name text;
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

  -- 连锁店：同名的店已经有了，就叫 "Saizeriya · Maribyrnong"
  new_name := trim(s.name);
  if exists (select 1 from public.restaurants where name = new_name) then
    new_name := left(new_name || ' · ' || trim(s.area), 80);
  end if;
  if exists (select 1 from public.restaurants where name = new_name) then
    raise exception '已经有一家叫 "%" 的店了，可能是重复推荐；确认不是的话先改一下推荐里的店名', new_name;
  end if;

  insert into public.restaurants (
    name, price_per_person, cuisine, area, deal, student_deal,
    opening_hours_text, opening_hours, address, lat, lng, notes, verified_at
  ) values (
    new_name, s.price_per_person, s.cuisine, trim(s.area), s.deal, s.student_deal,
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

revoke execute on function public.approve_submission(uuid, double precision, double precision)
  from public, anon, authenticated;
