import { describe, expect, it } from "vitest";
import {
  evaluateSleepVsSpendingPattern,
  habitCompletionPercent,
  loggingConsistencyPercent,
  sleepRegularityLabel,
  type DailySleep,
  type DailySpending,
} from "./domain.js";

describe("Life Pulse (§12.2: explainable indicators, no hidden life score)", () => {
  it("logging consistency is a plain percentage of days logged", () => {
    expect(loggingConsistencyPercent(7, 7)).toBe(100);
    expect(loggingConsistencyPercent(0, 7)).toBe(0);
    expect(loggingConsistencyPercent(3, 7)).toBe(43);
  });

  it("habit completion is null rather than 0 when there's no data, so it never reads as a failure", () => {
    expect(habitCompletionPercent(0, 0)).toBeNull();
  });

  it("habit completion ignores days with no logs at all, only done vs skipped", () => {
    expect(habitCompletionPercent(5, 5)).toBe(50);
    expect(habitCompletionPercent(4, 1)).toBe(80);
  });

  it("sleep regularity labels low variance as regular", () => {
    expect(sleepRegularityLabel(30)).toBe("regular");
  });

  it("sleep regularity labels high variance as variable", () => {
    expect(sleepRegularityLabel(150)).toBe("variable");
  });
});

describe("cross-module insight (§12.3: co-occurrence, never causation)", () => {
  // 2026-11-01 is a Sunday, giving clean weekly boundaries for the span math.
  function dates(startDay: number, count: number): string[] {
    return Array.from({ length: count }, (_, i) => `2026-11-${String(startDay + i).padStart(2, "0")}`);
  }

  it("reports not enough data when fewer than 6 days have both signals", () => {
    const days = dates(1, 5);
    const sleep: DailySleep[] = days.map((date) => ({ date, durationMinutes: 300 }));
    const spending: DailySpending[] = days.map((date) => ({ date, amountMinor: 1000 }));
    const result = evaluateSleepVsSpendingPattern(sleep, spending);
    expect(result.hasEnoughData).toBe(false);
    expect(result.pairedDays).toBe(5);
  });

  it("reports not enough data when the paired days don't span at least 3 weeks, even with 6+ pairs", () => {
    const days = dates(1, 6); // 6 consecutive days — under 2 weeks
    const sleep: DailySleep[] = days.map((date) => ({ date, durationMinutes: 300 }));
    const spending: DailySpending[] = days.map((date) => ({ date, amountMinor: 1000 }));
    const result = evaluateSleepVsSpendingPattern(sleep, spending);
    expect(result.hasEnoughData).toBe(false);
    expect(result.weeksSpanned).toBe(1);
  });

  it("reports not enough data when one bucket has fewer than 2 days, even if the total and span are enough", () => {
    const days = dates(1, 20); // spans 3 weeks
    const sleep: DailySleep[] = days.map((date, i) => ({ date, durationMinutes: i === 0 ? 300 : 420 })); // only 1 short-sleep day
    const spending: DailySpending[] = days.map((date) => ({ date, amountMinor: 1000 }));
    const result = evaluateSleepVsSpendingPattern(sleep, spending);
    expect(result.hasEnoughData).toBe(false);
    expect(result.shortSleepDayCount).toBe(1);
  });

  it("finds no notable pattern when spending is the same every day regardless of sleep bucket", () => {
    const days = dates(1, 20);
    const sleep: DailySleep[] = days.map((date, i) => ({ date, durationMinutes: i % 2 === 0 ? 300 : 420 }));
    const spending: DailySpending[] = days.map((date) => ({ date, amountMinor: 1000 }));
    const result = evaluateSleepVsSpendingPattern(sleep, spending);
    expect(result.hasEnoughData).toBe(true);
    expect(result.hasPattern).toBe(false);
    expect(result.percentHigher).toBeNull();
  });

  it("finds a notable pattern and computes the percent-higher figure correctly", () => {
    const days = dates(1, 20);
    const sleep: DailySleep[] = days.map((date, i) => ({ date, durationMinutes: i % 2 === 0 ? 300 : 420 }));
    // short-sleep days (even index) spend 1400, normal days spend 1000 -> 40% higher, matching §12.3's own example
    const spending: DailySpending[] = days.map((date, i) => ({ date, amountMinor: i % 2 === 0 ? 1400 : 1000 }));
    const result = evaluateSleepVsSpendingPattern(sleep, spending);
    expect(result.hasEnoughData).toBe(true);
    expect(result.hasPattern).toBe(true);
    expect(result.percentHigher).toBe(40);
    expect(result.shortSleepAvgMinor).toBe(1400);
    expect(result.normalSleepAvgMinor).toBe(1000);
    expect(result.earliestDate).toBe(days[0]);
    expect(result.latestDate).toBe(days[days.length - 1]);
  });

  it("never reports a pattern in the opposite direction (normal-sleep days spending more)", () => {
    const days = dates(1, 20);
    const sleep: DailySleep[] = days.map((date, i) => ({ date, durationMinutes: i % 2 === 0 ? 300 : 420 }));
    const spending: DailySpending[] = days.map((date, i) => ({ date, amountMinor: i % 2 === 0 ? 1000 : 1400 }));
    const result = evaluateSleepVsSpendingPattern(sleep, spending);
    expect(result.hasPattern).toBe(false);
  });
});
