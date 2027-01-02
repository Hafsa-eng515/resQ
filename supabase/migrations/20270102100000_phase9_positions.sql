create or replace function public.dispatcher_responder_positions()
returns table (
  user_id uuid, full_name text, team_name text, team_type text, is_leader boolean,
  duty_status text, lat double precision, lng double precision, updated_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if not public.is_dispatcher() then raise exception 'NOT_ALLOWED'; end if;

  return query
  select m.user_id,
         coalesce(nullif(trim(p.full_name), ''), 'Responder')::text,
         t.name::text, t.type::text, m.is_leader, m.duty_status::text,
         extensions.st_y(m.current_location::extensions.geometry),
         extensions.st_x(m.current_location::extensions.geometry),
         m.location_updated_at
    from public.team_members m
    join public.teams t on t.id = m.team_id
    left join public.profiles p on p.id = m.user_id
   where m.duty_status in ('on_duty', 'busy')
     and m.current_location is not null
     and m.location_updated_at > now() - interval '10 minutes';
end;
$$;

revoke all on function public.dispatcher_responder_positions() from public, anon;
grant execute on function public.dispatcher_responder_positions() to authenticated;

notify pgrst, 'reload schema';