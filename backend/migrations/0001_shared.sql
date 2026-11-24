-- Shared schema: users, preferences, consent, auth support tables.
-- RLS convention (ADR 0001): every user-owned table enforces
--   user_id = current_setting('app.current_user_id', true)::uuid
-- set per-transaction by core/db.ts withUserTransaction(). This mirrors Postgres RLS
-- the spec expects from Supabase (§13.2) without depending on Supabase's auth schema.

create extension if not exists "pgcrypto";

create table users (
  id uuid primary key default gen_random_uuid(),
  phone text unique,
  email text unique,
  display_name text,
  date_of_birth date not null, -- required at sign-up for the 18+ age gate (§16.3 #1)
  sex text, -- optional; only used to offer the cycle module, never required (§4.1)
  created_at timestamptz not null default now(),
  constraint users_age_gate check (date_of_birth <= (current_date - interval '18 years'))
);

create table user_preferences (
  user_id uuid primary key references users(id) on delete cascade,
  timezone text not null default 'Africa/Nairobi',
  units text not null default 'metric',
  currency text not null default 'KES',
  language text not null default 'en',
  theme text not null default 'system',
  updated_at timestamptz not null default now()
);

create table module_preferences (
  user_id uuid not null references users(id) on delete cascade,
  module_key text not null,
  enabled boolean not null default true,
  discreet_mode boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, module_key)
);

create table consent_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  category text not null,
  version text not null,
  granted_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);
create index consent_records_user_idx on consent_records(user_id, category);

create table notification_preferences (
  user_id uuid not null references users(id) on delete cascade,
  category text not null,
  enabled boolean not null default true,
  quiet_hours_start time not null default '21:00',
  quiet_hours_end time not null default '07:00',
  show_content boolean not null default true,
  primary key (user_id, category)
);

create table audit_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references users(id) on delete set null,
  actor_type text not null, -- 'user' | 'admin' | 'system'
  action text not null,
  resource_type text not null,
  resource_id uuid,
  created_at timestamptz not null default now()
);

create table connected_integrations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  provider text not null,
  scope text not null,
  status text not null default 'disconnected',
  connected_at timestamptz,
  revoked_at timestamptz
);

create table attachments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  owner_table text not null,
  owner_id uuid not null,
  storage_ref text not null,
  mime_type text not null,
  encrypted boolean not null default true,
  created_at timestamptz not null default now()
);

create table subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  plan text not null default 'maisha_plus',
  status text not null default 'inactive',
  started_at timestamptz,
  renews_at timestamptz,
  cancelled_at timestamptz
);

create table payments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  subscription_id uuid references subscriptions(id) on delete set null,
  provider text not null, -- 'daraja' | 'play_billing' | 'app_store_billing'
  provider_receipt text,
  amount_minor bigint not null,
  currency text not null default 'KES',
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

-- Auth support (device-bound sessions, §4.1/§13.2) ------------------------------

create table devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  device_name text,
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  revoked_at timestamptz
);

create table refresh_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  device_id uuid not null references devices(id) on delete cascade,
  token_hash text not null unique,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);
create index refresh_tokens_device_idx on refresh_tokens(device_id);

-- OTP codes are hashed and short-lived; never store or log the plaintext OTP (§6.5 analogue).
create table otp_codes (
  id uuid primary key default gen_random_uuid(),
  phone text not null,
  code_hash text not null,
  expires_at timestamptz not null,
  consumed_at timestamptz,
  attempt_count int not null default 0,
  created_at timestamptz not null default now()
);
create index otp_codes_phone_idx on otp_codes(phone);

-- Row Level Security -------------------------------------------------------------
--
-- Postgres exempts a table's OWNER from RLS by default, even with RLS
-- enabled, unless FORCE ROW LEVEL SECURITY is also set. The application
-- connects as the role that ran these migrations (and therefore owns these
-- tables), so without FORCE here, RLS would silently do nothing for that
-- role — exactly the threat-model T2 scenario. Caught by
-- src/modules/finance/rls.integration.test.ts; never drop the FORCE clause.

alter table user_preferences enable row level security;
alter table user_preferences force row level security;
alter table module_preferences enable row level security;
alter table module_preferences force row level security;
alter table consent_records enable row level security;
alter table consent_records force row level security;
alter table notification_preferences enable row level security;
alter table notification_preferences force row level security;
alter table connected_integrations enable row level security;
alter table connected_integrations force row level security;
alter table attachments enable row level security;
alter table attachments force row level security;
alter table subscriptions enable row level security;
alter table subscriptions force row level security;
alter table payments enable row level security;
alter table payments force row level security;
alter table devices enable row level security;
alter table devices force row level security;
alter table refresh_tokens enable row level security;
alter table refresh_tokens force row level security;

create policy user_preferences_isolation on user_preferences
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy module_preferences_isolation on module_preferences
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy consent_records_isolation on consent_records
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy notification_preferences_isolation on notification_preferences
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy connected_integrations_isolation on connected_integrations
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy attachments_isolation on attachments
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy subscriptions_isolation on subscriptions
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy payments_isolation on payments
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy devices_isolation on devices
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy refresh_tokens_isolation on refresh_tokens
  using (user_id = current_setting('app.current_user_id', true)::uuid);

-- users/otp_codes/audit_events are accessed only through privileged service-role
-- connections (auth issuance, admin audit), never through the per-user RLS path,
-- so RLS is intentionally not enabled on them here.
