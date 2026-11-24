# Module Inventory

Source: Master Build Spec, sections 3–12. Maps every module to its spec section, phase, and
implementation directory. This is the contract the build is checked against (§16.4 Definition of Done).

| Module | Swahili label | Spec § | Phase | Client dir | Backend module |
| --- | --- | --- | --- | --- | --- |
| Onboarding & profile | — | 4.1 | 0/1 | `lib/features/onboarding` | `src/modules/auth` |
| Home dashboard | — | 4.2 | 1 | `lib/features/dashboard` | — (aggregates) |
| Finance: income | Pesa Yangu | 5.2 | 1 | `lib/features/finance/income` | `src/modules/finance` |
| Finance: expenses | Pesa Yangu | 5.3 | 1 | `lib/features/finance/expenses` | `src/modules/finance` |
| Finance: accounts & transfers | Pesa Yangu | 5.4 | 1 | `lib/features/finance/accounts` | `src/modules/finance` |
| Finance: budgets | Pesa Yangu | 5.5 | 1 | `lib/features/finance/budgets` | `src/modules/finance` |
| Finance: safe-to-spend | Pesa Yangu | 5.6 | 1 | `lib/features/finance/budgets` | `src/modules/finance` |
| Finance: savings goals | Pesa Yangu | 5.7 | 1 | `lib/features/finance/savings` | `src/modules/finance` |
| Finance: debts (incl. mobile loans) | Pesa Yangu | 5.8 | 1 | `lib/features/finance/debts` | `src/modules/finance` |
| Finance: bills & reminders | Pesa Yangu | 5.9 | 1 | `lib/features/finance/bills` | `src/modules/finance` |
| Finance: reports | Pesa Yangu | 5.10 | 1 | `lib/features/finance/reports` | `src/modules/finance` |
| M-Pesa capture (manual, paste/share) | — | 6.1–6.2 | 1 | `lib/features/finance/import` | `src/modules/finance` |
| M-Pesa statement import | — | 6.1 | 3 | `lib/features/finance/import` | `src/modules/finance` |
| Daraja STK Push (Maisha Plus) | — | 6.3 | 2 | `lib/features/subscriptions` | `src/modules/finance` (payments) |
| Health measurements | Afya Binafsi | 7.1 | 1 | `lib/features/health/measurements` | `src/modules/health` |
| Medication reminders | Afya Binafsi | 7.2 | 2 | `lib/features/health/medication` | `src/modules/health` |
| Appointments | Afya Binafsi | 7.3 | 2 | `lib/features/health/appointments` | `src/modules/health` |
| Cycle tracking | Mzunguko | 8 | 2 | `lib/features/womens_health` | `src/modules/health` (separate schema) |
| Fitness | Mazoezi | 9.1 | 1 | `lib/features/fitness` | `src/modules/health` |
| Nutrition | Lishe | 9.2 | 2 | `lib/features/nutrition` | `src/modules/health` |
| Hydration | Maji | 9.3 | 1 | `lib/features/hydration` | `src/modules/health` |
| Sleep | Usingizi | 9.4 | 1 | `lib/features/sleep` | `src/modules/health` |
| Mood & journal | Hisia | 10 | 1 (mood) / 2 (journal) | `lib/features/mental_wellness` | `src/modules/health` |
| Habits | Mazoea | 11.1 | 1 | `lib/features/habits` | `src/modules/content` or dedicated |
| Goals | Malengo | 11.2 | 1 | `lib/features/goals` | dedicated |
| Planner (tasks/calendar) | Ratiba | 11.3 | 1 | `lib/features/planner` | dedicated |
| Maisha AI | Maisha AI | 12.1 | 1 (read-only) / 3 (full) | `lib/features/maisha_ai` | `src/modules/ai` |
| Life Pulse | — | 12.2 | 3 | `lib/features/life_pulse` | aggregates |
| Insights & reports | — | 12.3 | 3 | `lib/features/insights` | aggregates |
| Notifications | — | 12.4 | 1 | `lib/features/notifications` | `src/core` jobs |
| Privacy & consent | — | 13 | 0/1 | `lib/features/privacy` | `src/modules/auth` |
| Admin console | — | 13.4 | 2+ | separate app/route | `src/modules/admin` |

**Phase key:** 0 = foundation (no user-facing screens), 1 = MVP, 2 = expanded wellbeing, 3 = integration/intelligence,
4 = scale. Matches spec §15.1.

## Build order within Phase 1 (per §16.1 rule 1: one module at a time, on shared foundations)

1. Shared foundations: design system, i18n (en/sw), auth, local encrypted DB, sync scaffold, consent records, notification shell.
2. Onboarding & profile.
3. Finance (income → expenses → accounts/transfers → budgets → safe-to-spend → savings → debts → bills → reports).
4. M-Pesa manual entry + paste/share capture.
5. Habits, Goals, Planner.
6. Health measurements (BP, glucose, weight) with clinician-pending draft messaging.
7. Sleep, hydration, fitness logging.
8. Mood check-in (simple).
9. Home dashboard (ties everything together) + discreet mode.
10. Maisha AI (read-only summaries, strict permission broker).
