-- CircleOfInterest schema for Supabase (Postgres).
-- Run this once in the Supabase SQL editor for your project, then start the
-- app with --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------- profiles
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null,
  email text,
  bio text not null default '',
  created_at timestamptz not null default now()
);

-- Creates a profile row for every new auth user.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name, email)
  values (new.id, coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)), new.email);
  insert into public.notifications (user_id, kind, title, body)
  values (new.id, 'welcome', 'Welcome to CircleOfInterest',
          'Browse events near your interests or host your own circle.');
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ------------------------------------------------------------------ events
create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  organizer_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(title) between 3 and 120),
  description text not null,
  category text not null,
  starts_at timestamptz not null,
  location text not null,
  privacy text not null check (privacy in ('public', 'private')),
  capacity int not null check (capacity between 1 and 500),
  created_at timestamptz not null default now()
);

create table if not exists public.rsvps (
  event_id uuid not null references public.events(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (event_id, user_id)
);

-- Enforce capacity on the server.
create or replace function public.check_capacity()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  cap int;
  taken int;
begin
  select capacity into cap from public.events where id = new.event_id;
  select count(*) into taken from public.rsvps where event_id = new.event_id;
  if taken >= cap then
    raise exception 'This event is full.';
  end if;
  return new;
end;
$$;

drop trigger if exists rsvp_capacity on public.rsvps;
create trigger rsvp_capacity
  before insert on public.rsvps
  for each row execute function public.check_capacity();

-- Tell the host when someone joins.
create or replace function public.notify_host_rsvp()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  host uuid;
  ev_title text;
  who text;
begin
  select e.organizer_id, e.title into host, ev_title from public.events e where e.id = new.event_id;
  select name into who from public.profiles where id = new.user_id;
  insert into public.notifications (user_id, kind, title, body, event_id)
  values (host, 'rsvp', coalesce(who, 'Someone') || ' is going', ev_title, new.event_id);
  return new;
end;
$$;

drop trigger if exists rsvp_notify_host on public.rsvps;
create trigger rsvp_notify_host
  after insert on public.rsvps
  for each row execute function public.notify_host_rsvp();

-- Host cancels: notifies attendees and deletes the event.
create or replace function public.cancel_event(p_event_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare
  ev record;
begin
  select * into ev from public.events where id = p_event_id;
  if not found then
    raise exception 'This event no longer exists.';
  end if;
  if ev.organizer_id <> auth.uid() then
    raise exception 'Only the host can cancel this event.';
  end if;
  insert into public.notifications (user_id, kind, title, body, event_id)
  select r.user_id, 'cancelled', 'Event cancelled',
         ev.title || ' has been cancelled.', p_event_id
  from public.rsvps r where r.event_id = p_event_id;
  delete from public.events where id = p_event_id;
end;
$$;

-- ---------------------------------------------------------------- messages
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  text text not null check (char_length(text) between 1 and 2000),
  sent_at timestamptz not null default now()
);

-- --------------------------------------------------------- notifications
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null,
  title text not null,
  body text not null,
  event_id uuid,
  created_at timestamptz not null default now(),
  read boolean not null default false
);

-- ------------------------------------------------------------ row security
alter table public.profiles enable row level security;
alter table public.events enable row level security;
alter table public.rsvps enable row level security;
alter table public.messages enable row level security;
alter table public.notifications enable row level security;

create policy "profiles readable" on public.profiles
  for select to authenticated using (true);
create policy "own profile update" on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

create policy "visible events" on public.events
  for select to authenticated using (
    privacy = 'public'
    or organizer_id = auth.uid()
    or exists (select 1 from public.rsvps r where r.event_id = id and r.user_id = auth.uid())
  );
create policy "host creates events" on public.events
  for insert to authenticated with check (organizer_id = auth.uid());
create policy "host edits events" on public.events
  for update to authenticated using (organizer_id = auth.uid()) with check (organizer_id = auth.uid());
create policy "host deletes events" on public.events
  for delete to authenticated using (organizer_id = auth.uid());

create policy "rsvps readable" on public.rsvps
  for select to authenticated using (true);
create policy "join yourself" on public.rsvps
  for insert to authenticated with check (user_id = auth.uid());
create policy "leave yourself" on public.rsvps
  for delete to authenticated using (user_id = auth.uid());

create policy "members read chat" on public.messages
  for select to authenticated using (
    exists (select 1 from public.events e where e.id = event_id)
  );
create policy "members write chat" on public.messages
  for insert to authenticated with check (
    sender_id = auth.uid() and (
      exists (select 1 from public.events e where e.id = event_id and e.organizer_id = auth.uid())
      or exists (select 1 from public.rsvps r where r.event_id = event_id and r.user_id = auth.uid())
    )
  );

create policy "own notifications read" on public.notifications
  for select to authenticated using (user_id = auth.uid());
create policy "own notifications update" on public.notifications
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
