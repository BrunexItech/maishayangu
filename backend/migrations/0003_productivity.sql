-- Productivity schema (Habits/Goals/Planner) — spec §11, §14.4.
-- FORCE is required alongside ENABLE — see migrations/0000_app_role.sql.

create table habits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  name text not null,
  category text,
  description text,
  frequency jsonb not null, -- {type: daily|timesPerWeek|specificDays|everyNDays, ...}
  streaks_enabled boolean not null default true, -- §11.1: "streaks are optional and can be turned off"
  streak_grace_days_per_week int not null default 1,
  status text not null default 'active' check (status in ('active', 'paused', 'archived')),
  created_at timestamptz not null default now()
);

create table habit_logs (
  id uuid primary key default gen_random_uuid(),
  habit_id uuid not null references habits(id) on delete cascade,
  occurred_on date not null,
  status text not null check (status in ('done', 'skipped')),
  recorded_at timestamptz not null default now()
);
create unique index habit_logs_unique on habit_logs(habit_id, occurred_on);

create table routines (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  name text not null,
  habit_ids uuid[] not null default '{}'
);

create table goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  title text not null,
  category text,
  description text,
  target_date date,
  priority text default 'normal',
  status text not null default 'active' check (status in ('active', 'paused', 'completed', 'archived')),
  progress_method text not null default 'userReported' check (progress_method in ('savingsGoal', 'milestones', 'userReported')),
  linked_savings_goal_id uuid references savings_goals(id),
  user_reported_fraction numeric(4,3) default 0,
  created_at timestamptz not null default now()
);

create table goal_milestones (
  id uuid primary key default gen_random_uuid(),
  goal_id uuid not null references goals(id) on delete cascade,
  title text not null,
  weight numeric(6,2) not null default 0,
  completed_at timestamptz
);

create table goal_links (
  id uuid primary key default gen_random_uuid(),
  goal_id uuid not null references goals(id) on delete cascade,
  linked_table text not null, -- 'habits' | 'savings_goals' | 'tasks'
  linked_id uuid not null
);

create table tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  title text not null,
  description text,
  priority text default 'normal',
  due_at timestamptz,
  category text,
  recurring_rule_id uuid references recurring_rules(id),
  is_recurring_instance boolean not null default false,
  status text not null default 'open' check (status in ('open', 'completed', 'cancelled')),
  habit_id uuid references habits(id),
  goal_id uuid references goals(id),
  created_at timestamptz not null default now(),
  completed_at timestamptz
);
create index tasks_recurring_idx on tasks(recurring_rule_id, due_at) where recurring_rule_id is not null;

create table calendar_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  title text not null,
  starts_at timestamptz not null,
  ends_at timestamptz,
  appointment_id uuid -- FK added once appointments table exists (health module)
);

alter table habits enable row level security;
alter table habits force row level security;
alter table habit_logs enable row level security;
alter table habit_logs force row level security;
alter table routines enable row level security;
alter table routines force row level security;
alter table goals enable row level security;
alter table goals force row level security;
alter table goal_milestones enable row level security;
alter table goal_milestones force row level security;
alter table goal_links enable row level security;
alter table goal_links force row level security;
alter table tasks enable row level security;
alter table tasks force row level security;
alter table calendar_events enable row level security;
alter table calendar_events force row level security;

create policy habits_isolation on habits
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy habit_logs_isolation on habit_logs
  using (habit_id in (select id from habits where user_id = current_setting('app.current_user_id', true)::uuid));
create policy routines_isolation on routines
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy goals_isolation on goals
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy goal_milestones_isolation on goal_milestones
  using (goal_id in (select id from goals where user_id = current_setting('app.current_user_id', true)::uuid));
create policy goal_links_isolation on goal_links
  using (goal_id in (select id from goals where user_id = current_setting('app.current_user_id', true)::uuid));
create policy tasks_isolation on tasks
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy calendar_events_isolation on calendar_events
  using (user_id = current_setting('app.current_user_id', true)::uuid);
