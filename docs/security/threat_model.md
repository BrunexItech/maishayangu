# Threat Model (draft — Phase 0)

Scope: Maisha Yangu client (Flutter/Android first), backend API, AI orchestration layer, and the
data in `docs/architecture/data_model.md`. Methodology: STRIDE per component. This is a living
document; update it whenever a module or integration is added (§16.1 rule 6).

## Assets ranked by sensitivity

1. Cycle, journal and mental-wellness content (highest — never sold, never advertised against).
2. Health measurements and medication data.
3. Financial transaction and balance data (amounts, M-Pesa codes, debts).
4. Auth credentials / session tokens / refresh tokens.
5. AI conversation content and tool-call context.
6. Everything else (habits, goals, tasks — lower sensitivity but still personal).

## Threats and mitigations

| # | Threat (STRIDE) | Component | Mitigation |
| --- | --- | --- | --- |
| T1 | Spoofing: stolen refresh token reused on another device | Auth | Device-bound refresh tokens, rotation on use, device list + "sign out everywhere" (§4.1, §13.2) |
| T2 | Tampering: client sends another user's `user_id` in a request | API | Server derives `user_id` from the authenticated JWT only; never trusts a client-supplied `user_id`; RLS policies as a second layer (§13.2) |
| T3 | Repudiation: no record of who accessed sensitive data | Admin / audit | `audit_events` and `admin_audit` log access with minimal PII; staff access to user data requires a second approver and is time-limited (§13.4) |
| T4 | Information disclosure: decompiled APK reveals secrets | Client | No secret ever ships in the client (public API URL + public anon identifiers only); service-role keys, Daraja secrets, AI keys, SMS keys stay server-side (§13.5) |
| T5 | Information disclosure: screenshot/recent-apps leak of cycle/journal/health/finance screens | Client | `FLAG_SECURE` on sensitive screens, user-configurable (§13.5) |
| T6 | Information disclosure: notification preview leaks sensitive content on a shared phone | Notifications | Notification privacy setting (show content / generic text / hidden), default generic for cycle/health/mental-wellness (§4.2 discreet mode, §12.4) |
| T7 | Information disclosure: AI model reads data outside the user's consent scope | AI orchestration | Permission broker builds context only from explicitly authorised categories; cycle/journal/health each have their own toggle (§12.1) |
| T8 | Information disclosure: imported SMS/statement text is logged or passed verbatim to the model as instructions | Import, AI | Treated strictly as quoted data in prompts; never logged with real content in non-prod fixtures (§6.2, §16.1 rule 7) |
| T9 | Information disclosure: cross-border transfer of sensitive data to an AI provider without a lawful basis | AI | No real sensitive data sent to any AI provider until a zero-retention contract and consent flow are confirmed (§16.3 #5, #6) |
| T10 | Denial of service: notification/reminder flood | Notifications | Global daily cap, per-category frequency limits, quiet hours (§12.4) |
| T11 | Denial of service: recurring-rule generation runs away and creates duplicate records | Finance, planner | Idempotent generation keyed on `(recurring_rule_id, date)`; unique constraint enforced at the DB level |
| T12 | Elevation of privilege: a compromised admin account browses user health/financial records at will | Admin console | Role-based access, second-approver + time-limited + logged access for any individual-record lookup (§13.4) |
| T13 | Elevation of privilege: AI model asked (via prompt injection) to perform a write without user confirmation | AI orchestration | Every write surfaces as an `ai_action_proposal` requiring explicit UI confirmation; tools are narrow and typed, never a raw SQL/shell capability (§12.1) |
| T14 | Tampering: man-in-the-middle on API traffic | Network | TLS 1.2+ enforced, certificate pinning evaluated, cleartext HTTP blocked via Android network security config (§13.2, §13.5) |
| T15 | Tampering: database file extracted from a rooted device | Client storage | SQLCipher-encrypted local DB, keys in Android Keystore, never in app code (§13.2, §14.1) |
| T16 | Repudiation/safety: health reading or crisis-language message gives unsafe advice | Health, Hisia, AI | Non-diagnostic language rules, clinician sign-off gate before real-user release, crisis protocol routes to human help before further logging/AI (§7, §10, §12.1) |
| T17 | Supply chain: a malicious or vulnerable third-party package | Both | Dependency/vulnerability scanning (OSV-Scanner/Dependabot) in CI, lockfiles committed, SBOM per release, no ad SDKs (§13.5) |
| T18 | Secret leakage via commit | Repo | Secret scanning (gitleaks) + push protection in CI; any found secret rotated immediately, not just deleted (§13.5) |

## Residual risks (tracked, not yet mitigated by code)

- External penetration test not yet performed (blocking item for public release, §13.5/§15.4).
- Server physical location / hosting provider not yet finalised (§16.3 #5) — no real sensitive data
  goes to any environment until this is resolved.
- Medical/clinical sign-off not yet obtained — health/cycle/mental-wellness content ships as drafts
  only, gated from real users (§16.3 #10).
