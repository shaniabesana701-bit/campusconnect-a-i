alter table public.class_schedules
  alter column user_id drop not null;

drop policy if exists class_schedules_read_own on public.class_schedules;
create policy class_schedules_read_shared_or_own on public.class_schedules
  for select to authenticated
  using (user_id is null or user_id = auth.uid());

drop policy if exists events_read_authenticated on public.events;
create policy events_read_authenticated on public.events
  for select to authenticated
  using (true);
