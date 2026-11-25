# Roadmap and current status

Phases per spec §15.1. This file is the running status tracker — update it at the end of every
module (§16.2 End-of-module report).

| Phase | Scope | Status |
| --- | --- | --- |
| 0 — Foundation | Design system, architecture, ERD, threat model, DPIA draft, project scaffold, auth, CI/CD | **In progress** — docs delivered 2026-11-24; scaffold + foundations next |
| 1 — MVP | Onboarding, dashboard, finance core, M-Pesa manual/paste capture, tasks/habits/goals, basic health measurements, sleep/hydration/fitness logging, simple mood check-in, settings/consent/discreet mode, offline, en+sw, read-only Maisha AI | **Backend + client UI substantially done**, verified end to end (backend unit + live Postgres smoke tests; client `flutter analyze`/`flutter test` clean, 30 tests). Working: phone-OTP sign-in, finance (accounts, income/expense, M-Pesa paste-preview-confirm), habits (streaks), goals (milestone progress), health measurements (BP/glucose/weight with §7.1 draft safety messaging — clinician sign-off still pending, #10), hydration/sleep/activity/mood logging, settings (language, discreet mode, AI-access consent, data export summary, account deletion). Local notification scheduling (§12.4) is now live for bill reminders: quiet-hours logic (default 21:00-07:00, tested with 7 unit tests including a real bug this caught — a non-wrapping custom quiet window was incorrectly adding a day), a stable cross-restart notification id (FNV-1a hash, not Dart's `String.hashCode` which isn't guaranteed stable across app runs), just-in-time permission request (§4.1) with the Android 13+ POST_NOTIFICATIONS and exact-alarm grants, and the AndroidManifest receivers the plugin needs to actually fire and survive a reboot. Scoped to bills only, same "one real flow first" pattern as the offline-first work — habits/goals/tasks reminders are the same shape, tracked as follow-up.

**Not yet built:** full offline-first coverage (the Drift/SQLCipher pattern is proven and live for one flow — manual income/expense entry, §1 principle 7 — with real tests against an in-memory SQLite database; every other screen still talks straight to the API with no local cache, which is the same pattern applied incrementally, not a redesign), notification scheduling, and device/emulator verification (this environment has no screen to run the app on; verification is analyzer + automated tests + live backend smoke tests only — see commit history for that caveat stated plainly each time). All screens now route every user-facing string through AppLocalizations (en+sw) per §1/§16.1 rule 10 — ~230 keys total. Two caveats on that: (1) the Kiswahili text is my own draft translation, not yet the native-speaker QA pass §15.3 requires; (2) the health module's actual safety/classification messages (BP/glucose/SpO2/temperature wording) are still generated server-side in English only (backend/src/modules/health/thresholds.ts) — only this module's UI chrome is localized so far, and translating clinical safety copy needs the same clinician sign-off gate as the English version (open_decisions.md #10), not just a translation pass |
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
