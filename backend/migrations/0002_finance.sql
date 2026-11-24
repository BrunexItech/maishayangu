-- Finance schema (Pesa Yangu) — spec §5, §6, §14.4.

create table finance_accounts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  name text not null,
  type text not null check (type in ('cash','bank','mpesa','airtel','savings','sacco','chama','other')),
  opening_balance_minor bigint not null default 0,
  currency text not null default 'KES',
  archived_at timestamptz,
  created_at timestamptz not null default now()
);

create table transaction_categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references users(id) on delete cascade, -- null = system default category
  name text not null,
  kind text not null check (kind in ('income','expense')),
  parent_id uuid references transaction_categories(id),
  is_system_default boolean not null default false
);

create table recurring_rules (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  template jsonb not null,
  frequency text not null,
  next_run_at timestamptz not null,
  last_generated_for_date date
);

create table transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  account_id uuid not null references finance_accounts(id),
  direction text not null check (direction in ('income','expense','transfer','fee')),
  amount_minor bigint not null check (amount_minor >= 0),
  currency text not null default 'KES',
  category_id uuid references transaction_categories(id),
  counterparty text,
  notes text,
  mpesa_code text,
  source text not null default 'manual' check (source in ('manual','paste','statement','api')),
  imported_at timestamptz,
  transfer_pair_id uuid, -- links the two legs of an own-account transfer (§5.4)
  recurring_rule_id uuid references recurring_rules(id),
  is_recurring_instance boolean not null default false,
  occurred_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  version int not null default 1,
  deleted_at timestamptz
);

-- De-duplication key across manual/paste/statement/api capture (§6.2). Partial
-- unique index so multiple NULLs (manual entries without a code) are all allowed.
create unique index transactions_user_mpesa_code_uidx
  on transactions(user_id, mpesa_code) where mpesa_code is not null;

create index transactions_user_occurred_idx on transactions(user_id, occurred_at desc);
create index transactions_recurring_idx on transactions(recurring_rule_id, occurred_at)
  where recurring_rule_id is not null;

create table budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  category_id uuid not null references transaction_categories(id),
  period_type text not null check (period_type in ('weekly','monthly','custom','pay_cycle')),
  amount_minor bigint not null,
  rollover boolean not null default false,
  created_at timestamptz not null default now(),
  archived_at timestamptz
);

create table budget_periods (
  id uuid primary key default gen_random_uuid(),
  budget_id uuid not null references budgets(id) on delete cascade,
  period_start date not null,
  period_end date not null,
  spent_minor_cached bigint not null default 0,
  alert_80_sent boolean not null default false,
  alert_100_sent boolean not null default false
);
create unique index budget_periods_unique on budget_periods(budget_id, period_start);

create table savings_goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  title text not null,
  target_minor bigint not null,
  current_minor_cached bigint not null default 0,
  deadline date,
  source_account_id uuid references finance_accounts(id),
  status text not null default 'active' check (status in ('active','paused','archived','completed')),
  created_at timestamptz not null default now()
);

create table savings_contributions (
  id uuid primary key default gen_random_uuid(),
  savings_goal_id uuid not null references savings_goals(id) on delete cascade,
  amount_minor bigint not null,
  occurred_at timestamptz not null,
  source_transaction_id uuid references transactions(id)
);

create table debts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  name text not null,
  lender_type text not null,
  direction text not null check (direction in ('owed_by_user','owed_to_user')),
  principal_minor bigint not null,
  current_balance_minor bigint not null,
  interest_rate_pct numeric(6,3),
  fee_minor bigint,
  minimum_payment_minor bigint,
  due_date date,
  created_at timestamptz not null default now(),
  archived_at timestamptz
);

create table debt_payments (
  id uuid primary key default gen_random_uuid(),
  debt_id uuid not null references debts(id) on delete cascade,
  amount_minor bigint not null,
  occurred_at timestamptz not null,
  source_transaction_id uuid references transactions(id)
);

create table bills (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  title text not null,
  amount_minor bigint,
  is_variable boolean not null default false,
  due_date date not null,
  recurrence text,
  category_id uuid references transaction_categories(id),
  payment_account_id uuid references finance_accounts(id),
  reminder_offset_minutes int not null default 1440,
  status text not null default 'unpaid' check (status in ('paid','unpaid')),
  created_at timestamptz not null default now()
);

create table financial_reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  bill_id uuid references bills(id) on delete cascade,
  remind_at timestamptz not null,
  sent_at timestamptz
);

create table import_batches (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  source text not null check (source in ('paste','statement')),
  raw_ref text,
  status text not null default 'pending_review',
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);

-- Seed system-default categories (§5.3) — not user-owned, so no RLS needed.
insert into transaction_categories (name, kind, is_system_default) values
  ('Food & groceries (Chakula)', 'expense', true),
  ('Transport (Usafiri)', 'expense', true),
  ('Rent & housing (Kodi)', 'expense', true),
  ('Utilities', 'expense', true),
  ('Airtime & data', 'expense', true),
  ('School & education', 'expense', true),
  ('Health (Afya)', 'expense', true),
  ('Family support', 'expense', true),
  ('Giving', 'expense', true),
  ('Loans & credit', 'expense', true),
  ('Shopping, personal care, entertainment', 'expense', true),
  ('Betting & lottery', 'expense', true),
  ('Business', 'expense', true),
  ('Fees', 'expense', true),
  ('Salary', 'income', true),
  ('Business income', 'income', true),
  ('Freelance', 'income', true),
  ('Casual work (Kibarua)', 'income', true),
  ('Farming', 'income', true),
  ('Gifts & transfers received', 'income', true),
  ('Chama payout', 'income', true);

-- Row Level Security --------------------------------------------------------
-- FORCE is required alongside ENABLE because the connecting role owns these
-- tables — see the comment in migrations/0001_shared.sql. Never drop it.

alter table finance_accounts enable row level security;
alter table finance_accounts force row level security;
alter table transaction_categories enable row level security;
alter table transaction_categories force row level security;
alter table recurring_rules enable row level security;
alter table recurring_rules force row level security;
alter table transactions enable row level security;
alter table transactions force row level security;
alter table budgets enable row level security;
alter table budgets force row level security;
alter table budget_periods enable row level security;
alter table budget_periods force row level security;
alter table savings_goals enable row level security;
alter table savings_goals force row level security;
alter table savings_contributions enable row level security;
alter table savings_contributions force row level security;
alter table debts enable row level security;
alter table debts force row level security;
alter table debt_payments enable row level security;
alter table debt_payments force row level security;
alter table bills enable row level security;
alter table bills force row level security;
alter table financial_reminders enable row level security;
alter table financial_reminders force row level security;
alter table import_batches enable row level security;
alter table import_batches force row level security;

create policy finance_accounts_isolation on finance_accounts
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy transaction_categories_isolation on transaction_categories
  using (user_id is null or user_id = current_setting('app.current_user_id', true)::uuid);
create policy recurring_rules_isolation on recurring_rules
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy transactions_isolation on transactions
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy budgets_isolation on budgets
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy budget_periods_isolation on budget_periods
  using (budget_id in (select id from budgets where user_id = current_setting('app.current_user_id', true)::uuid));
create policy savings_goals_isolation on savings_goals
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy savings_contributions_isolation on savings_contributions
  using (savings_goal_id in (select id from savings_goals where user_id = current_setting('app.current_user_id', true)::uuid));
create policy debts_isolation on debts
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy debt_payments_isolation on debt_payments
  using (debt_id in (select id from debts where user_id = current_setting('app.current_user_id', true)::uuid));
create policy bills_isolation on bills
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy financial_reminders_isolation on financial_reminders
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy import_batches_isolation on import_batches
  using (user_id = current_setting('app.current_user_id', true)::uuid);
