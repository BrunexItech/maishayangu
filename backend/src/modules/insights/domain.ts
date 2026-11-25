/**
 * §12.2 Life Pulse — pure calculations only, no DB access, so the rules
 * ("missing data is never treated as failure", "explain every indicator")
 * are testable without a live Postgres instance. The router (router.ts)
 * does all the querying and calls these with the raw counts.
 */

export function loggingConsistencyPercent(loggedDays: number, totalDays: number): number {
  if (totalDays <= 0) return 0;
  return Math.round((loggedDays / totalDays) * 100);
}

/** null means "not enough data" — never 0, which would read as a judgment. */
export function habitCompletionPercent(done: number, skipped: number): number | null {
  const total = done + skipped;
  if (total === 0) return null;
  return Math.round((done / total) * 100);
}

/**
 * §12.2 "sleep regularity" is its own indicator, distinct from logging
 * consistency — it's about how much bedtime/duration varies, not whether
 * sleep was logged at all. A plain regular/variable label avoids showing a
 * raw minutes number that could read as a diagnostic score.
 */
export function sleepRegularityLabel(stdDevMinutes: number): "regular" | "variable" {
  return stdDevMinutes < 90 ? "regular" : "variable";
}

export interface DailySleep {
  date: string; // yyyy-mm-dd
  durationMinutes: number;
}

export interface DailySpending {
  date: string; // yyyy-mm-dd
  amountMinor: number;
}

export interface SleepSpendingPattern {
  hasEnoughData: boolean;
  hasPattern: boolean;
  pairedDays: number;
  weeksSpanned: number;
  shortSleepThresholdMinutes: number;
  shortSleepDayCount: number;
  normalSleepDayCount: number;
  shortSleepAvgMinor: number | null;
  normalSleepAvgMinor: number | null;
  percentHigher: number | null;
  // §12.3: "every insight shows its date range [and] data used" — the
  // range of the paired days themselves, not an arbitrary fixed window.
  earliestDate: string | null;
  latestDate: string | null;
}

const SHORT_SLEEP_THRESHOLD_MINUTES = 360; // 6 hours — §12.3's own example uses this exact cutoff
const MIN_PAIRED_DAYS = 6; // §12.3: "at least 6 paired data points"
const MIN_WEEKS_SPANNED = 3; // §12.3: "at least 3 weeks of data in both modules"
const MIN_DAYS_PER_BUCKET = 2; // a comparison between two averages needs more than one point per side
const NOTABLE_DIFFERENCE_RATIO = 1.2; // only call out a difference big enough to not just be noise

/**
 * §12.3's own worked example: "In weeks you logged under 6 hours of
 * sleep, your spending on takeaways was 40% higher." This is that exact
 * recipe, generalised from "takeaways" to all expense spending (there is
 * no guaranteed "takeaways" category — every user's categories differ —
 * so narrowing to one category name would be fragile, not more honest).
 *
 * "Co-occurrence, never causation" (§12.3) — this function only ever
 * reports that two things happened on the same days at a different rate;
 * nothing here, and nothing in how its result is worded by the client,
 * may claim one caused the other.
 */
export function evaluateSleepVsSpendingPattern(sleep: DailySleep[], spending: DailySpending[]): SleepSpendingPattern {
  const spendingByDate = new Map(spending.map((s) => [s.date, s.amountMinor]));
  const pairs = sleep
    .filter((s) => spendingByDate.has(s.date))
    .map((s) => ({ date: s.date, durationMinutes: s.durationMinutes, amountMinor: spendingByDate.get(s.date)! }));

  const emptyResult: SleepSpendingPattern = {
    hasEnoughData: false,
    hasPattern: false,
    pairedDays: pairs.length,
    weeksSpanned: 0,
    shortSleepThresholdMinutes: SHORT_SLEEP_THRESHOLD_MINUTES,
    shortSleepDayCount: 0,
    normalSleepDayCount: 0,
    shortSleepAvgMinor: null,
    normalSleepAvgMinor: null,
    percentHigher: null,
    earliestDate: null,
    latestDate: null,
  };
  if (pairs.length < MIN_PAIRED_DAYS) return emptyResult;

  // Date strings are yyyy-mm-dd, so lexicographic min/max is also
  // chronological min/max — no Date parsing needed for this part.
  const sortedDates = pairs.map((p) => p.date).sort();
  const earliestDate = sortedDates[0]!;
  const latestDate = sortedDates[sortedDates.length - 1]!;
  const spanDays = (new Date(latestDate).getTime() - new Date(earliestDate).getTime()) / 86_400_000 + 1;
  const weeksSpanned = Math.ceil(spanDays / 7);
  if (weeksSpanned < MIN_WEEKS_SPANNED) return { ...emptyResult, weeksSpanned, earliestDate, latestDate };

  const shortSleepDays = pairs.filter((p) => p.durationMinutes < SHORT_SLEEP_THRESHOLD_MINUTES);
  const normalSleepDays = pairs.filter((p) => p.durationMinutes >= SHORT_SLEEP_THRESHOLD_MINUTES);
  if (shortSleepDays.length < MIN_DAYS_PER_BUCKET || normalSleepDays.length < MIN_DAYS_PER_BUCKET) {
    return {
      ...emptyResult,
      weeksSpanned,
      earliestDate,
      latestDate,
      shortSleepDayCount: shortSleepDays.length,
      normalSleepDayCount: normalSleepDays.length,
    };
  }

  const average = (items: typeof pairs) => items.reduce((sum, p) => sum + p.amountMinor, 0) / items.length;
  const shortSleepAvg = average(shortSleepDays);
  const normalSleepAvg = average(normalSleepDays);
  const hasPattern = normalSleepAvg > 0 && shortSleepAvg > normalSleepAvg * NOTABLE_DIFFERENCE_RATIO;

  return {
    hasEnoughData: true,
    hasPattern,
    pairedDays: pairs.length,
    weeksSpanned,
    earliestDate,
    latestDate,
    shortSleepThresholdMinutes: SHORT_SLEEP_THRESHOLD_MINUTES,
    shortSleepDayCount: shortSleepDays.length,
    normalSleepDayCount: normalSleepDays.length,
    shortSleepAvgMinor: Math.round(shortSleepAvg),
    normalSleepAvgMinor: Math.round(normalSleepAvg),
    percentHigher: hasPattern ? Math.round(((shortSleepAvg - normalSleepAvg) / normalSleepAvg) * 100) : null,
  };
}
