/**
 * Pure habits/goals/tasks calculations — spec §11. Framework-free so they can
 * be unit-tested directly and ported to the Flutter client domain layer
 * (§14.2 layer 3) without drift.
 */

export type HabitFrequency =
  | { type: "daily" }
  | { type: "timesPerWeek"; count: number }
  | { type: "specificDays"; days: number[] } // 0=Sunday..6=Saturday
  | { type: "everyNDays"; n: number };

export interface HabitLogLike {
  occurredOn: string; // YYYY-MM-DD, user's local date
  status: "done" | "skipped";
}

export interface StreakResult {
  currentStreak: number;
  longestStreak: number;
  graceDaysUsedThisWeek: number;
}

/**
 * §11.1: "flexible streaks with recovery (e.g. one 'grace day' a week)".
 * A missed scheduled day does not break the streak if a grace day is still
 * available that week; otherwise the streak resets. Only applies to days the
 * habit was actually scheduled on — days outside `scheduledDates` are never
 * counted as a miss. `scheduledDates` and `logs` must both be sorted
 * ascending and cover the same local-date range.
 */
export function calculateStreak(scheduledDates: string[], logs: HabitLogLike[], graceDaysPerWeek = 1): StreakResult {
  const logByDate = new Map(logs.map((l) => [l.occurredOn, l.status]));
  let current = 0;
  let longest = 0;
  let graceUsedThisWeek = 0;
  let weekAnchor: string | null = null;

  for (const date of scheduledDates) {
    const weekStart = isoWeekStart(date);
    if (weekAnchor !== weekStart) {
      weekAnchor = weekStart;
      graceUsedThisWeek = 0;
    }

    const status = logByDate.get(date);
    if (status === "done") {
      current += 1;
    } else if (graceUsedThisWeek < graceDaysPerWeek) {
      // Missed or unlogged, but a grace day covers it — streak survives,
      // doesn't grow.
      graceUsedThisWeek += 1;
    } else {
      longest = Math.max(longest, current);
      current = 0;
    }
  }
  longest = Math.max(longest, current);

  return { currentStreak: current, longestStreak: longest, graceDaysUsedThisWeek: graceUsedThisWeek };
}

function isoWeekStart(isoDate: string): string {
  const d = new Date(`${isoDate}T00:00:00Z`);
  const dayOfWeek = d.getUTCDay(); // 0=Sunday
  d.setUTCDate(d.getUTCDate() - dayOfWeek);
  return d.toISOString().slice(0, 10);
}

/** §11.1: expands a frequency rule into the scheduled local dates in [from, to]. */
export function expandScheduledDates(frequency: HabitFrequency, fromIso: string, toIso: string): string[] {
  const dates: string[] = [];
  const start = new Date(`${fromIso}T00:00:00Z`);
  const end = new Date(`${toIso}T00:00:00Z`);
  let cursor = new Date(start);
  let dayCount = 0;

  while (cursor <= end) {
    const iso = cursor.toISOString().slice(0, 10);
    const dow = cursor.getUTCDay();

    switch (frequency.type) {
      case "daily":
        dates.push(iso);
        break;
      case "specificDays":
        if (frequency.days.includes(dow)) dates.push(iso);
        break;
      case "everyNDays":
        if (dayCount % frequency.n === 0) dates.push(iso);
        break;
      case "timesPerWeek":
        // Scheduling exact days is left to the user/UI; here every day in the
        // window is "eligible" and the caller's logged count vs. target
        // determines adherence (handled by callers, not expanded as fixed dates).
        dates.push(iso);
        break;
    }
    cursor.setUTCDate(cursor.getUTCDate() + 1);
    dayCount += 1;
  }
  return dates;
}

export type GoalProgressMethod = "savingsGoal" | "milestones" | "userReported" | "numeric" | "completion";

export interface GoalProgressInput {
  method: GoalProgressMethod;
  savingsGoal?: { currentMinor: number; targetMinor: number };
  milestones?: { completed: boolean; weight: number }[];
  userReportedFraction?: number; // 0..1
  numeric?: { startingValue: number; currentValue: number; targetValue: number; direction: "increase" | "decrease" };
  completion?: { completed: boolean };
}

/**
 * §11.2 progress calculation: savings-linked = saved/target; milestone-linked
 * = completed/total (weighted if weights set); otherwise user-reported.
 * Always returns which method was used, since the spec requires showing it.
 */
export function calculateGoalProgress(input: GoalProgressInput): { fraction: number; method: GoalProgressMethod } {
  switch (input.method) {
    case "savingsGoal": {
      const { currentMinor, targetMinor } = input.savingsGoal!;
      return { fraction: targetMinor > 0 ? Math.min(1, currentMinor / targetMinor) : 0, method: "savingsGoal" };
    }
    case "milestones": {
      const milestones = input.milestones!;
      if (milestones.length === 0) return { fraction: 0, method: "milestones" };
      const totalWeight = milestones.reduce((sum, m) => sum + m.weight, 0);
      if (totalWeight === 0) {
        return { fraction: milestones.filter((m) => m.completed).length / milestones.length, method: "milestones" };
      }
      const completedWeight = milestones.filter((m) => m.completed).reduce((sum, m) => sum + m.weight, 0);
      return { fraction: completedWeight / totalWeight, method: "milestones" };
    }
    case "userReported":
      return { fraction: Math.max(0, Math.min(1, input.userReportedFraction ?? 0)), method: "userReported" };
    // §25: a decreasing goal (e.g. "reduce debt to 0") measures progress as
    // distance closed from the starting value, not distance from zero —
    // using the plain increase formula here would invert the percentage.
    case "numeric": {
      const { startingValue, currentValue, targetValue, direction } = input.numeric!;
      if (direction === "decrease") {
        const span = startingValue - targetValue;
        if (span <= 0) return { fraction: 0, method: "numeric" };
        return { fraction: Math.max(0, Math.min(1, (startingValue - currentValue) / span)), method: "numeric" };
      }
      const span = targetValue - startingValue;
      if (span <= 0) return { fraction: 0, method: "numeric" };
      return { fraction: Math.max(0, Math.min(1, (currentValue - startingValue) / span)), method: "numeric" };
    }
    // Completion goals are boolean by nature (§25 "do not display misleading
    // numerical progress") — fraction is only ever 0 or 1.
    case "completion":
      return { fraction: input.completion!.completed ? 1 : 0, method: "completion" };
  }
}

export interface RecurringTaskRule {
  ruleId: string;
  frequency: HabitFrequency;
  fromIso: string;
}

/**
 * §11.3 / §5.9: idempotent recurring-item generation keyed on (rule id, date)
 * — the caller's persistence layer enforces a unique constraint on that pair,
 * so calling this twice for the same window never produces duplicates. This
 * function just computes which dates SHOULD exist; the repository diffs that
 * against what's already generated.
 */
export function datesToGenerate(rule: RecurringTaskRule, uptoIso: string, alreadyGeneratedIsoDates: Set<string>): string[] {
  const candidates = expandScheduledDates(rule.frequency, rule.fromIso, uptoIso);
  return candidates.filter((d) => !alreadyGeneratedIsoDates.has(d));
}

// --- Planner recurrence (§9 recurring tasks, §12 recurring events) ---------
// A separate shape from HabitFrequency because the Planner spec explicitly
// asks for monthly recurrence, which habits never needed.

export type PlannerRecurrence =
  | { type: "daily" }
  | { type: "weekly"; days: number[] } // 0=Sunday..6=Saturday
  | { type: "monthly"; dayOfMonth: number } // 1-31, clipped to the month's actual last day
  | { type: "everyNDays"; n: number };

/**
 * Expands a Planner recurrence into concrete local dates in [from, to]
 * (inclusive). Used once at creation time to materialize a bounded run of
 * occurrences (§9: "do not create uncontrolled duplicate records" — this is
 * a single batch, not an unbounded background job).
 */
export function expandPlannerRecurrence(recurrence: PlannerRecurrence, fromIso: string, toIso: string): string[] {
  const dates: string[] = [];
  const start = new Date(`${fromIso}T00:00:00Z`);
  const end = new Date(`${toIso}T00:00:00Z`);
  let cursor = new Date(start);
  let dayCount = 0;

  while (cursor <= end) {
    const iso = cursor.toISOString().slice(0, 10);
    const dow = cursor.getUTCDay();

    switch (recurrence.type) {
      case "daily":
        dates.push(iso);
        break;
      case "weekly":
        if (recurrence.days.includes(dow)) dates.push(iso);
        break;
      case "everyNDays":
        if (dayCount % recurrence.n === 0) dates.push(iso);
        break;
      case "monthly": {
        const lastDayOfMonth = new Date(Date.UTC(cursor.getUTCFullYear(), cursor.getUTCMonth() + 1, 0)).getUTCDate();
        const target = Math.min(recurrence.dayOfMonth, lastDayOfMonth);
        if (cursor.getUTCDate() === target) dates.push(iso);
        break;
      }
    }

    cursor.setUTCDate(cursor.getUTCDate() + 1);
    dayCount += 1;
  }
  return dates;
}
