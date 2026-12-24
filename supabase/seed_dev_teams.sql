insert into public.teams (id, name, type, base_location) values
  ('a1111111-1111-4111-8111-111111111111', 'Wah Cantt Fire Station', 'fire',
   'SRID=4326;POINT(72.7511 33.7715)'),
  ('b2222222-2222-4222-8222-222222222222', 'Wah Medical Response', 'medical',
   'SRID=4326;POINT(72.7480 33.7745)'),
  ('c3333333-3333-4333-8333-333333333333', 'Wah Rescue Unit', 'rescue',
   'SRID=4326;POINT(72.7550 33.7660)')
on conflict (id) do nothing;

with m (email, full_name, role, team_name, is_leader) as (
  values
    ('leader@test.com',  'Ali Leader',   'leader', 'Wah Cantt Fire Station', true),
    ('member@test.com',  'Sara Member',  'member', 'Wah Cantt Fire Station', false),
    ('leader2@test.com', 'Bilal Leader', 'leader', 'Wah Medical Response',   true),
    ('member2@test.com', 'Hina Member',  'member', 'Wah Medical Response',   false),
    ('leader3@test.com', 'Omar Leader',  'leader', 'Wah Rescue Unit',        true),
    ('member3@test.com', 'Zara Member',  'member', 'Wah Rescue Unit',        false)
),
u as (
  select au.id, m.full_name, m.role, m.team_name, m.is_leader
  from m join auth.users au on au.email = m.email
),
p as (
  update public.profiles pr
  set role = u.role, full_name = u.full_name
  from u where pr.id = u.id
  returning pr.id
)
insert into public.team_members (user_id, team_id, is_leader, duty_status, current_location)
select u.id, t.id, u.is_leader, 'on_duty', t.base_location
from u join public.teams t on t.name = u.team_name
on conflict (user_id) do update
  set team_id = excluded.team_id,
      is_leader = excluded.is_leader,
      duty_status = excluded.duty_status;

select t.name, t.type, p.full_name, tm.is_leader, tm.duty_status
from public.team_members tm
join public.teams t on t.id = tm.team_id
join public.profiles p on p.id = tm.user_id
order by t.name, tm.is_leader desc;