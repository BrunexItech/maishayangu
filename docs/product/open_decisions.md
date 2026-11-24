# Open Decisions — Resolutions

Source: Master Build Spec §16.3. Per the product owner's instruction (2026-11-24), the agent adopts
the spec's **default recommendation** for every item below so the build can proceed without blocking
on individual sign-off. Each resolution is written down so it can be revisited — none of these are
silently assumed.

| # | Decision | Resolution adopted | Status |
| --- | --- | --- | --- |
| 1 | Minimum age | **18+ only at launch.** Hard age gate at onboarding (date-of-birth check); under-18 sign-up is blocked, not degraded. | Adopted (default) |
| 2 | Cycle module timing | **Phase 2** for the feature. Its data model (cycle_logs, cycle_symptoms as a separate, stricter-RLS schema) is designed in Phase 0/foundations so later phases don't need a migration rework. | Adopted (default) |
| 3 | Cycle data storage | **Local-only by default**, opt-in end-to-end-encrypted cloud backup. Cycle tables never sync to the server unless the user explicitly turns backup on. | Adopted (default) |
| 4 | Journal encryption | **Client-side (end-to-end).** Journal entries are encrypted on-device before upload; the server stores ciphertext only. The AI reads a journal entry only when the user explicitly shares that entry in a conversation turn. | Adopted (default) |
| 5 | Server and backup location | **Founder's own server; location to be confirmed with legal before any production sensitive-data write.** Until confirmed, all environments are treated as staging and seeded with synthetic data only. This blocks real user data ingestion, not development. | Adopted (default) — **blocking item, see below** |
| 6 | AI provider | **Zero-retention contract, pseudonymised context**, provider left as a swappable config (`AI_PROVIDER` env var) behind the orchestration layer so the final choice doesn't change calling code. No provider is wired to send real user data until a provider contract with zero-retention/no-training terms is in hand. | Adopted (default) — **blocking item for AI feature going live with real data** |
| 7 | Subscription billing | **Store billing (Play/App Store) for in-app purchase of Maisha Plus, Daraja STK Push kept available for web/M-Pesa-direct checkout.** Entitlements service is provider-agnostic. Final legal confirmation of store policy required before Phase 2 ships. | Adopted (default) |
| 8 | M-Pesa statement import UX | **User unlocks the PDF themselves before upload; the app never asks for, stores or transmits the PDF password.** | Adopted (default) |
| 9 | Pregnancy and menopause pathways | **Out of scope for the first cycle release** (Phase 2 Mzunguko ships without these pathways). Data model leaves room to add them later without a breaking migration. | Adopted (default) |
| 10 | Medical lead structure | **Advisory board** placeholder until the founder engages a clinician/partner clinic. No health, cycle or mental-wellness content/thresholds ships to real users until sign-off is recorded in `docs/clinical_signoff/`. | Adopted (default) — **blocking item, see below** |
| 11 | Brand name and trademark | Not resolvable by the agent (requires a KIPI/trademark and app-store name search). Flagged for the founder to run before public store listing. | **Unresolved — founder action required** |
| 12 | Medical-device status | **Stay a wellness tool**, not software-as-a-medical-device. All health/cycle copy is written to the non-diagnostic rules in spec §7–§8 to keep this true; confirm with the Pharmacy and Poisons Board before any claim changes. | Adopted (default) |
| 13 | Package name (§15.5) | Decided once, never changed | **`com.maishayangu.app`** — set in `maisha_yangu/android/app/build.gradle` (namespace + applicationId) and the iOS bundle identifier. Adopted 2026-11-24 |

## What "adopted (default)" unblocks vs. what it doesn't

Adopting these defaults lets the agent build the **software** end to end: schema, screens, business logic,
tests, API, security hardening. It does **not** satisfy the real-world blocking items below, which are outside
an engineering agent's authority and are tracked here so they aren't lost:

- **ODPC registration** as a data controller (§13.1) — founder/legal action.
- **Digital Health Agency notification** within 7 days of ODPC registration (§13.1) — founder action.
- **Clinician sign-off** on every health/cycle/mental-wellness threshold and message (§7, §8, §10) — must happen before those modules go live with real users, even though the code and content drafts will exist.
- **Legal confirmation of server/backup location and cross-border data transfer basis** (§13.1 s.49/s.50) before any real sensitive data is stored or sent to an AI provider outside Kenya.
- **Trademark/brand search** (#11 above).
- **External penetration test** before public release (§13.5, §15.4).
- **Store billing policy confirmation** (#7) before Phase 2 subscription launch.

The build will carry a visible `docs/dpia/`, `docs/clinical_signoff/`, and `docs/security/` trail precisely so
these items have somewhere to be recorded once the founder completes them, per §16.1 rule 9 ("ask for approval
before major product, data, security or architecture decisions that change scope") and §16.4 (definition of done).
