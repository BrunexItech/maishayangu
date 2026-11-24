# Roadmap and current status

Phases per spec §15.1. This file is the running status tracker — update it at the end of every
module (§16.2 End-of-module report).

| Phase | Scope | Status |
| --- | --- | --- |
| 0 — Foundation | Design system, architecture, ERD, threat model, DPIA draft, project scaffold, auth, CI/CD | **In progress** — docs delivered 2026-11-24; scaffold + foundations next |
| 1 — MVP | Onboarding, dashboard, finance core, M-Pesa manual/paste capture, tasks/habits/goals, basic health measurements, sleep/hydration/fitness logging, simple mood check-in, settings/consent/discreet mode, offline, en+sw, read-only Maisha AI | **In progress** — backend done for finance (§5), habits/goals/tasks (§11), health measurements/activity/hydration/sleep/mood (§7.1, §9, §10 mood-only), consent/module-preferences/notification-preferences/export/delete-account (§4.1, §13.2, §13.3), and the on-device M-Pesa SMS parser (§6.1-6.2, Flutter). All backend modules have unit tests plus live end-to-end smoke tests against a real Postgres. BP/glucose draft thresholds from §7.1 implemented verbatim, clinician sign-off still pending (docs/product/open_decisions.md #10). Flutter client has the app shell + M-Pesa parser wired but not yet the finance/habit/goal/health screens or the API client connecting them to the backend |
| 2 — Expanded wellbeing | Cycle tracking, medication/appointments, nutrition, debt planner, finance reports, journaling + crisis protocol, Maisha Plus via Daraja | Not started |
| 3 — Integration & intelligence | Health Connect/HealthKit, Bluetooth devices, statement import, AI cross-module summaries/draft actions, cross-module insights, Life Pulse, partner marketplace | Not started |
| 4 — Scale | More markets, family/caregiver mode, employer/SACCO plans, USSD/SMS lite, health savings wallet, fuller web | Not started |

## Gates not satisfied by code alone (tracked, not forgotten — see `docs/product/open_decisions.md`)

- ODPC registration / Digital Health Agency notification
- Clinician sign-off on all health/cycle/mental-wellness content
- Crisis numbers verified within 30 days of each release
- External penetration test before public release
- Legal confirmation of server/backup location and AI provider contract terms
- Trademark/brand search
