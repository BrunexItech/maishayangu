import type { PoolClient } from "pg";
import { sumIncomeExpense, type TransactionLike } from "../finance/domain.js";
import { calculateStreak, expandScheduledDates } from "../productivity/domain.js";
import { computeLifePulse, computeSleepVsSpending } from "../insights/queries.js";

/**
 * §12.1: "Tools exposed to the model are narrow and typed." Each tool here
 * only reads what it's named for, returns plain data (never prose), and is
 * the same function a real LLM's tool-call would eventually invoke — the
 * rule-based /ai/ask router (router.ts) calls these directly today in lieu
 * of a wired LLM provider (docs/product/open_decisions.md #6), but the
 * shape doesn't change when one is: that's the point of this layer.
 */

// §12.1: "create draft tasks... with confirmation." Deliberately no due-date
// guessing here — if the user didn't say a date in a form this already
// understands, the draft has none, rather than this tool inventing one.
const DRAFT_TASK_TRIGGERS = [
  /^remind me to\s+/i,
  /^add (?:a )?task(?:\s*(?:to|that|:))?\s*/i,
  /^create (?:a )?task(?:\s*(?:to|:))?\s*/i,
  /^(?:add|create) (?:a )?to-?do(?:\s*:)?\s*/i,
];

export function extractDraftTaskTitle(question: string): string | null {
  const trimmed = question.trim().replace(/[.!?]+$/, "");
  for (const pattern of DRAFT_TASK_TRIGGERS) {
    if (pattern.test(trimmed)) {
      const title = trimmed.replace(pattern, "").trim();
      return title.length > 0 ? title : null;
    }
  }
  return null;
}

export interface SpendingSummaryResult {
  periodLabel: string;
  incomeMinor: number;
  expenseMinor: number;
  dataCategoriesAccessed: string[];
}

export async function getSpendingSummary(
  client: PoolClient,
  userId: string,
  period: "this_month",
): Promise<SpendingSummaryResult> {
  const now = new Date();
  const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);

  const { rows } = await client.query<{ direction: TransactionLike["direction"]; amount_minor: number }>(
    `select direction, amount_minor from transactions
     where user_id = $1 and deleted_at is null and occurred_at >= $2`,
    [userId, startOfMonth],
  );

  const { incomeMinor, expenseMinor } = sumIncomeExpense(
    rows.map((r) => ({ direction: r.direction, amountMinor: r.amount_minor, id: "", occurredAt: now })),
  );

  return {
    periodLabel: "this month",
    incomeMinor,
    expenseMinor,
    dataCategoriesAccessed: ["finance_transactions"],
  };
}

export interface HabitStreakSummaryResult {
  habits: { name: string; currentStreak: number }[];
  dataCategoriesAccessed: string[];
}

export async function getHabitStreakSummary(client: PoolClient, userId: string): Promise<HabitStreakSummaryResult> {
  const { rows: habitRows } = await client.query<{ id: string; name: string; frequency: unknown; streak_grace_days_per_week: number }>(
    "select id, name, frequency, streak_grace_days_per_week from habits where user_id = $1 and status = 'active'",
    [userId],
  );

  const toIso = new Date().toISOString().slice(0, 10);
  const fromIso = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);

  const habits = await Promise.all(
    habitRows.map(async (habit) => {
      const { rows: logRows } = await client.query<{ occurred_on: string; status: "done" | "skipped" }>(
        "select occurred_on::text as occurred_on, status from habit_logs where habit_id = $1 and occurred_on between $2 and $3",
        [habit.id, fromIso, toIso],
      );
      // eslint-disable-next-line @typescript-eslint/no-explicit-any
      const scheduled = expandScheduledDates(habit.frequency as any, fromIso, toIso);
      const streak = calculateStreak(
        scheduled,
        logRows.map((r) => ({ occurredOn: r.occurred_on, status: r.status })),
        habit.streak_grace_days_per_week,
      );
      return { name: habit.name, currentStreak: streak.currentStreak };
    }),
  );

  return { habits, dataCategoriesAccessed: ["habits", "habit_logs"] };
}

export interface GoalsSummaryResult {
  goals: { title: string; status: string; progressPercent: number | null; progressMethod: string }[];
  dataCategoriesAccessed: string[];
}

/** §6 (Maisha AI) "Review my habits" / goal-progress style questions. */
export async function getGoalsSummary(client: PoolClient, userId: string): Promise<GoalsSummaryResult> {
  const { rows } = await client.query<{
    title: string;
    status: string;
    progress_method: string;
    starting_value: string | null;
    current_value: string | null;
    target_value: string | null;
    direction: string;
    user_reported_fraction: string | null;
  }>(
    `select title, status, progress_method, starting_value, current_value, target_value, direction, user_reported_fraction
     from goals where user_id = $1 and status = 'active' order by created_at desc limit 10`,
    [userId],
  );

  const goals = rows.map((g) => {
    let progressPercent: number | null = null;
    if (g.progress_method === "numeric" && g.starting_value != null && g.current_value != null && g.target_value != null) {
      const start = Number(g.starting_value);
      const current = Number(g.current_value);
      const target = Number(g.target_value);
      const span = g.direction === "decrease" ? start - target : target - start;
      if (span > 0) {
        const raw = g.direction === "decrease" ? (start - current) / span : (current - start) / span;
        progressPercent = Math.round(Math.max(0, Math.min(1, raw)) * 100);
      }
    } else if (g.progress_method === "userReported" && g.user_reported_fraction != null) {
      progressPercent = Math.round(Number(g.user_reported_fraction) * 100);
    }
    return { title: g.title, status: g.status, progressPercent, progressMethod: g.progress_method };
  });

  return { goals, dataCategoriesAccessed: ["goals"] };
}

export interface PlannerSummaryResult {
  todayCount: number;
  overdueCount: number;
  upcomingTitles: string[];
  dataCategoriesAccessed: string[];
}

/** §9 (Maisha AI) "Plan my day" / "what's on my schedule" style questions. */
export async function getPlannerSummary(client: PoolClient, userId: string): Promise<PlannerSummaryResult> {
  const now = new Date();
  const startOfDay = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const endOfDay = new Date(startOfDay.getTime() + 24 * 60 * 60 * 1000);

  const { rows: todayRows } = await client.query<{ title: string }>(
    `select title from tasks where user_id = $1 and due_at >= $2 and due_at < $3
       and status not in ('completed', 'cancelled') and archived = false order by due_at`,
    [userId, startOfDay, endOfDay],
  );
  const { rows: overdueRows } = await client.query<{ count: string }>(
    `select count(*)::text as count from tasks where user_id = $1 and due_at < now()
       and status not in ('completed', 'cancelled') and archived = false`,
    [userId],
  );

  return {
    todayCount: todayRows.length,
    overdueCount: Number(overdueRows[0]?.count ?? 0),
    upcomingTitles: todayRows.slice(0, 5).map((r) => r.title),
    dataCategoriesAccessed: ["tasks"],
  };
}

export interface LifePulseSummaryResult {
  financeTrackingPercent: number;
  healthLoggingPercent: number;
  habitCompletionPercent: number | null;
  sleepVsSpendingPattern: { found: boolean; percentHigher: number | null };
  dataCategoriesAccessed: string[];
}

/**
 * §12.1 cross-module summary tool, backing a Maisha AI "how am I doing
 * overall?" style question. Calls the exact same queries the
 * /insights/life-pulse and /insights/cross-module/sleep-vs-spending
 * routes use (../insights/queries.js) — never a second, hand-rolled
 * summary that could disagree with what the Life Pulse screen shows.
 *
 * Same consent gate as every other tool in this file (hasAiAccessConsent,
 * checked by the router before any tool call) — true per-module toggles
 * ("Cycle, journal and health data each need their own toggle", §12.1
 * rule 2) aren't built for any tool here yet, this one included; that's
 * a pre-existing gap, not something new to this tool.
 */
export async function getLifePulseSummary(client: PoolClient, userId: string): Promise<LifePulseSummaryResult> {
  const [lifePulse, sleepVsSpending] = await Promise.all([
    computeLifePulse(client, userId),
    computeSleepVsSpending(client, userId),
  ]);

  return {
    financeTrackingPercent: lifePulse.financeTrackingConsistency.percent,
    healthLoggingPercent: lifePulse.healthLoggingConsistency.percent,
    habitCompletionPercent: lifePulse.habitCompletionTrend.hasEnoughData ? lifePulse.habitCompletionTrend.percent : null,
    sleepVsSpendingPattern: { found: sleepVsSpending.hasPattern, percentHigher: sleepVsSpending.percentHigher },
    dataCategoriesAccessed: ["finance_transactions", "health_measurements", "hydration_logs", "sleep_logs", "activity_logs", "mood_logs", "habits", "habit_logs", "goals", "journal_entries_count"],
  };
}
