-- Health & wellness schema, Phase 1 scope — spec §7.1, §9, §10 (mood only;
-- journal is Phase 2 and needs client-side encryption, §16.3 #4).
-- FORCE is required alongside ENABLE — see migrations/0000_app_role.sql.

create table health_measurements (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  type text not null check (type in ('bp', 'heart_rate', 'glucose', 'weight', 'height', 'waist', 'temperature', 'spo2', 'symptom', 'note')),
  value_json jsonb not null, -- e.g. {"systolic":120,"diastolic":80} or {"value":5.4}
  unit text,
  context text, -- e.g. glucose: fasting|before_meal|after_meal|random|bedtime; bp: arm/position notes
  source text not null default 'manual',
  -- band/emergency/message are RECOMPUTED on read from modules/health/thresholds.ts,
  -- never stored as a cached verdict — the thresholds are drafts pending
  -- clinician sign-off and may change (docs/product/open_decisions.md #10).
  measured_at timestamptz not null,
  notes text,
  created_at timestamptz not null default now(),
  deleted_at timestamptz -- §7.1: "original recorded value is never altered or hidden" -- edits create a new row; delete is soft so an export taken before deletion stays explainable
);
create index health_measurements_user_idx on health_measurements(user_id, type, measured_at desc);

create table activity_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  type text not null,
  duration_minutes int not null,
  intensity text,
  distance_km numeric(6,2),
  steps int,
  source text not null default 'manual',
  notes text,
  occurred_at timestamptz not null
);

create table hydration_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  amount_ml int not null,
  occurred_at timestamptz not null
);

create table sleep_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  started_at timestamptz not null,
  ended_at timestamptz not null,
  duration_minutes int not null, -- computed by modules/health/domain.ts at write time, stored for fast querying
  wake_date date not null, -- §9.4: sessions crossing midnight attribute to this date
  quality text,
  interruptions int default 0,
  naps_minutes int default 0,
  notes text,
  source text not null default 'manual'
);
create index sleep_logs_user_wake_idx on sleep_logs(user_id, wake_date desc);

create table mood_logs (
  id uuid not null default gen_random_uuid() primary key,
  user_id uuid not null references users(id) on delete cascade,
  scale_value int not null check (scale_value between 1 and 5), -- simple 5-face scale (§10)
  emotion_tags text[] not null default '{}',
  stress_rating int check (stress_rating between 1 and 5),
  energy_rating int check (energy_rating between 1 and 5),
  occurred_at timestamptz not null
);

alter table health_measurements enable row level security;
alter table health_measurements force row level security;
alter table activity_logs enable row level security;
alter table activity_logs force row level security;
alter table hydration_logs enable row level security;
alter table hydration_logs force row level security;
alter table sleep_logs enable row level security;
alter table sleep_logs force row level security;
alter table mood_logs enable row level security;
alter table mood_logs force row level security;

create policy health_measurements_isolation on health_measurements
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy activity_logs_isolation on activity_logs
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy hydration_logs_isolation on hydration_logs
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy sleep_logs_isolation on sleep_logs
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy mood_logs_isolation on mood_logs
  using (user_id = current_setting('app.current_user_id', true)::uuid);
