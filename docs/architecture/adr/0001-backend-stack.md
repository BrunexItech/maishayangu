# ADR 0001 — Backend stack: PostgreSQL + Node/TypeScript API instead of self-hosted Supabase

**Status:** Accepted
**Date:** 2026-11-24
**Spec reference:** §14.1 offers both options as the baseline ("PostgreSQL + a Node/TypeScript API,
behind a reverse proxy" is explicitly listed as an acceptable alternative to self-hosted Supabase).
Per §0 precedence rule 5, this is a baseline deviation that must be documented, not silently chosen.

## Context

The spec's baseline lists two acceptable backend shapes: (a) self-hosted Supabase via Docker
(Postgres + Auth + Storage + Edge Functions), or (b) PostgreSQL + a Node/TypeScript API. Both give
Postgres as the system of record and both require server-side authorization (RLS or RLS-equivalent)
on every operation.

## Decision

Build (b): PostgreSQL + a Fastify (Node/TypeScript) API, with Postgres Row Level Security policies
enforced in the database itself (not just in API middleware), behind Nginx/Caddy with TLS.

## Rationale

- Row Level Security is used either way per §13.2 ("Authorisation enforced on the server for every
  operation, e.g. Postgres Row Level Security") — this isn't lost by skipping Supabase.
- A hand-rolled API gives explicit control over the AI orchestration/permission-broker layer
  (§12.1), Daraja callback handling (§6.3), and SMS/statement parsing (§6.2) — all of which are
  custom privileged services regardless of which option is picked, so Supabase's Edge Functions
  wouldn't remove that work.
- Auth (phone OTP via Africa's Talking, §14.1) is implemented directly rather than adapted to
  Supabase Auth's phone-provider integration, keeping one fewer third-party dependency chain in a
  compliance-sensitive product.
- Self-hosted Supabase remains a valid fallback if operational load (managing Postgres, Auth,
  Storage, Realtime, and Edge Functions as separate services) becomes a bottleneck; nothing in this
  decision is irreversible since both options share the same Postgres schema and RLS approach.

## Consequences

- The agent builds and maintains: a JWT-based auth service with device-bound refresh token rotation,
  storage (local filesystem or S3-compatible object storage) for attachments, and scheduled jobs
  (node-cron or equivalent) instead of getting these from Supabase out of the box.
- Migrations live in `backend/migrations` as plain SQL, applied with a lightweight migration runner.
- This does not change any client-facing API contract decisions documented elsewhere, and does not
  change the data model in `docs/architecture/data_model.md`.
