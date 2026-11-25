-- §12.3 report exports — audit only. Report CONTENT is computed entirely
-- client-side from data the app already fetched (same pattern the finance
-- reports screen already used before this migration); this table exists
-- only to record that an export happened, when, and what it covered —
-- "exports only happen on user action" (§12.3 acceptance criteria) is
-- auditable, not just asserted.
-- FORCE is required alongside ENABLE — see migrations/0000_app_role.sql.

create table report_exports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  report_type text not null,
  format text not null check (format in ('csv', 'pdf')),
  data_categories text[] not null default '{}',
  requested_at timestamptz not null default now()
);

alter table report_exports enable row level security;
alter table report_exports force row level security;

create policy report_exports_isolation on report_exports
  using (user_id = current_setting('app.current_user_id', true)::uuid);
