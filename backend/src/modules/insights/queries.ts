import type { PoolClient } from "pg";
import { evaluateSleepVsSpendingPattern, habitCompletionPercent, loggingConsistencyPercent, sleepRegularityLabel } from "./domain.js";
import type { DailySleep, DailySpending, SleepSpendingPattern } from "./domain.js";

/**
 * DB access for §12.2/§12.3, factored out of router.ts so both the
 * /insights/life-pulse HTTP route and the AI's get_life_pulse_summary tool
 * (../ai/tools.ts) call the exact same queries — one place, not two that
 * could silently drift apart (same principle as the crisis-resources list
 * in ai/safety.ts).
 */

export interface LifePulseIndicators {
  financeTrackingConsistency: { hasEnoughData: boolean; percent: number; basis: { loggedDays: number; totalDays: number } };
  healthLoggingConsistency: { hasEnoughData: boolean; percent: number; basis: { loggedDays: number; totalDays: number } };
  sleepRegularity: { hasEnoughData: boolean; label: "regular" | "variable"; basis: { nights: number; stdDevMinutes: number } };
  movementConsistency: { hasEnoughData: boolean; percent: number; basis: { loggedDays: number; totalDays: number } };
  habitCompletionTrend: { hasEnoughData: boolean; percent: number | null; basis: { done: number; skipped: number } };
  nextGoalMilestone: { hasEnoughData: boolean; goalTitle: string | null; targetDate: string | null; milestoneTitle: string | null };
  reflectionFrequency: { hasEnoughData: boolean; count: number; basis: { totalDays: number } };
}

export async function computeLifePulse(client: PoolClient, userId: string): Promise<LifePulseIndicators> {
  const [financeDays, healthDays, movementDays, sleep, habitTotals, nextGoal, reflection] = await Promise.all([
    client.query<{ logged_days: string }>(
      "select count(distinct date(occurred_at)) as logged_days from transactions where user_id = $1 and occurred_at >= now() - interval '7 days'",
      [userId],
    ),
    client.query<{ logged_days: string }>(
      `select count(distinct d) as logged_days from (
         select date(measured_at) as d from health_measurements where user_id = $1 and measured_at >= now() - interval '7 days' and deleted_at is null
         union
         select date(occurred_at) as d from hydration_logs where user_id = $1 and occurred_at >= now() - interval '7 days'
         union
         select wake_date as d from sleep_logs where user_id = $1 and wake_date >= (now() - interval '7 days')::date
         union
         select date(occurred_at) as d from activity_logs where user_id = $1 and occurred_at >= now() - interval '7 days'
         union
         select date(occurred_at) as d from mood_logs where user_id = $1 and occurred_at >= now() - interval '7 days'
       ) t`,
      [userId],
    ),
    client.query<{ logged_days: string }>(
      "select count(distinct date(occurred_at)) as logged_days from activity_logs where user_id = $1 and occurred_at >= now() - interval '7 days'",
      [userId],
    ),
    client.query<{ n: string; sd: string }>(
      "select count(*) as n, coalesce(stddev_pop(duration_minutes), 0) as sd from sleep_logs where user_id = $1 and wake_date >= (now() - interval '14 days')::date",
      [userId],
    ),
    client.query<{ done: string; skipped: string }>(
      `select count(*) filter (where hl.status = 'done') as done, count(*) filter (where hl.status = 'skipped') as skipped
       from habit_logs hl join habits h on h.id = hl.habit_id
       where h.user_id = $1 and hl.occurred_on >= (now() - interval '7 days')::date`,
      [userId],
    ),
    client.query(
      "select id, title, target_date, progress_method from goals where user_id = $1 and status = 'active' and target_date is not null order by target_date asc limit 1",
      [userId],
    ),
    client.query<{ count: string }>(
      `select
         (select count(*) from mood_logs where user_id = $1 and occurred_at >= now() - interval '7 days') +
         (select count(*) from journal_entries where user_id = $1 and occurred_at >= now() - interval '7 days')
         as count`,
      [userId],
    ),
  ]);

  let nextGoalMilestoneTitle: string | null = null;
  const goal = nextGoal.rows[0] as { id: string; title: string; target_date: string; progress_method: string } | undefined;
  if (goal?.progress_method === "milestones") {
    const { rows: milestoneRows } = await client.query<{ title: string }>(
      "select title from goal_milestones where goal_id = $1 and completed_at is null order by id asc limit 1",
      [goal.id],
    );
    nextGoalMilestoneTitle = milestoneRows[0]?.title ?? null;
  }

  return {
    financeTrackingConsistency: {
      hasEnoughData: true,
      percent: loggingConsistencyPercent(Number(financeDays.rows[0]!.logged_days), 7),
      basis: { loggedDays: Number(financeDays.rows[0]!.logged_days), totalDays: 7 },
    },
    healthLoggingConsistency: {
      hasEnoughData: true,
      percent: loggingConsistencyPercent(Number(healthDays.rows[0]!.logged_days), 7),
      basis: { loggedDays: Number(healthDays.rows[0]!.logged_days), totalDays: 7 },
    },
    sleepRegularity: {
      hasEnoughData: Number(sleep.rows[0]!.n) >= 3,
      label: sleepRegularityLabel(Number(sleep.rows[0]!.sd)),
      basis: { nights: Number(sleep.rows[0]!.n), stdDevMinutes: Math.round(Number(sleep.rows[0]!.sd)) },
    },
    movementConsistency: {
      hasEnoughData: true,
      percent: loggingConsistencyPercent(Number(movementDays.rows[0]!.logged_days), 7),
      basis: { loggedDays: Number(movementDays.rows[0]!.logged_days), totalDays: 7 },
    },
    habitCompletionTrend: {
      hasEnoughData: Number(habitTotals.rows[0]!.done) + Number(habitTotals.rows[0]!.skipped) > 0,
      percent: habitCompletionPercent(Number(habitTotals.rows[0]!.done), Number(habitTotals.rows[0]!.skipped)),
      basis: { done: Number(habitTotals.rows[0]!.done), skipped: Number(habitTotals.rows[0]!.skipped) },
    },
    nextGoalMilestone: {
      hasEnoughData: goal != null,
      goalTitle: goal?.title ?? null,
      targetDate: goal?.target_date ?? null,
      milestoneTitle: nextGoalMilestoneTitle,
    },
    reflectionFrequency: {
      hasEnoughData: true,
      count: Number(reflection.rows[0]!.count),
      basis: { totalDays: 7 },
    },
  };
}

export async function computeSleepVsSpending(client: PoolClient, userId: string): Promise<SleepSpendingPattern> {
  const [sleepRows, spendingRows] = await Promise.all([
    client.query<{ date: string; duration_minutes: number }>(
      "select wake_date as date, duration_minutes from sleep_logs where user_id = $1",
      [userId],
    ),
    client.query<{ date: string; amount_minor: string }>(
      `select date(occurred_at) as date, sum(amount_minor) as amount_minor
       from transactions where user_id = $1 and direction = 'expense'
       group by date(occurred_at)`,
      [userId],
    ),
  ]);

  const sleep: DailySleep[] = sleepRows.rows.map((r) => ({ date: r.date, durationMinutes: r.duration_minutes }));
  const spending: DailySpending[] = spendingRows.rows.map((r) => ({ date: r.date, amountMinor: Number(r.amount_minor) }));

  return evaluateSleepVsSpendingPattern(sleep, spending);
}
