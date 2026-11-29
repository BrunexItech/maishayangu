-- Habits & Lifestyle module (§18): the habits/habit_logs tables from
-- 0003_productivity.sql are reused as-is. This migration only adds what
-- that module didn't yet have: an editable/archivable habit lifecycle,
-- habit history is already covered by habit_logs (no new table needed),
-- and a real ordered-step routines model (the original `routines` table
-- was a bare name + flat habit_ids array with no step ordering, duration,
-- schedule or lifecycle — unused by any route up to this point).

alter table habits add column updated_at timestamptz not null default now();

-- Routines: redesigned to hold ordered steps (a step is either a reference
-- to an existing habit or a free-standing custom step with its own title),
-- a schedule, an optional start time, and its own active/archived lifecycle
-- — the same shape §10/§11 of the spec describes. habit_ids is dropped: it
-- was never read by any route, and steps (jsonb) supersedes it.
alter table routines drop column habit_ids;
alter table routines add column description text;
alter table routines add column steps jsonb not null default '[]';
alter table routines add column schedule_days jsonb not null default '[]';
alter table routines add column start_time text;
alter table routines add column status text not null default 'active' check (status in ('active', 'archived'));
alter table routines add column created_at timestamptz not null default now();
alter table routines add column updated_at timestamptz not null default now();

-- §19 "link habits to goals": the generic goal_links table already exists
-- (0003_productivity.sql) but has no route anywhere — nothing to migrate,
-- routes are added in this module's router.ts change instead.
