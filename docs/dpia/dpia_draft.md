# Data Protection Impact Assessment — Draft Outline (Phase 0)

**Status:** Draft for legal/product-owner review. This is an engineering-produced starting point,
not a substitute for advice from a Kenyan data-protection advocate (§13, §15.1 gate: "DPIA draft
reviewed" before Phase 0 closes). Required because Maisha Yangu processes sensitive personal data
(health, reproductive/cycle, mental wellness, financial) and combines datasets across modules
(§13.1).

## 1. Description of processing

- **Controller:** the founder / Maisha Yangu entity (pending ODPC registration, §16.3 open item).
- **Purpose:** personal-life tracking and assistance across finance, health, cycle, fitness,
  nutrition, hydration, sleep, mental wellness, habits and goals, for the data subject's own use.
- **Data subjects:** adult (18+) users in Kenya at launch.
- **Categories of personal data processed:** see `docs/architecture/data_model.md`. Includes
  ordinary personal data (name, phone, preferences) and sensitive personal data under the Data
  Protection Act — health status, reproductive health (cycle), financial data.
- **Lawful basis:** explicit, granular consent per category, recorded in `consent_records` with
  version and timestamp; revocable at any time (§4.1, §13.2).

## 2. Necessity and proportionality

- Each module is opt-in; nothing sensitive is collected before its purpose is explained and
  consent is captured (§4.1 acceptance criteria).
- Data minimisation: no field is collected "for later" — every column in the data model traces to
  a feature in this spec (§13.2).
- Cross-module insights require their own minimum-data thresholds and are correlational only, never
  presented as causal (§12.3) — this limits the risk of the DPIA's biggest concern, inference of
  sensitive status from combined data.
- Cycle data defaults to local-only storage and is excluded from cross-module insights and from the
  AI's context unless the user gives separate, explicit consent (§8, §12.1).
- Journal data is end-to-end encrypted client-side; the server never holds plaintext (§16.3 #4).

## 3. Risks identified and mitigations

| Risk | Likelihood | Impact | Mitigation |
| --- | --- | --- | --- |
| Re-identification via combined finance + health patterns | Medium | High | Insights are aggregate/correlational with minimum-data thresholds (§12.3); no targeted advertising, no ad SDKs (§13.2) |
| Sensitive data processed outside Kenya without a lawful cross-border basis | Medium (depends on AI provider/server location) | High | No real sensitive data leaves the device/server until a consent flow + provider contract with zero-retention terms is confirmed (§16.3 #5, #6) |
| Health data processed without a healthcare provider / privileged professional in the loop | Medium | High | Medical lead / advisory board structure pending legal advice (§16.3 #10); until resolved, health/cycle/mental-wellness content stays in draft, gated from real users |
| Shared-device exposure (family phone) | Medium | Medium | Discreet mode, notification privacy settings, app lock, `FLAG_SECURE` (§4.2, §13.5) |
| Data breach of financial or health records | Low–Medium | High | Encryption in transit/at rest, RLS-equivalent server authorization, rate limiting, incident-response runbook, breach notification process (§13.2) |
| Over-retention of sensitive data | Medium | Medium | Documented retention schedule per data category; deletion propagates to backups within the stated retention period (§13.2) |
| Children's data collected despite the age gate | Low | High | Hard 18+ age gate at onboarding, blocking rather than degrading (§16.3 #1) |

## 4. Data subject rights supported by the build

Access, correction, deletion, objection and portability — implemented as: in-app data export
(JSON/CSV/PDF), account deletion with clear scope explanation, consent review and revocation screen,
and edit/delete on every logged record (§13.2, §13.3).

## 5. Outstanding items before this DPIA can be finalised

- Confirm server/backup physical location and the cross-border transfer basis for any off-site
  backup or AI provider (§16.3 #5).
- Confirm the AI provider's data-retention and training-use terms in writing (§16.3 #6).
- Confirm the medical-lead/advisory structure under which health data is processed (§16.3 #10).
- ODPC registration as a data controller, and Digital Health Agency notification within 7 days of
  that registration (§13.1).
- Legal sign-off on this document as a whole.

## 6. Review cadence

Re-reviewed whenever a new sensitive-data integration, AI capability, or cross-module insight is
added — not just once before launch.
