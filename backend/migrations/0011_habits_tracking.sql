-- §8 "habit tracking type" (simple/numeric/duration) and its target, plus
-- the icon and schedule-time fields §8 also asks for. habit_logs.value
-- holds the numeric/duration reading for a given day (null for simple
-- completion habits) — without this, "6 / 8 glasses" would have nowhere
-- real to come from.

alter table habits add column tracking_type text not null default 'simple' check (tracking_type in ('simple', 'numeric', 'duration'));
alter table habits add column target_value numeric;
alter table habits add column target_unit text;
alter table habits add column icon text;
alter table habits add column schedule_time text; -- 'morning' | 'afternoon' | 'evening' | 'anytime' | 'HH:mm'

alter table habit_logs add column value numeric;
