do $$
begin
  if not exists (
    select 1 from information_schema.columns
     where table_schema = 'public' and table_name = 'emergencies' and column_name = 'case_no'
  ) then
    alter table public.emergencies add column case_no bigint;

    -- Number existing rows from oldest to newest.
    update public.emergencies e
       set case_no = n.num
      from (select id, 1000 + row_number() over (order by created_at, id) as num
              from public.emergencies) n
     where e.id = n.id;

    alter table public.emergencies alter column case_no set not null;
    alter table public.emergencies alter column case_no add generated always as identity;
    perform setval(
      pg_get_serial_sequence('public.emergencies', 'case_no'),
      greatest((select max(case_no) from public.emergencies), 1000));
    alter table public.emergencies add constraint emergencies_case_no_key unique (case_no);
  end if;
end;
$$;

notify pgrst, 'reload schema';