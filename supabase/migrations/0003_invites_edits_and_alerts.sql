-- 0003: private-event invite codes, joining by code, event edits with alerts.
-- Applied after 0002_realtime_and_tighter_rls.sql.

-- ------------------------------------------------------------ invite codes
-- Private events get a short code. Only the host can read it; members join by
-- entering the code (join_by_code below), which bypasses the visibility rule
-- that would otherwise block joining a private event at all.
create table if not exists public.event_invites (
  event_id uuid primary key references public.events(id) on delete cascade,
  code text not null unique
);

alter table public.event_invites enable row level security;
create policy "host reads invite" on public.event_invites
  for select to authenticated using (
    exists (select 1 from public.events e where e.id = event_id and e.organizer_id = auth.uid())
  );

create or replace function public.new_invite_code()
returns text language sql volatile as $$
  select upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
$$;

create or replace function public.create_invite_for_private_event()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.privacy = 'private' then
    insert into public.event_invites (event_id, code) values (new.id, public.new_invite_code());
  end if;
  return new;
end;
$$;

drop trigger if exists events_invite_on_insert on public.events;
create trigger events_invite_on_insert
  after insert on public.events
  for each row execute function public.create_invite_for_private_event();

-- Backfill for any private events that already exist.
insert into public.event_invites (event_id, code)
select e.id, public.new_invite_code() from public.events e
where e.privacy = 'private'
on conflict (event_id) do nothing;

create or replace function public.join_by_code(p_code text)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  eid uuid;
begin
  if auth.uid() is null then
    raise exception 'Please log in again.';
  end if;
  select i.event_id into eid
  from public.event_invites i
  where i.code = upper(trim(p_code));
  if eid is null then
    raise exception 'That invite code is not valid.';
  end if;
  insert into public.rsvps (event_id, user_id)
  values (eid, auth.uid())
  on conflict (event_id, user_id) do nothing;
  return eid;
end;
$$;

revoke all on function public.join_by_code(text) from public, anon;
grant execute on function public.join_by_code(text) to authenticated;

-- ---------------------------------------------------------- edits + alerts
-- Refuse to shrink capacity below the people already going.
create or replace function public.check_capacity_on_update()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  taken int;
begin
  select count(*) into taken from public.rsvps where event_id = new.id;
  if new.capacity < taken then
    raise exception 'Capacity cannot be below the % people already going.', taken;
  end if;
  return new;
end;
$$;

drop trigger if exists events_capacity_on_update on public.events;
create trigger events_capacity_on_update
  before update on public.events
  for each row execute function public.check_capacity_on_update();

-- Tell attendees when the time, place or details change.
create or replace function public.notify_attendees_on_change()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if (old.title, old.description, old.category, old.starts_at, old.location, old.capacity)
     is distinct from (new.title, new.description, new.category, new.starts_at, new.location, new.capacity) then
    insert into public.notifications (user_id, kind, title, body, event_id)
    select r.user_id, 'updated', 'Event updated', new.title || ' has changed. Check the new details.', new.id
    from public.rsvps r where r.event_id = new.id and r.user_id <> new.organizer_id;
  end if;
  return new;
end;
$$;

drop trigger if exists events_notify_on_update on public.events;
create trigger events_notify_on_update
  after update on public.events
  for each row execute function public.notify_attendees_on_change();
