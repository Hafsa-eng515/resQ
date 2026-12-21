alter table public.emergencies enable row level security;

revoke all on public.emergencies from anon, authenticated;
grant select on public.emergencies to authenticated;
grant insert (type, description, address, location, citizen_id)
  on public.emergencies to authenticated;
grant update (status) on public.emergencies to authenticated;


drop policy if exists "emergencies_select_own_or_dispatcher" on public.emergencies;
create policy "emergencies_select_own_or_dispatcher"
  on public.emergencies for select to authenticated
  using (
    citizen_id = (select auth.uid())
    or public.is_dispatcher()
  );

-- INSERT: only a citizen, and only for themselves.
drop policy if exists "emergencies_insert_citizen" on public.emergencies;
create policy "emergencies_insert_citizen"
  on public.emergencies for insert to authenticated
  with check (
    citizen_id = (select auth.uid())
    and public.current_user_role() = 'citizen'
  );

drop policy if exists "emergencies_update_citizen_cancel" on public.emergencies;
create policy "emergencies_update_citizen_cancel"
  on public.emergencies for update to authenticated
  using (
    citizen_id = (select auth.uid())
    and status not in ('resolved', 'cancelled')
  )
  with check (
    citizen_id = (select auth.uid())
    and status = 'cancelled'
  );

drop policy if exists "emergencies_update_dispatcher" on public.emergencies;
create policy "emergencies_update_dispatcher"
  on public.emergencies for update to authenticated
  using (public.is_dispatcher())
  with check (public.is_dispatcher());