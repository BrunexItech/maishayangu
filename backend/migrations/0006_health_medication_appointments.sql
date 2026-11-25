-- Medication and appointments — spec §7.2, §7.3. FORCE is required
-- alongside ENABLE — see migrations/0000_app_role.sql.

create table medications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  name text not null, -- free text; an optional curated search list is a client-side concern, not a schema one
  dose_instructions text,
  schedule_json jsonb not null default '{}', -- e.g. {"times": ["08:00", "20:00"], "frequency": "daily"}
  start_date date,
  end_date date,
  notes text,
  status text not null default 'active' check (status in ('active', 'paused', 'archived')),
  created_at timestamptz not null default now()
);

create table medication_events (
  id uuid primary key default gen_random_uuid(),
  medication_id uuid not null references medications(id) on delete cascade,
  scheduled_at timestamptz not null,
  status text not null default 'not_recorded' check (status in ('taken', 'skipped', 'snoozed', 'not_recorded')),
  recorded_at timestamptz
);
create index medication_events_med_idx on medication_events(medication_id, scheduled_at desc);

create table appointments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  title text not null,
  provider text,
  facility text,
  scheduled_at timestamptz not null,
  status text not null default 'upcoming' check (status in ('upcoming', 'completed', 'cancelled')),
  preparation_notes text,
  post_visit_notes text,
  created_at timestamptz not null default now()
);

alter table medications enable row level security;
alter table medications force row level security;
alter table medication_events enable row level security;
alter table medication_events force row level security;
alter table appointments enable row level security;
alter table appointments force row level security;

create policy medications_isolation on medications
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy medication_events_isolation on medication_events
  using (medication_id in (select id from medications where user_id = current_setting('app.current_user_id', true)::uuid));
create policy appointments_isolation on appointments
  using (user_id = current_setting('app.current_user_id', true)::uuid);
