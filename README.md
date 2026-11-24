# Maisha Yangu — "My Life"

A connected personal-life app for money, health, cycles, habits and goals — Kenya-first.

This repository is built strictly against `Maisha_Yangu_Master_Build_Spec.md` (the full spec is
reproduced section-by-section across `docs/`). If anything here and the spec appear to disagree,
the spec wins unless an ADR in `docs/architecture/adr/` documents and justifies the deviation.

## Start here

- `docs/product/open_decisions.md` — the 12 product-owner decisions from spec §16.3 and which
  default each one resolved to.
- `docs/product/module_inventory.md` / `docs/product/screen_inventory.md` — what's being built and
  where it lives in the code.
- `docs/architecture/architecture.md` + `docs/architecture/data_model.md` — stack and ERD.
- `docs/security/threat_model.md`, `docs/dpia/dpia_draft.md` — compliance posture; **draft**,
  pending legal/clinical sign-off (tracked, not blocking engineering work — see those files).
- `docs/architecture/roadmap.md` — phase status, updated after every module.

## Layout

```
maisha_yangu/   Flutter client (Android first, iOS from the same codebase)
backend/        PostgreSQL + Node/TypeScript API, migrations, RLS policies, jobs
tests/          Cross-cutting integration/e2e/AI-safety test suites
docs/           Product, architecture, security, DPIA, clinical sign-off, design records
```

## Non-negotiables carried into every module (spec §1, §16.1)

- No SMS auto-reading. M-Pesa capture starts as manual entry + user-initiated paste/share only.
- No diagnosis, prescription or guaranteed financial-outcome language, anywhere.
- No ad SDKs; no selling or advertising against sensitive data (health, cycle, journal, finance).
- Every screen: empty, loading, error, success, offline, permission-denied states.
- Every user-facing string ships in English and Kiswahili from the first commit.
- No feature is faked. Unfinished work sits behind a feature flag, not a dummy button.

## Status

See `docs/architecture/roadmap.md`. As of 2026-11-24: Phase 0 documentation delivered; project
scaffold and foundational layers (design system, auth, local encrypted DB, sync) in progress.

## What this repo cannot do for you

ODPC registration, Digital Health Agency notification, clinician sign-off on health/cycle/mental-
wellness content, a trademark search, an external penetration test, and the final choice of server
location / AI provider contract terms are real-world actions for the founder and legal/clinical
advisors — tracked in `docs/product/open_decisions.md`, not something an engineering pass can
complete.
