-- Rate limit for the parse-trip-search edge function: 10 searches per user per minute.
-- NOT APPLIED to any project yet. Review, then run it in the Supabase SQL editor.

create table if not exists public.trip_search_usage (
  user_id uuid primary key references auth.users (id) on delete cascade,
  window_start timestamptz not null default now(),
  used int not null default 0
);

-- No policies: only the function below may touch the table.
alter table public.trip_search_usage enable row level security;
revoke all on public.trip_search_usage from anon, authenticated;

create or replace function public.take_trip_search_slot()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_used int;
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  -- One statement, so parallel requests cannot both take the last slot.
  insert into public.trip_search_usage as u (user_id, window_start, used)
  values (auth.uid(), now(), 1)
  on conflict (user_id) do update
    set used = case when u.window_start < now() - interval '1 minute' then 1 else u.used + 1 end,
        window_start = case when u.window_start < now() - interval '1 minute' then now() else u.window_start end
  returning used into v_used;

  return v_used <= 10;
end;
$$;

revoke all on function public.take_trip_search_slot() from public, anon;
grant execute on function public.take_trip_search_slot() to authenticated;
