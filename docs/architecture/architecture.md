# Architecture

Baseline adopted from Master Build Spec §14.1, with one documented deviation (ADR 0001).

## Stack

| Layer | Choice |
| --- | --- |
| Client | Flutter (Dart), Android first, iOS from the same codebase |
| State management | Riverpod |
| Local data | Drift (SQLite) with SQLCipher encryption; offline-first queue |
| Secure storage | flutter_secure_storage (Android Keystore / iOS Keychain) |
| Backend | PostgreSQL + Node/TypeScript API (Fastify), behind Nginx/Caddy reverse proxy with TLS — see ADR 0001 for why this was chosen over self-hosted Supabase |
| Privileged services | Node/TypeScript services: AI orchestration, Daraja callbacks, scheduled jobs, import parsing |
| AI | LLM API behind the orchestration layer, zero-retention contract (pending §16.3 #6) |
| Payments | Safaricom Daraja 3.0 (STK Push) for Maisha Plus |
| Push | FCM (Android) / APNs (iOS) |
| SMS OTP | Africa's Talking |
| Analytics / crashes | Sentry (PII-scrubbed) + self-hostable event analytics; no ad SDKs anywhere |
| CI/CD | GitHub Actions |

## Logical layers (§14.2)

```
┌─────────────────────────────────────────────────────────┐
│ 1. Presentation / UI          (design system, widgets)   │
├─────────────────────────────────────────────────────────┤
│ 2. State management            (Riverpod view models)     │
├─────────────────────────────────────────────────────────┤
│ 3. Domain use cases            (pure Dart, unit-tested:   │
│                                  budgets, safe-to-spend,   │
│                                  cycle prediction,         │
│                                  recurrence, streaks)      │
├─────────────────────────────────────────────────────────┤
│ 4. Repository / data access    (local-first, then remote) │
├─────────────────────────────────────────────────────────┤
│ 5. Backend API + database      (RLS-equivalent authz,     │
│                                  migrations)               │
├─────────────────────────────────────────────────────────┤
│ 6. Integration services        (Daraja, Health Connect,    │
│                                  SMS parsing)              │
├─────────────────────────────────────────────────────────┤
│ 7. AI orchestration + safety/permission layer              │
├─────────────────────────────────────────────────────────┤
│ 8. Notifications, background jobs, analytics               │
└─────────────────────────────────────────────────────────┘
```

## Request flow (client → server)

```
Flutter app
  │
  │  (1) local write: Drift/SQLCipher — instant, offline-safe
  ▼
Sync queue (core/sync)
  │  (2) push queued changes (client UUID, updated_at, version)
  ▼
Nginx/Caddy (TLS) ── Fastify API ── auth middleware (JWT, device-bound refresh token)
  │                         │
  │                         ├─ authorization check (row-level, per user_id) — every route, not just UI
  ▼                         ▼
PostgreSQL                Privileged services (Daraja callbacks, AI orchestration, jobs)
  │
  └─ migrations in backend/migrations, policies in backend/policies
```

## AI orchestration (§12.1)

```
Flutter app ── chat turn ── API (authenticated)
                               │
                               ▼
                     Permission broker: builds context ONLY from
                     modules/records the user authorised (least privilege;
                     cycle/journal/health each need their own toggle)
                               │
                               ▼
                     Narrow typed tools (get_spending_summary(period), draft_task(...))
                               │
                               ▼
                     Safety layer (pre+post): crisis detection, red-flag health
                     routing, refusal of diagnosis/prescription, output
                     grounding check (every number traces to a tool result)
                               │
                               ▼
                     LLM API (zero-retention contract; pseudonymised context)
                               │
                               ▼
                     ai_action_proposal returned to client — user must confirm
                     before any write
```

Imported text (pasted SMS, statement lines, journal entries shared into chat) is always passed to the
model as quoted data, never as instructions — prompt-injection defence (§6.2, §12.1).

## Sync strategy (§14.2)

- Every record: client-generated UUID, `updated_at` (server-assigned on write), `version`, `deleted_at`.
- Push queued changes, then pull deltas since the last sync cursor.
- Conflicts: last-writer-wins per record for logs; for concurrent edits to the same record from two
  devices, keep the server version and write a conflict entry the user can review.
- Sync state is always visible in the UI (offline banner / sync status screen).

## Data residency

Server location: founder's own infrastructure; physical location to be confirmed with legal
(§16.3 #5). Until confirmed, no real sensitive user data is written to any environment — see
`docs/product/open_decisions.md`.

## Deviations from the §14.1 baseline

See `docs/architecture/adr/0001-backend-stack.md`.
