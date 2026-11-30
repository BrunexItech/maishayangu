-- Planner & Productivity module — extends the basic tasks/calendar_events
-- tables from 0003_productivity.sql with checklists, richer status/priority,
-- recurrence, time blocks, daily plans and weekly reviews.

alter table tasks drop constraint tasks_status_check;
update tasks set status = 'pending' where status = 'open';
alter table tasks add constraint tasks_status_check
  check (status in ('pending', 'in_progress', 'completed', 'deferred', 'cancelled'));
alter table tasks alter column status set default 'pending';

alter table tasks drop constraint if exists tasks_priority_check;
alter table tasks add constraint tasks_priority_check
  check (priority in ('low', 'normal', 'high', 'urgent'));

alter table tasks add column start_at timestamptz;
alter table tasks add column estimated_duration_minutes int;
alter table tasks add column actual_duration_minutes int;
alter table tasks add column notes text;
-- §13: "a limited set of important tasks for the day" — a date, not a
-- boolean, so a task can be today's priority without a separate join record
-- (spec: "do not duplicate the original task record").
alter table tasks add column priority_date date;
alter table tasks add column archived boolean not null default false;
alter table tasks add column updated_at timestamptz not null default now();
-- §9 recurrence: kept directly on tasks rather than wiring the existing but
-- unused generic `recurring_rules` table, since no other module actually
-- uses that table yet and a direct self-reference makes "edit this/future/
-- all occurrences" a simple query instead of an extra join.
alter table tasks add column recurrence_frequency jsonb;
alter table tasks add column recurrence_end_date date;
alter table tasks add column recurrence_parent_id uuid references tasks(id) on delete set null;

create table task_checklist_items (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references tasks(id) on delete cascade,
  title text not null,
  completed boolean not null default false,
  position int not null default 0,
  created_at timestamptz not null default now(),
  completed_at timestamptz
);

-- §12 Events & Appointments — extends the existing (previously unused)
-- calendar_events table rather than creating a parallel one.
alter table calendar_events add column description text;
alter table calendar_events add column all_day boolean not null default false;
alter table calendar_events add column location text;
alter table calendar_events add column category text;
alter table calendar_events add column notes text;
alter table calendar_events add column recurrence_frequency jsonb;
alter table calendar_events add column recurrence_end_date date;
alter table calendar_events add column recurrence_parent_id uuid references calendar_events(id) on delete set null;
alter table calendar_events add column created_at timestamptz not null default now();
alter table calendar_events add column updated_at timestamptz not null default now();

-- §11 Schedule & Time Blocking.
create table time_blocks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  title text not null,
  date date not null,
  start_time text not null, -- 'HH:MM'
  end_time text not null,
  category text,
  notes text,
  linked_task_id uuid references tasks(id) on delete set null,
  created_at timestamptz not null default now()
);

-- §13 Daily Planning: priorities live on tasks.priority_date; this table is
-- only the day's free-text planning notes.
create table daily_plans (
  user_id uuid not null references users(id) on delete cascade,
  date date not null,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, date)
);

-- §14 Weekly Review.
create table weekly_reviews (
  user_id uuid not null references users(id) on delete cascade,
  week_start date not null, -- the Monday of the reviewed week
  reflection jsonb not null default '{}', -- {promptKey: answer}
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, week_start)
);

alter table task_checklist_items enable row level security;
alter table task_checklist_items force row level security;
alter table time_blocks enable row level security;
alter table time_blocks force row level security;
alter table daily_plans enable row level security;
alter table daily_plans force row level security;
alter table weekly_reviews enable row level security;
alter table weekly_reviews force row level security;

create policy task_checklist_items_isolation on task_checklist_items
  using (task_id in (select id from tasks where user_id = current_setting('app.current_user_id', true)::uuid));
create policy time_blocks_isolation on time_blocks
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy daily_plans_isolation on daily_plans
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy weekly_reviews_isolation on weekly_reviews
  using (user_id = current_setting('app.current_user_id', true)::uuid);
