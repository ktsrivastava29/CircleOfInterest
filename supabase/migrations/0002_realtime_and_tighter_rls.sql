-- 0002: realtime for live chat and notifications, and stricter read rules.
-- Applied after 0001_init.sql.

-- Live updates: the app subscribes to these tables.
alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.notifications;

-- Helper functions run as the owner (bypass RLS) so policies on events, rsvps
-- and messages can refer to each other without infinite recursion.
create or replace function public.is_attendee(eid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.rsvps r where r.event_id = eid and r.user_id = auth.uid());
$$;

create or replace function public.can_see_event(eid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.events e
    where e.id = eid
      and (e.privacy = 'public' or e.organizer_id = auth.uid() or public.is_attendee(e.id))
  );
$$;

-- Events: public, hosted by you, or you are attending.
drop policy if exists "visible events" on public.events;
create policy "visible events" on public.events
  for select to authenticated using (
    privacy = 'public' or organizer_id = auth.uid() or public.is_attendee(id)
  );

-- Attendee lists follow event visibility (no more "everyone sees everyone").
drop policy if exists "rsvps readable" on public.rsvps;
drop policy if exists "join yourself" on public.rsvps;
create policy "rsvps readable with event" on public.rsvps
  for select to authenticated using (public.can_see_event(event_id));
create policy "join visible events" on public.rsvps
  for insert to authenticated with check (user_id = auth.uid() and public.can_see_event(event_id));

-- Chat: read and write only for people who can see the event.
drop policy if exists "members read chat" on public.messages;
drop policy if exists "members write chat" on public.messages;
create policy "members read chat" on public.messages
  for select to authenticated using (public.can_see_event(event_id));
create policy "members write chat" on public.messages
  for insert to authenticated with check (
    sender_id = auth.uid() and public.can_see_event(event_id)
  );

-- cancel_event is callable by signed-in users only; it checks the host itself.
revoke all on function public.cancel_event(uuid) from public, anon;
grant execute on function public.cancel_event(uuid) to authenticated;
