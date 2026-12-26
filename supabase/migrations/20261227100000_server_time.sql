create or replace function public.server_time()
returns timestamptz
language sql
set search_path = ''
as $$
  select clock_timestamp();
$$;

revoke all on function public.server_time() from public;
grant execute on function public.server_time() to anon, authenticated;