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
