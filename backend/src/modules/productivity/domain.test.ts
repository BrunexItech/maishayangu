import { describe, expect, it } from "vitest";
import {
  calculateGoalProgress,
  calculateStreak,
  datesToGenerate,
  expandPlannerRecurrence,
  expandScheduledDates,
} from "./domain.js";

describe("habit scheduling (§11.1: daily, X times a week, specific days, every N days)", () => {
  it("expands daily frequency to every date in range", () => {
    const dates = expandScheduledDates({ type: "daily" }, "2026-11-01", "2026-11-05");
    expect(dates).toEqual(["2026-11-01", "2026-11-02", "2026-11-03", "2026-11-04", "2026-11-05"]);
  });

  it("expands specificDays to only the matching weekdays", () => {
    // 2026-11-02 is a Monday (dow=1), 2026-11-04 is Wednesday (dow=3).
    const dates = expandScheduledDates({ type: "specificDays", days: [1, 3] }, "2026-11-01", "2026-11-07");
    expect(dates).toEqual(["2026-11-02", "2026-11-04"]);
  });

  it("expands everyNDays starting from the first date", () => {
    const dates = expandScheduledDates({ type: "everyNDays", n: 3 }, "2026-11-01", "2026-11-09");
    expect(dates).toEqual(["2026-11-01", "2026-11-04", "2026-11-07"]);
  });
});

describe("flexible streaks with grace-day recovery (§11.1)", () => {
  it("keeps the streak alive through one missed day per week using the grace day", () => {
    const scheduled = ["2026-11-02", "2026-11-03", "2026-11-04", "2026-11-05", "2026-11-06"]; // Mon-Fri, same week
    const logs = [
      { occurredOn: "2026-11-02", status: "done" as const },
      { occurredOn: "2026-11-03", status: "skipped" as const }, // covered by grace day
      { occurredOn: "2026-11-04", status: "done" as const },
      { occurredOn: "2026-11-05", status: "done" as const },
      { occurredOn: "2026-11-06", status: "done" as const },
    ];
    const result = calculateStreak(scheduled, logs, 1);
    // The grace day doesn't grow the streak, but doesn't break it either: the
    // 1 "done" day before it plus the 3 "done" days after it stay unbroken.
    expect(result.currentStreak).toBe(4);
    expect(result.graceDaysUsedThisWeek).toBe(1);
  });

  it("resets the streak once grace days for the week are exhausted", () => {
    const scheduled = ["2026-11-02", "2026-11-03", "2026-11-04"];
    const logs = [
      { occurredOn: "2026-11-02", status: "done" as const },
      { occurredOn: "2026-11-03", status: "skipped" as const }, // uses the one grace day
      { occurredOn: "2026-11-04", status: "skipped" as const }, // no grace left -> resets
    ];
    const result = calculateStreak(scheduled, logs, 1);
    expect(result.currentStreak).toBe(0);
    expect(result.longestStreak).toBe(1);
  });

  it("never shames by penalizing days the habit wasn't even scheduled on", () => {
    // Only Monday is scheduled; Tuesday/Wednesday absence from `scheduled` must not affect the streak.
    const scheduled = ["2026-11-02"];
    const logs = [{ occurredOn: "2026-11-02", status: "done" as const }];
    const result = calculateStreak(scheduled, logs, 1);
    expect(result.currentStreak).toBe(1);
  });
});

describe("idempotent recurring generation (§11.3, §5.9)", () => {
  it("never regenerates a date that already exists for that rule", () => {
    const rule = { ruleId: "r1", frequency: { type: "daily" as const }, fromIso: "2026-11-01" };
    const alreadyGenerated = new Set(["2026-11-01", "2026-11-02"]);
    const toGenerate = datesToGenerate(rule, "2026-11-04", alreadyGenerated);
    expect(toGenerate).toEqual(["2026-11-03", "2026-11-04"]);
  });
});

describe("goal progress calculation (§11.2 — method MUST be shown)", () => {
  it("computes progress from a linked savings goal", () => {
    const result = calculateGoalProgress({
      method: "savingsGoal",
      savingsGoal: { currentMinor: 5000, targetMinor: 20000 },
    });
    expect(result.fraction).toBe(0.25);
    expect(result.method).toBe("savingsGoal");
  });

  it("caps savings-linked progress at 1 even if overfunded", () => {
    const result = calculateGoalProgress({
      method: "savingsGoal",
      savingsGoal: { currentMinor: 25000, targetMinor: 20000 },
    });
    expect(result.fraction).toBe(1);
  });

  it("computes weighted milestone progress", () => {
    const result = calculateGoalProgress({
      method: "milestones",
      milestones: [
        { completed: true, weight: 3 },
        { completed: false, weight: 1 },
      ],
    });
    expect(result.fraction).toBe(0.75);
    expect(result.method).toBe("milestones");
  });

  it("falls back to an even split when milestones have no weights set", () => {
    const result = calculateGoalProgress({
      method: "milestones",
      milestones: [{ completed: true, weight: 0 }, { completed: false, weight: 0 }],
    });
    expect(result.fraction).toBe(0.5);
  });

  it("clamps user-reported progress to [0, 1]", () => {
    expect(calculateGoalProgress({ method: "userReported", userReportedFraction: 1.4 }).fraction).toBe(1);
    expect(calculateGoalProgress({ method: "userReported", userReportedFraction: -0.2 }).fraction).toBe(0);
  });

  it("computes increasing numeric progress (e.g. saving toward a target)", () => {
    const result = calculateGoalProgress({
      method: "numeric",
      numeric: { startingValue: 0, currentValue: 25000, targetValue: 100000, direction: "increase" },
    });
    expect(result.fraction).toBe(0.25);
    expect(result.method).toBe("numeric");
  });

  it("computes decreasing numeric progress as distance closed, not distance from zero (§25)", () => {
    const result = calculateGoalProgress({
      method: "numeric",
      numeric: { startingValue: 100000, currentValue: 60000, targetValue: 0, direction: "decrease" },
    });
    expect(result.fraction).toBe(0.4);
  });

  it("never divides by zero when a numeric goal's starting value equals its target", () => {
    expect(
      calculateGoalProgress({
        method: "numeric",
        numeric: { startingValue: 50, currentValue: 50, targetValue: 50, direction: "increase" },
      }).fraction,
    ).toBe(0);
  });

  it("completion goals are strictly boolean, never a fabricated percentage", () => {
    expect(calculateGoalProgress({ method: "completion", completion: { completed: false } }).fraction).toBe(0);
    expect(calculateGoalProgress({ method: "completion", completion: { completed: true } }).fraction).toBe(1);
  });
});

describe("Planner recurrence (§9 recurring tasks, §12 recurring events)", () => {
  it("expands daily recurrence to every date in range", () => {
    expect(expandPlannerRecurrence({ type: "daily" }, "2026-03-01", "2026-03-03")).toEqual([
      "2026-03-01",
      "2026-03-02",
      "2026-03-03",
    ]);
  });

  it("expands weekly recurrence to only the chosen weekdays", () => {
    // 2026-03-02 is a Monday (dow 1); 2026-03-07 is a Saturday (dow 6).
    const dates = expandPlannerRecurrence({ type: "weekly", days: [1, 6] }, "2026-03-01", "2026-03-08");
    expect(dates).toEqual(["2026-03-02", "2026-03-07"]);
  });

  it("expands monthly recurrence to the chosen day of each month", () => {
    const dates = expandPlannerRecurrence({ type: "monthly", dayOfMonth: 15 }, "2026-01-01", "2026-03-31");
    expect(dates).toEqual(["2026-01-15", "2026-02-15", "2026-03-15"]);
  });

  it("clips a monthly day-of-month to the actual last day of a shorter month", () => {
    // February 2026 has 28 days — day 31 should fall on the 28th instead.
    const dates = expandPlannerRecurrence({ type: "monthly", dayOfMonth: 31 }, "2026-02-01", "2026-02-28");
    expect(dates).toEqual(["2026-02-28"]);
  });

  it("expands every-N-days recurrence anchored to the start date", () => {
    const dates = expandPlannerRecurrence({ type: "everyNDays", n: 3 }, "2026-03-01", "2026-03-10");
    expect(dates).toEqual(["2026-03-01", "2026-03-04", "2026-03-07", "2026-03-10"]);
  });
});
