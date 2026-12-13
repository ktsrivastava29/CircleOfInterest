# Supabase migrations

Apply in filename order. Each file is append-only once released; add a new
numbered file for every schema change.

| File | What it does |
| --- | --- |
| `0001_init.sql` | profiles, events, rsvps, messages, notifications, triggers, RLS, `cancel_event` |

Apply with the Supabase CLI (`supabase db push`) or paste each file into the
SQL editor in order.
| `0002_realtime_and_tighter_rls.sql` | realtime publication for chat and notifications; visibility-based RLS helpers (`can_see_event`, `is_attendee`) |
| `0003_invites_edits_and_alerts.sql` | private-event invite codes (`event_invites`, `join_by_code`); capacity guard on edit; attendee alerts on event changes |
