# Roadmap and current status

Phases per spec §15.1. This file is the running status tracker — update it at the end of every
module (§16.2 End-of-module report).

| Phase | Scope | Status |
| --- | --- | --- |
| 0 — Foundation | Design system, architecture, ERD, threat model, DPIA draft, project scaffold, auth, CI/CD | **In progress** — docs delivered 2026-11-24; scaffold + foundations next |
| 1 — MVP | Onboarding, dashboard, finance core, M-Pesa manual/paste capture, tasks/habits/goals, basic health measurements, sleep/hydration/fitness logging, simple mood check-in, settings/consent/discreet mode, offline, en+sw, read-only Maisha AI | **All headline MVP features built and verified end to end** (backend unit + live Postgres smoke tests; client `flutter analyze`/`flutter test` clean, 44 tests). Working: phone-OTP sign-in, full finance module (accounts, income/expense, transfers, budgets, savings goals, debts, bills/reminders, M-Pesa paste-preview-confirm), habits (streaks), goals (milestone progress), tasks/planner, health measurements (BP/glucose/weight with §7.1 draft safety messaging — clinician sign-off still pending, #10), hydration/sleep/activity/mood logging, settings (language, discreet mode, AI-access consent, data export summary, account deletion). Local notification scheduling (§12.4) is live for bill reminders (quiet-hours logic, stable cross-restart ids, just-in-time permission request, Android manifest receivers). Maisha AI (§12.1) is live too — permission broker, narrow typed tools, crisis-language safety layer (checked before any data access), audit log, all real and tested; it answers spending/habit-streak questions grounded in the user's own data since no LLM provider is wired yet (#6), and honestly declines anything else rather than fabricating general chat.

**Not yet built:** full offline-first and notification coverage beyond their one proven flow each (manual income/expense entry; bill reminders — same pattern, incremental follow-up, not a redesign), a real Kiswahili QA pass, and device/emulator verification (this environment has no screen to run the app on; verification is analyzer + automated tests + live backend smoke tests only — see commit history for that caveat stated plainly each time). All screens route every user-facing string through AppLocalizations (en+sw) per §1/§16.1 rule 10 — ~240 keys total. Two caveats: (1) the Kiswahili text is my own draft translation, not yet the native-speaker QA pass §15.3 requires; (2) the health module's safety/classification messages and the AI's crisis-resource text are still generated server-side in English only — translating that content needs the same clinician/mental-health-professional sign-off gate as the English version (open_decisions.md #10), not just a translation pass |
| 2 — Expanded wellbeing | Cycle tracking, medication/appointments, nutrition, debt planner, finance reports, journaling + crisis protocol, Maisha Plus via Daraja | **Cycle tracking (Mzunguko, §8) built and verified** — entirely local-only (no server table/route at all, per §16.3 #3), opt-in gate off by default, the full prediction algorithm (2+ completed cycles required, outlier exclusion, ±window, ovulation/fertile-window estimate, irregular-cycle detection disabling fertility estimates) implemented exactly as specified and covered by 14 unit tests plus 4 repository tests against a real in-memory SQLite database, discreet-mode neutral naming ("Calendar"), non-diagnostic health flags, and full data deletion. Not yet built in this module: symptom-logging UI (repository method exists, no screen), flow-by-day UI, and the optional separate PIN/biometric lock §8 allows. Medication/appointments, nutrition, debt-planner UI, finance reports, journaling+crisis protocol UI, and Daraja billing are not started. |
| 3 — Integration & intelligence | Health Connect/HealthKit, Bluetooth devices, statement import, AI cross-module summaries/draft actions, cross-module insights, Life Pulse, partner marketplace | Not started |
| 4 — Scale | More markets, family/caregiver mode, employer/SACCO plans, USSD/SMS lite, health savings wallet, fuller web | Not started |

## Gates not satisfied by code alone (tracked, not forgotten — see `docs/product/open_decisions.md`)

- ODPC registration / Digital Health Agency notification
- Clinician sign-off on all health/cycle/mental-wellness content
- Crisis numbers verified within 30 days of each release
- External penetration test before public release
- Legal confirmation of server/backup location and AI provider contract terms
- Trademark/brand search
