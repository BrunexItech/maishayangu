-- Goals & Personal Growth module — extends the basic goals/milestones tables
-- from 0003_productivity.sql with goal types, numeric tracking, action steps,
-- progress history, reflections and vision boards.

alter table goals add column goal_type text not null default 'custom'
  check (goal_type in ('numeric', 'milestone', 'completion', 'habitLinked', 'custom'));
alter table goals add column starting_value numeric;
alter table goals add column target_value numeric;
alter table goals add column current_value numeric;
alter table goals add column unit text;
alter table goals add column direction text not null default 'increase' check (direction in ('increase', 'decrease'));
alter table goals add column reason text;
alter table goals add column is_private boolean not null default true;
alter table goals add column updated_at timestamptz not null default now();
alter table goals add column completed_at timestamptz;
alter table goals add column archived_at timestamptz;

-- progress_method grows two new calculation methods alongside the existing
-- savingsGoal/milestones/userReported (§25: numeric goals need a real
-- starting/current/target calculation, completion goals are boolean, never
-- a fabricated percentage).
alter table goals drop constraint goals_progress_method_check;
alter table goals add constraint goals_progress_method_check
  check (progress_method in ('savingsGoal', 'milestones', 'userReported', 'numeric', 'completion'));

alter table goal_milestones add column description text;
alter table goal_milestones add column due_date date;
alter table goal_milestones add column status text not null default 'upcoming'
  check (status in ('upcoming', 'in_progress', 'completed'));
alter table goal_milestones add column notes text;
alter table goal_milestones add column position int not null default 0;
alter table goal_milestones add column created_at timestamptz not null default now();
alter table goal_milestones add column updated_at timestamptz not null default now();

create table goal_action_steps (
  id uuid primary key default gen_random_uuid(),
  goal_id uuid not null references goals(id) on delete cascade,
  title text not null,
  description text,
  due_date date,
  priority text not null default 'normal' check (priority in ('low', 'normal', 'high')),
  status text not null default 'pending' check (status in ('pending', 'completed')),
  duration_minutes int,
  notes text,
  position int not null default 0,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- §14: a record of every progress update, distinguishing an incremental
-- change from a replacement value so history is honest, not reconstructed.
create table goal_progress_updates (
  id uuid primary key default gen_random_uuid(),
  goal_id uuid not null references goals(id) on delete cascade,
  value numeric not null,
  change_amount numeric,
  note text,
  occurred_on date not null default current_date,
  created_at timestamptz not null default now()
);

-- §17: the Personal Growth Journal — distinct from the (future) Mind &
-- Emotional Wellness journal; reflections may stand alone or reference a
-- specific goal/milestone.
create table goal_reflections (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  goal_id uuid references goals(id) on delete set null,
  milestone_id uuid references goal_milestones(id) on delete set null,
  title text,
  body text not null,
  tags jsonb not null default '[]',
  occurred_on date not null default current_date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table goal_action_steps enable row level security;
alter table goal_action_steps force row level security;
alter table goal_progress_updates enable row level security;
alter table goal_progress_updates force row level security;
alter table goal_reflections enable row level security;
alter table goal_reflections force row level security;
