-- Phase 6A-2 / Migration 4: team details (station, shift, designation) + police type

alter table public.teams add column if not exists station text;
alter table public.teams add column if not exists shift_start time;
alter table public.teams add column if not exists shift_end time;
alter table public.team_members add column if not exists designation text;

-- allow the 'police' team type
do $$
declare c record;
begin
  for c in
    select conname from pg_constraint
    where conrelid = 'public.teams'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%type%'
  loop
    execute format('alter table public.teams drop constraint %I', c.conname);
  end loop;
end $$;

alter table public.teams
  add constraint teams_type_check
  check (type in ('fire', 'medical', 'rescue', 'police'));

-- police teams handle accidents
create or replace function public.team_handles(p_team_type text, p_emergency_type text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select case p_team_type
    when 'fire'    then p_emergency_type = 'fire'
    when 'medical' then p_emergency_type in ('medical', 'accident')
    when 'rescue'  then p_emergency_type in ('accident', 'flood')
    when 'police'  then p_emergency_type = 'accident'
    else false
  end;
$$;
update public.teams set station = '4 Area',      shift_start = '07:00', shift_end = '15:00'
  where id = 'a1111111-1111-4111-8111-111111111111';
update public.teams set station = 'Model Town',  shift_start = '07:00', shift_end = '15:00'
  where id = 'b2222222-2222-4222-8222-222222222222';
update public.teams set station = '22 Area',     shift_start = '15:00', shift_end = '23:00'
  where id = 'c3333333-3333-4333-8333-333333333333';

update public.team_members tm
set designation = d.designation
from (values
  ('member@test.com',  'Driver'),
  ('member2@test.com', 'Paramedic'),
  ('member3@test.com', 'Responder')
) as d (email, designation)
join auth.users u on u.email = d.email
where tm.user_id = u.id;