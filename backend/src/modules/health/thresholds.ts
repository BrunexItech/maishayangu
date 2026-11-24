/**
 * DRAFT reference thresholds — spec §7.1 table, reproduced exactly as given
 * in the Master Build Spec. These are explicitly marked in the spec as
 * "for clinician review; NOT final" and MUST be reviewed and signed off by a
 * qualified Kenyan clinician before any release reaches real users — see
 * docs/clinical_signoff/ (empty until that sign-off exists) and
 * docs/product/open_decisions.md #10. Do not change a number here without
 * updating the spec reference and this comment.
 *
 * Language rules (§7.1, non-negotiable):
 * - Never diagnostic ("in the high range", never "you have hypertension").
 * - A single reading never produces a diagnosis-like message.
 * - A single EXTREME reading DOES trigger an immediate safety/urgent-care
 *   message — that is a safety instruction, not a diagnosis, and "never
 *   delay urgent care" means it fires on the first qualifying reading, not
 *   after a trend.
 * - A milder "raised/high" trend nudge ("consider a check-up") needs 3 or
 *   more high readings across 2 or more distinct days — see detectTrend().
 */

export const EMERGENCY_NUMBERS = {
  nationalEmergency: "999 or 112",
  redCross: "Kenya Red Cross toll-free 1199",
} as const;

export type MeasurementType = "bp" | "glucose" | "spo2" | "temperature" | "weight" | "waist" | "heart_rate";
export type GlucoseContext = "fasting" | "before_meal" | "after_meal" | "random" | "bedtime";
export type Band = "low" | "typical" | "raised" | "high";

export interface ClassificationResult {
  band: Band;
  /** True only for the single-reading emergency triggers in §7.1 — fires immediately, never waits for a trend. */
  emergency: boolean;
  /** Plain-language, non-diagnostic. Null when the reading is typical and nothing needs saying. */
  message: string | null;
}

/** BP input is systolic/diastolic together, per §7.1 ("Below 120/80 normal; ... 140/90 or above high"). */
export function classifyBloodPressure(systolic: number, diastolic: number): ClassificationResult {
  if (systolic >= 180 || diastolic >= 120) {
    return {
      band: "high",
      emergency: true,
      message: `This reading is very high. Please seek medical care today. If you also have chest pain, a severe headache, vision change or weakness, go to emergency care now — call ${EMERGENCY_NUMBERS.nationalEmergency} or contact ${EMERGENCY_NUMBERS.redCross}.`,
    };
  }
  if (systolic >= 140 || diastolic >= 90) {
    return { band: "high", emergency: false, message: "This reading is in a high range." };
  }
  if (systolic >= 120 || diastolic >= 80) {
    return { band: "raised", emergency: false, message: "This reading is in a raised range." };
  }
  return { band: "typical", emergency: false, message: null };
}

/** §7.1: fasting ranges differ from random; "Random glucose (mmol/L): 11.1 or above high". */
export function classifyGlucose(mmolPerL: number, context: GlucoseContext): ClassificationResult {
  // Below-3.9 low-sugar guidance applies regardless of context (spec gives one low-sugar row).
  if (mmolPerL < 3.0) {
    return {
      band: "low",
      emergency: true,
      message: `This reading is very low. If you feel confused or unwell, get urgent care now — call ${EMERGENCY_NUMBERS.nationalEmergency}.`,
    };
  }
  if (mmolPerL < 3.9) {
    return { band: "low", emergency: false, message: "This reading is low. Consider following your low-sugar guidance." };
  }
  if (mmolPerL >= 16.7) {
    return {
      band: "high",
      emergency: true,
      message: `This reading is very high. If you are vomiting or drowsy, get urgent care now — call ${EMERGENCY_NUMBERS.nationalEmergency}.`,
    };
  }

  if (context === "random") {
    return mmolPerL >= 11.1
      ? { band: "high", emergency: false, message: "This reading is in a high range." }
      : { band: "typical", emergency: false, message: null };
  }

  // fasting / before_meal / after_meal / bedtime use the fasting-style bands (spec gives one fasting table).
  if (mmolPerL >= 7.0) return { band: "high", emergency: false, message: "This reading is in a high range." };
  if (mmolPerL >= 5.6) return { band: "raised", emergency: false, message: "This reading is in a raised range." };
  return { band: "typical", emergency: false, message: null };
}

export function classifySpo2(percent: number): ClassificationResult {
  if (percent < 88) {
    return {
      band: "low",
      emergency: true,
      message: `This reading is very low. If you're breathless, get emergency care now — call ${EMERGENCY_NUMBERS.nationalEmergency}.`,
    };
  }
  if (percent < 92) {
    return {
      band: "low",
      emergency: true,
      message: `This reading is low. Please seek care — call ${EMERGENCY_NUMBERS.nationalEmergency} if it doesn't improve.`,
    };
  }
  if (percent < 95) return { band: "raised", emergency: false, message: "This reading is slightly below the typical range." };
  return { band: "typical", emergency: false, message: null };
}

export function classifyTemperature(celsius: number): ClassificationResult {
  if (celsius >= 39.5) {
    return {
      band: "high",
      emergency: true,
      message: `This is a high fever. If you notice other danger signs, seek care now — call ${EMERGENCY_NUMBERS.nationalEmergency}.`,
    };
  }
  if (celsius >= 38) return { band: "high", emergency: false, message: "This is a fever. Consider fever guidance and rest." };
  if (celsius < 36.1) return { band: "low", emergency: false, message: "This reading is below the typical range." };
  return { band: "typical", emergency: false, message: null };
}

/** §7.1: BMI/waist always neutral wording, never alarm messaging. */
export function classifyWeightOrWaist(): ClassificationResult {
  return { band: "typical", emergency: false, message: null };
}

export interface TrendPoint {
  band: Band;
  occurredOnDate: string; // YYYY-MM-DD, local date
}

/**
 * §7.1: "Trend messages need repeated readings (e.g. 3 or more high readings
 * across 2 or more days, suggesting a check-up)." Never names a condition.
 */
export function detectHighTrend(points: TrendPoint[]): boolean {
  const highPoints = points.filter((p) => p.band === "high" || p.band === "low");
  const distinctDays = new Set(highPoints.map((p) => p.occurredOnDate));
  return highPoints.length >= 3 && distinctDays.size >= 2;
}

export const TREND_MESSAGE = "A few of your recent readings have been outside the typical range. Consider speaking to a health worker.";
