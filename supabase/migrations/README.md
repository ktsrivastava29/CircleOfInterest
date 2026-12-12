# Supabase migrations

Apply in filename order. Each file is append-only once released; add a new
numbered file for every schema change.

| File | What it does |
| --- | --- |
| `0001_init.sql` | profiles, events, rsvps, messages, notifications, triggers, RLS, `cancel_event` |

Apply with the Supabase CLI (`supabase db push`) or paste each file into the
SQL editor in order.
