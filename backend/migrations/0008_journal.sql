-- Journaling — spec §10. "Journal data is end-to-end encrypted client-side;
-- the server never holds plaintext" (§16.3 #4, open_decisions.md #4): this
-- table stores only an opaque ciphertext + nonce the client produced. The
-- server never parses, searches or validates the body text.
-- FORCE is required alongside ENABLE — see migrations/0000_app_role.sql.

create table journal_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  entry_type text not null check (entry_type in ('journal', 'gratitude')),
  prompt_key text, -- identifies a client-rendered localized prompt; null for free entries
  ciphertext text not null,
  nonce text not null,
  occurred_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table journal_entries enable row level security;
alter table journal_entries force row level security;

create policy journal_entries_isolation on journal_entries
  using (user_id = current_setting('app.current_user_id', true)::uuid);
