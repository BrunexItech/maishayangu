/**
 * Health Intelligence / Trend Detection — extends the §7.1 bp/glucose
 * `detectHighTrend` pattern (thresholds.ts) to the other logged metrics
 * (weight, sleep duration, activity minutes, mood) that don't have a
 * clinical "band" to threshold against. These are purely descriptive
 * (direction + magnitude over the user's own two most recent windows),
 * never diagnostic and never a fabricated score — same ethos as
 * fitness/workout_recommendations.dart's "no scoring model" rule and
 * thresholds.ts's "never alarming" weight/waist classification.
 *
 * Every function requires a minimum number of data points in BOTH the
 * recent and prior window before reporting anything — with too little
 * data the honest answer is "not enough data yet", not a trend.
 */

export type TrendDirection = "increasing" | "decreasing" | "stable";

export interface DescriptiveTrendResult {
  hasEnoughData: boolean;
  direction: TrendDirection | null;
  recentAverage: number | null;
  priorAverage: number | null;
  /** Fraction change from prior to recent, e.g. 0.15 = 15% higher. Null when there isn't enough data. */
  changeFraction: number | null;
}

const MIN_POINTS_PER_WINDOW = 3;
const STABLE_THRESHOLD_FRACTION = 0.1; // smaller than a 10% swing reads as "stable", not a direction

function windowedTrend(recentValues: number[], priorValues: number[]): DescriptiveTrendResult {
  if (recentValues.length < MIN_POINTS_PER_WINDOW || priorValues.length < MIN_POINTS_PER_WINDOW) {
    return { hasEnoughData: false, direction: null, recentAverage: null, priorAverage: null, changeFraction: null };
  }
  const recentAverage = recentValues.reduce((a, b) => a + b, 0) / recentValues.length;
  const priorAverage = priorValues.reduce((a, b) => a + b, 0) / priorValues.length;
  const changeFraction = priorAverage === 0 ? 0 : (recentAverage - priorAverage) / priorAverage;
  const direction: TrendDirection =
    Math.abs(changeFraction) < STABLE_THRESHOLD_FRACTION ? "stable" : changeFraction > 0 ? "increasing" : "decreasing";
  return { hasEnoughData: true, direction, recentAverage, priorAverage, changeFraction };
}

/** Splits timestamped values into the last 7 days vs the 7 days before that, relative to `now`. */
function splitIntoWindows(entries: { value: number; at: Date }[], now: Date): { recent: number[]; prior: number[] } {
  const sevenDaysMs = 7 * 24 * 60 * 60 * 1000;
  const recentCutoff = new Date(now.getTime() - sevenDaysMs);
  const priorCutoff = new Date(now.getTime() - 2 * sevenDaysMs);
  const recent = entries.filter((e) => e.at >= recentCutoff && e.at <= now).map((e) => e.value);
  const prior = entries.filter((e) => e.at >= priorCutoff && e.at < recentCutoff).map((e) => e.value);
  return { recent, prior };
}

export function computeWeightTrend(readings: { kg: number; measuredAt: Date }[], now: Date = new Date()): DescriptiveTrendResult {
  const { recent, prior } = splitIntoWindows(readings.map((r) => ({ value: r.kg, at: r.measuredAt })), now);
  return windowedTrend(recent, prior);
}

export function computeSleepDurationTrend(
  nights: { durationMinutes: number; wakeDate: Date }[],
  now: Date = new Date(),
): DescriptiveTrendResult {
  const { recent, prior } = splitIntoWindows(nights.map((n) => ({ value: n.durationMinutes, at: n.wakeDate })), now);
  return windowedTrend(recent, prior);
}

export function computeMoodTrend(entries: { scaleValue: number; occurredAt: Date }[], now: Date = new Date()): DescriptiveTrendResult {
  const { recent, prior } = splitIntoWindows(entries.map((e) => ({ value: e.scaleValue, at: e.occurredAt })), now);
  return windowedTrend(recent, prior);
}

/** Activity trend compares TOTAL minutes per window (not an average per session) — more sessions this week than last is itself the signal. */
export function computeActivityMinutesTrend(
  logs: { durationMinutes: number; occurredAt: Date }[],
  now: Date = new Date(),
): DescriptiveTrendResult {
  const sevenDaysMs = 7 * 24 * 60 * 60 * 1000;
  const recentCutoff = new Date(now.getTime() - sevenDaysMs);
  const priorCutoff = new Date(now.getTime() - 2 * sevenDaysMs);
  const recentDays = new Set<string>();
  const priorDays = new Set<string>();
  let recentTotal = 0;
  let priorTotal = 0;
  for (const log of logs) {
    const dayKey = log.occurredAt.toISOString().slice(0, 10);
    if (log.occurredAt >= recentCutoff && log.occurredAt <= now) {
      recentTotal += log.durationMinutes;
      recentDays.add(dayKey);
    } else if (log.occurredAt >= priorCutoff && log.occurredAt < recentCutoff) {
      priorTotal += log.durationMinutes;
      priorDays.add(dayKey);
    }
  }
  // Minutes totals, not per-entry averages, so the "≥3 points" minimum here
  // means ≥3 distinct active days per window, not ≥3 log rows.
  if (recentDays.size < MIN_POINTS_PER_WINDOW || priorDays.size < MIN_POINTS_PER_WINDOW) {
    return { hasEnoughData: false, direction: null, recentAverage: null, priorAverage: null, changeFraction: null };
  }
  const changeFraction = priorTotal === 0 ? 0 : (recentTotal - priorTotal) / priorTotal;
  const direction: TrendDirection =
    Math.abs(changeFraction) < STABLE_THRESHOLD_FRACTION ? "stable" : changeFraction > 0 ? "increasing" : "decreasing";
  return { hasEnoughData: true, direction, recentAverage: recentTotal, priorAverage: priorTotal, changeFraction };
}
