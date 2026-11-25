-- AI orchestration schema — spec §12.1, §14.4. FORCE is required alongside
-- ENABLE — see migrations/0000_app_role.sql.
--
-- No LLM provider is wired yet (AI_PROVIDER=none, docs/product/open_decisions.md
-- #6 is an open real-world blocker: no provider contract with zero-retention
-- terms exists). This schema and the permission-broker/tool/audit layers in
-- modules/ai/ are built now so the architecture is real and tested; the
-- "chat" endpoint answers a small set of known intents by calling the same
-- typed tools a real LLM would call, grounded in the user's actual data,
-- rather than fabricating general conversation capability (§16.1 rule 3).

create table ai_conversations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  started_at timestamptz not null default now(),
  retention_policy text not null default 'session_only'
);

create table ai_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references ai_conversations(id) on delete cascade,
  role text not null check (role in ('user', 'assistant')),
  content text not null,
  tool_calls_json jsonb,
  created_at timestamptz not null default now()
);

create table ai_action_proposals (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references ai_conversations(id) on delete cascade,
  proposal_type text not null,
  payload_json jsonb not null,
  status text not null default 'pending' check (status in ('pending', 'confirmed', 'rejected')),
  created_at timestamptz not null default now()
);

-- §12.1: "Audit log: tool calls and data categories accessed, without
-- storing full conversations unless the user's retention setting allows."
-- This table is the audit trail even when ai_messages itself is never
-- populated (e.g. a pure data-request with no stored transcript).
create table ai_tool_audit (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  tool_name text not null,
  data_categories_accessed text[] not null default '{}',
  called_at timestamptz not null default now()
);

alter table ai_conversations enable row level security;
alter table ai_conversations force row level security;
alter table ai_messages enable row level security;
alter table ai_messages force row level security;
alter table ai_action_proposals enable row level security;
alter table ai_action_proposals force row level security;
alter table ai_tool_audit enable row level security;
alter table ai_tool_audit force row level security;

create policy ai_conversations_isolation on ai_conversations
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy ai_messages_isolation on ai_messages
  using (conversation_id in (select id from ai_conversations where user_id = current_setting('app.current_user_id', true)::uuid));
create policy ai_action_proposals_isolation on ai_action_proposals
  using (conversation_id in (select id from ai_conversations where user_id = current_setting('app.current_user_id', true)::uuid));
create policy ai_tool_audit_isolation on ai_tool_audit
  using (user_id = current_setting('app.current_user_id', true)::uuid);
