# Data Model / ERD (starting point per §14.4)

All tables: `id UUID PK`, `user_id UUID FK → users.id` (except shared/admin/content tables),
`created_at`, `updated_at` (server-assigned), `version INT`, `deleted_at NULLABLE` — the sync
columns from §14.2. Amounts are `amount_minor BIGINT` + `currency CHAR(3)`. Timestamps UTC;
rendered in the user's local timezone client-side.

## Shared

```
users (id, phone, email, auth_method, created_at, ...)
user_preferences (user_id, timezone, units, currency, language, theme)
module_preferences (user_id, module_key, enabled, discreet_mode)
consent_records (id, user_id, category, version, granted_at, revoked_at)
notification_preferences (user_id, category, enabled, quiet_hours_start, quiet_hours_end, show_content)
audit_events (id, user_id, actor_type, action, resource_type, resource_id, created_at)   -- minimised
connected_integrations (id, user_id, provider, scope, status, connected_at, revoked_at)
attachments (id, user_id, owner_table, owner_id, storage_ref, mime_type, encrypted, created_at)
subscriptions (id, user_id, plan, status, started_at, renews_at, cancelled_at)
payments (id, user_id, subscription_id, provider, provider_receipt, amount_minor, currency, status, created_at)
```

## Finance (Pesa Yangu)

```
finance_accounts (id, user_id, name, type[cash|bank|mpesa|airtel|savings|sacco|chama|other], opening_balance_minor, currency)
transaction_categories (id, user_id NULLABLE, name, kind[income|expense], parent_id, is_system_default)
transactions (
  id, user_id, account_id FK, direction[income|expense|transfer|fee],
  amount_minor, currency, category_id FK NULLABLE, counterparty TEXT,
  mpesa_code TEXT, source[manual|paste|statement|api], imported_at,
  transfer_pair_id UUID NULLABLE,  -- links the two legs of an own-account transfer
  occurred_at, notes, is_recurring_instance, recurring_rule_id FK NULLABLE
)
  UNIQUE (user_id, mpesa_code) WHERE mpesa_code IS NOT NULL   -- de-dup key, §6.2
recurring_rules (id, user_id, template JSONB, frequency, next_run_at, last_generated_for_date)
budgets (id, user_id, category_id FK, period_type[weekly|monthly|custom|pay_cycle], amount_minor, rollover BOOLEAN)
budget_periods (id, budget_id FK, period_start, period_end, spent_minor_cached, alert_80_sent, alert_100_sent)
savings_goals (id, user_id, title, target_minor, current_minor_cached, deadline, source_account_id FK, status)
savings_contributions (id, savings_goal_id FK, amount_minor, occurred_at, source_transaction_id FK NULLABLE)
debts (id, user_id, name, lender_type, direction[owed_by_user|owed_to_user], principal_minor, current_balance_minor, interest_rate_pct NULLABLE, fee_minor NULLABLE, minimum_payment_minor, due_date)
debt_payments (id, debt_id FK, amount_minor, occurred_at, source_transaction_id FK NULLABLE)
bills (id, user_id, title, amount_minor NULLABLE, is_variable, due_date, recurrence, category_id FK, payment_account_id FK, reminder_offset_minutes, status[paid|unpaid])
financial_reminders (id, user_id, bill_id FK NULLABLE, remind_at, sent_at)
import_batches (id, user_id, source[paste|statement], raw_ref, status, created_at, reviewed_at)
```

Transfers between a user's own accounts write two `transactions` rows with `direction='transfer'`
sharing a `transfer_pair_id`, excluded from income/expense totals by query, not by a flag the UI
could forget to check (§5.4, enforced in `backend/src/modules/finance` and unit-tested in both
Dart domain logic and backend tests).

## Health & wellness

```
health_measurements (id, user_id, type[bp|hr|glucose|weight|height|waist|temp|spo2|symptom|note], value_json, unit, context, source, measured_at)
symptom_logs (id, user_id, symptom, severity, notes, occurred_at)
medications (id, user_id, name, dose_instructions, schedule JSONB, start_date, end_date, status)
medication_events (id, medication_id FK, scheduled_at, status[taken|skipped|snoozed|not_recorded], recorded_at)
appointments (id, user_id, title, provider, facility, scheduled_at, status, notes)

-- separate schema, stricter RLS, local-only by default (§8, §16.3 #3):
cycle_logs (id, user_id, period_start, period_end, flow_by_day JSONB)
cycle_symptoms (id, cycle_log_id FK, symptom, severity, notes)

activity_logs (id, user_id, type, duration_minutes, intensity, distance_km, steps, source, occurred_at)
meal_logs (id, user_id, meal_type, occurred_at, notes)
meal_items (id, meal_log_id FK, food_item_id FK NULLABLE, free_text_description, portion_description)
food_items (id, name, nutrition_json, nutrition_source, is_estimate)
hydration_logs (id, user_id, amount_ml, occurred_at)
sleep_logs (id, user_id, started_at, ended_at, quality, interruptions, naps_minutes, notes, wake_date)  -- wake_date = attribution date for midnight-crossing sessions, §9.4
mood_logs (id, user_id, scale_value, emotion_tags TEXT[], stress_rating, energy_rating, occurred_at)
journal_entries (id, user_id, ciphertext, iv, occurred_at)   -- client-side encrypted, §16.3 #4
```

## Productivity

```
habits (id, user_id, name, category, frequency JSONB, streak_grace_days, status)
habit_logs (id, habit_id FK, occurred_on, status[done|skipped])
routines (id, user_id, name, habit_ids UUID[])
goals (id, user_id, title, category, target_date, priority, status, progress_method[savings_goal|milestones|user_reported])
goal_milestones (id, goal_id FK, title, weight, completed_at)
goal_links (id, goal_id FK, linked_table, linked_id)
tasks (id, user_id, title, due_at, priority, category, recurrence, status, habit_id FK NULLABLE, goal_id FK NULLABLE)
calendar_events (id, user_id, title, starts_at, ends_at, appointment_id FK NULLABLE)
```

## AI and insights

```
ai_conversations (id, user_id, started_at, retention_policy)
ai_messages (id, conversation_id FK, role, content, tool_calls_json, created_at)
ai_action_proposals (id, conversation_id FK, proposal_type, payload_json, status[pending|confirmed|rejected], created_at)
ai_tool_audit (id, user_id, tool_name, data_categories_accessed TEXT[], called_at)
insight_records (id, user_id, insight_type, data_range_start, data_range_end, provenance_json, dismissed_at)
report_exports (id, user_id, report_type, format, requested_at, data_categories TEXT[])
```

## Content and operations

```
content_items (id, type[education|crisis_resource|template], locale, body, review_status, reviewer_id, approved_at)
feature_flags (id, key, enabled, rollout_percentage)
admin_users (id, email, role[support|content_editor|clinician_reviewer|admin|super_admin])
admin_audit (id, admin_user_id FK, action, resource_type, resource_id, justification, approved_by, created_at)
```

## Core relationships (text ERD)

```
users 1─N finance_accounts 1─N transactions N─1 transaction_categories
users 1─N budgets 1─N budget_periods
users 1─N savings_goals 1─N savings_contributions
users 1─N debts 1─N debt_payments
users 1─N bills 1─N financial_reminders
users 1─N health_measurements
users 1─N cycle_logs 1─N cycle_symptoms            (separate schema/RLS)
users 1─N habits 1─N habit_logs
users 1─N goals 1─N goal_milestones
goals N─N (goal_links) {savings_goals, habits, tasks}
users 1─N tasks N─(0..1) habits / goals
users 1─N ai_conversations 1─N ai_messages
ai_conversations 1─N ai_action_proposals
```

## Rules enforced everywhere (§14.4)

- Every user-owned row has `user_id` and a matching RLS policy in `backend/policies`.
- Timestamps in UTC; units and currency always stored explicitly, never implied.
- Soft-delete (`deleted_at`) only where justified; a purge job enforces retention schedules.
- Sensitive categories (cycle, journal, health, financial) live in their own tables with tighter
  RLS, never bolted onto a shared generic "records" table.
- Provenance (`source`, `imported_at`, `provenance_json`) is kept for every imported or AI-derived row.
