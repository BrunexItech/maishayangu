-- Notifications, Reminders & Smart Alerts module (§12.4). A central in-app
-- inbox for alerts the app detects on the user's own data — budget
-- thresholds, bills coming due, habit streaks at risk of breaking, overdue
-- tasks — on top of the per-module local reminder scheduling that already
-- exists client-side (NotificationScheduler). Nothing here sends a push
-- notification; this is the server-side record of what was detected so the
-- client has something to list, and so re-detection is idempotent via
-- dedup_key rather than re-alerting every time the client refreshes.

create table notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  category text not null check (category in ('finance', 'habits', 'planner', 'goals', 'system')),
  alert_type text not null,
  title text not null,
  body text not null,
  severity text not null default 'info' check (severity in ('info', 'warning', 'critical')),
  route text,
  -- Stable per-alert-instance key (e.g. 'budget_threshold:<budgetPeriodId>:80')
  -- so re-running detection never creates a duplicate for the same thing.
  dedup_key text not null,
  created_at timestamptz not null default now(),
  read_at timestamptz,
  unique (user_id, dedup_key)
);

create index notifications_user_created_idx on notifications (user_id, created_at desc);

alter table notifications enable row level security;
alter table notifications force row level security;

create policy notifications_isolation on notifications
  using (user_id = current_setting('app.current_user_id', true)::uuid);
