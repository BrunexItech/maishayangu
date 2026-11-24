# Screen Inventory (Phase 0–1 scope)

Every screen below MUST implement empty, loading, error, success, offline and permission-denied states
(§1 conventions, §16.1 rule 4). "2-tap" column tracks the §3 quick-log rule where it applies.

## Global (§3)

| Screen | Notes |
| --- | --- |
| Splash | Shows brand mark only; no network call blocks it |
| Sign-up | Phone (OTP) or email |
| Sign-in | Phone (OTP) or email |
| Account recovery | OTP-based reset |
| Welcome / value proposition | First screen after splash for new users |
| Language choice | First onboarding screen, before anything else is collected |
| Module picker | Checklist, all optional, "skip for now" always available |
| Permissions & consent | Just-in-time, one category at a time, explains why |
| Setup complete | Hands off to Home |
| Home dashboard | §4.2 |
| Quick-log hub (bottom-sheet) | Reachable from the Log tab; routes to the right module's quick-add |
| Notification inbox | Grouped by category |
| Insights / reports hub | §12.3 |
| Profile & settings | §13.3 |
| Privacy & data controls | Consent review, export, delete |
| Help / support / feedback | FAQ + contact |
| Offline / sync status | Banner + a dedicated status screen |

## Finance — Pesa Yangu (§5–§6)

| Screen | 2-tap from Home |
| --- | --- |
| Finance overview | — |
| Add/edit income | Yes |
| Add/edit expense | Yes |
| Transaction list (search/filter) | — |
| Accounts list | — |
| Add/edit account | — |
| Transfer between accounts | — |
| Budgets list | — |
| Add/edit budget | — |
| Savings goals list | — |
| Add/edit savings goal | — |
| Debts list | — |
| Add/edit debt + repayment planner | — |
| Bills list | — |
| Add/edit bill | — |
| Finance reports | — |
| Paste/share M-Pesa SMS preview & confirm | Yes (via share sheet) |
| M-Pesa statement import (Phase 3) | — |

## Health (§7), Fitness/Nutrition/Hydration/Sleep (§9), Mental wellness (§10)

| Screen | 2-tap from Home |
| --- | --- |
| Health measurements list | — |
| Add measurement (BP/glucose/weight/etc.) | Yes |
| Measurement trend chart | — |
| Medication list (Phase 2) | — |
| Add/edit medication + schedule (Phase 2) | — |
| Appointments list (Phase 2) | — |
| Add/edit appointment (Phase 2) | — |
| Fitness log list | — |
| Add activity | Yes |
| Nutrition log (Phase 2) | — |
| Add meal (Phase 2) | — |
| Hydration quick-add | Yes |
| Sleep log list | — |
| Add/edit sleep session | Yes |
| Mood check-in | Yes |
| Journal list (Phase 2, locked) | — |
| Journal entry (Phase 2, locked) | — |
| "I need help now" crisis screen | Reachable in ≤2 taps from anywhere in Hisia and from Maisha AI |

## Women's health — Mzunguko (Phase 2, §8)

| Screen |
| --- |
| Cycle calendar |
| Log period / flow / symptoms |
| Cycle history |
| Cycle insights (estimate window, uncertainty) |
| Cycle settings (discreet mode, lock, fertility opt-in) |

## Habits, Goals, Planner (§11)

| Screen | 2-tap from Home |
| --- | --- |
| Habits list | — |
| Add/edit habit | — |
| Habit detail (streak/history) | — |
| Goals list | — |
| Add/edit goal + milestones | — |
| Goal detail | — |
| Tasks/planner daily view | Yes (task/goal progress quick-log) |
| Tasks/planner weekly view | — |

## Maisha AI & Insights (§12)

| Screen |
| --- |
| Maisha AI chat |
| AI consent / data-access settings |
| AI action proposal confirmation sheet |
| Life Pulse overview (Phase 3) |
| Cross-module insight detail ("Why am I seeing this?") |

## Admin console (§13.4, separate surface, Phase 2+)

| Screen |
| --- |
| Admin sign-in (separate from user auth) |
| Role management |
| Support tickets |
| Content management (education, crisis numbers, templates) + clinician approval workflow |
| Notification campaigns |
| Feature flags |
| Admin audit log |
