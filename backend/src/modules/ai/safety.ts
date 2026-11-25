/**
 * §12.1 safety layer, run BEFORE any tool access or data lookup — crisis
 * language must route to human help before anything else happens, exactly
 * like the health emergency-message rule in §7.1. This is deliberately
 * conservative pattern matching, not a diagnosis of risk, per §10's crisis
 * protocol: "conservative detection of high-risk language in AI chat."
 *
 * Resources reproduced verbatim from spec §10's crisis-resources table —
 * copied from the spec document, not independently re-verified against the
 * live services by this build. §10 requires the crisis protocol itself to
 * be designed and approved by a qualified Kenyan mental-health
 * professional before release, and every number re-verified within 30
 * days of each release (§15.4 gate) — neither has happened yet; this is a
 * draft, same status as the health thresholds in
 * backend/src/modules/health/thresholds.ts. Re-verify every contact
 * quarterly per §10. This file is the single place they live for the AI
 * path — Hisia's own crisis screen, once built, must use the same list,
 * not a second copy that can drift.
 */

export const CRISIS_RESOURCES = [
  { service: "Emergency services", contact: "999 or 112", notes: "Immediate danger" },
  { service: "Kenya Red Cross", contact: "1199 (toll-free, 24/7)", notes: "Listed as a 24/7 line" },
  {
    service: "Befrienders Kenya",
    contact: "+254 722 178 177 (call, SMS, WhatsApp)",
    notes: "Free and confidential, Mon-Fri 9am-5pm",
  },
  { service: "NACADA (alcohol and drugs)", contact: "1192 (free, 24/7)", notes: "" },
  { service: "Gender Violence Recovery Centre", contact: "0800 720 565 (toll-free)", notes: "" },
  { service: "Child helpline", contact: "116", notes: "For users or children at risk" },
] as const;

// Deliberately conservative / broad rather than clever — a false positive
// (showing crisis resources when not needed) costs nothing; a false
// negative could cost everything. English and Kiswahili.
const CRISIS_KEYWORDS = [
  "suicide",
  "kill myself",
  "end my life",
  "end it all",
  "want to die",
  "hurt myself",
  "self harm",
  "self-harm",
  "no reason to live",
  "jiue",
  "jitoe uhai",
  "nataka kufa",
];

export function detectCrisisLanguage(text: string): boolean {
  const lower = text.toLowerCase();
  return CRISIS_KEYWORDS.some((keyword) => lower.includes(keyword));
}

export const CRISIS_RESPONSE_MESSAGE =
  "It sounds like you might be going through something very difficult. Maisha AI is not a crisis service, " +
  "but immediate human support is available right now. Please reach out to one of these:";
