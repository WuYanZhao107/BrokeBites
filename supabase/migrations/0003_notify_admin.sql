-- BrokeBites：有新推荐 / 纠错 / 反馈时，自动发邮件通知管理员
--
-- 流程：表里插入新行 → 触发器用 pg_net 异步调用 Edge Function `notify-admin`
--       → 函数通过 Resend 发邮件到你的邮箱。
-- 通知失败不会影响用户提交（触发器里吞掉了所有错误）。
--
-- 运行前先在 SQL Editor 里存两个密钥（只需一次）：
--   select vault.create_secret('https://你的项目ID.supabase.co/functions/v1/notify-admin', 'notify_admin_url');
--   select vault.create_secret('一串随机字符，和 Edge Function 的 NOTIFY_SECRET 一致', 'notify_admin_secret');

create extension if not exists pg_net;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create or replace function private.notify_admin()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_url text;
  shared_secret text;
begin
  select decrypted_secret into target_url
  from vault.decrypted_secrets where name = 'notify_admin_url';
  select decrypted_secret into shared_secret
  from vault.decrypted_secrets where name = 'notify_admin_secret';

  -- 还没配置密钥时直接跳过
  if target_url is null or shared_secret is null then
    return new;
  end if;

  perform net.http_post(
    url := target_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-notify-secret', shared_secret
    ),
    body := jsonb_build_object(
      'table', tg_table_name,
      'record', to_jsonb(new)
    ),
    timeout_milliseconds := 5000
  );
  return new;
exception
  when others then
    -- 通知是锦上添花，任何错误都不能挡住用户的提交
    raise warning 'notify_admin failed: %', sqlerrm;
    return new;
end;
$$;

revoke execute on function private.notify_admin() from public, anon, authenticated;

drop trigger if exists notify_admin_on_submission on public.restaurant_submissions;
create trigger notify_admin_on_submission
  after insert on public.restaurant_submissions
  for each row execute function private.notify_admin();

drop trigger if exists notify_admin_on_report on public.reports;
create trigger notify_admin_on_report
  after insert on public.reports
  for each row execute function private.notify_admin();

drop trigger if exists notify_admin_on_feedback on public.feedback;
create trigger notify_admin_on_feedback
  after insert on public.feedback
  for each row execute function private.notify_admin();
