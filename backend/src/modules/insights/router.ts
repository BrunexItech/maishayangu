import type { FastifyInstance } from "fastify";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import {
  evaluateSleepVsSpendingPattern,
  habitCompletionPercent,
  loggingConsistencyPercent,
  sleepRegularityLabel,
  type DailySleep,
  type DailySpending,
} from "./domain.js";

/**
 * §12.2 Life Pulse. "The default MUST NOT be one opaque 'life score'" —
 * this returns separate, explainable indicators, never a combined number.
 * Every indicator ships its raw basis (counts/days), not pre-rendered
 * English text, so the client localizes the explanation itself (same
 * pattern as the rest of this backend never hardcoding user-facing copy
 * the client could render in the user's own language).
 *
 * Deliberately NOT implemented: "movement against the user's own goal" —
 * there is no movement/activity goal concept anywhere in the Goals data
 * model (backend/migrations/0003_productivity.sql) to compare against, so
 * this ships 7-day activity-logging consistency instead, in the same
 * family as the other logging-consistency indicators, rather than
 * inventing a goal field that was never asked for or designed.
 */
export async function insightsRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  app.get("/insights/life-pulse", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const [financeDays, healthDays, movementDays, sleep, habitTotals, nextGoal, reflection] = await Promise.all([
        client.query<{ logged_days: string }>(
          "select count(distinct date(occurred_at)) as logged_days from transactions where user_id = $1 and occurred_at >= now() - interval '7 days'",
          [req.userId],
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
          [req.userId],
        ),
        client.query<{ logged_days: string }>(
          "select count(distinct date(occurred_at)) as logged_days from activity_logs where user_id = $1 and occurred_at >= now() - interval '7 days'",
          [req.userId],
        ),
        client.query<{ n: string; sd: string }>(
          "select count(*) as n, coalesce(stddev_pop(duration_minutes), 0) as sd from sleep_logs where user_id = $1 and wake_date >= (now() - interval '14 days')::date",
          [req.userId],
        ),
        client.query<{ done: string; skipped: string }>(
          `select count(*) filter (where hl.status = 'done') as done, count(*) filter (where hl.status = 'skipped') as skipped
           from habit_logs hl join habits h on h.id = hl.habit_id
           where h.user_id = $1 and hl.occurred_on >= (now() - interval '7 days')::date`,
          [req.userId],
        ),
        client.query(
          "select id, title, target_date, progress_method from goals where user_id = $1 and status = 'active' and target_date is not null order by target_date asc limit 1",
          [req.userId],
        ),
        client.query<{ count: string }>(
          `select
             (select count(*) from mood_logs where user_id = $1 and occurred_at >= now() - interval '7 days') +
             (select count(*) from journal_entries where user_id = $1 and occurred_at >= now() - interval '7 days')
             as count`,
          [req.userId],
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
          id: "financeTrackingConsistency",
          hasEnoughData: true,
          percent: loggingConsistencyPercent(Number(financeDays.rows[0]!.logged_days), 7),
          basis: { loggedDays: Number(financeDays.rows[0]!.logged_days), totalDays: 7 },
        },
        healthLoggingConsistency: {
          id: "healthLoggingConsistency",
          hasEnoughData: true,
          percent: loggingConsistencyPercent(Number(healthDays.rows[0]!.logged_days), 7),
          basis: { loggedDays: Number(healthDays.rows[0]!.logged_days), totalDays: 7 },
        },
        sleepRegularity: {
          id: "sleepRegularity",
          hasEnoughData: Number(sleep.rows[0]!.n) >= 3,
          label: sleepRegularityLabel(Number(sleep.rows[0]!.sd)),
          basis: { nights: Number(sleep.rows[0]!.n), stdDevMinutes: Math.round(Number(sleep.rows[0]!.sd)) },
        },
        movementConsistency: {
          id: "movementConsistency",
          hasEnoughData: true,
          percent: loggingConsistencyPercent(Number(movementDays.rows[0]!.logged_days), 7),
          basis: { loggedDays: Number(movementDays.rows[0]!.logged_days), totalDays: 7 },
        },
        habitCompletionTrend: {
          id: "habitCompletionTrend",
          hasEnoughData: Number(habitTotals.rows[0]!.done) + Number(habitTotals.rows[0]!.skipped) > 0,
          percent: habitCompletionPercent(Number(habitTotals.rows[0]!.done), Number(habitTotals.rows[0]!.skipped)),
          basis: { done: Number(habitTotals.rows[0]!.done), skipped: Number(habitTotals.rows[0]!.skipped) },
        },
        nextGoalMilestone: {
          id: "nextGoalMilestone",
          hasEnoughData: goal != null,
          goalTitle: goal?.title ?? null,
          targetDate: goal?.target_date ?? null,
          milestoneTitle: nextGoalMilestoneTitle,
        },
        reflectionFrequency: {
          id: "reflectionFrequency",
          hasEnoughData: true,
          count: Number(reflection.rows[0]!.count),
          basis: { totalDays: 7 },
        },
      };
    });
  });

  // §12.3 cross-module insight. All the statistical judgment (minimum
  // data, bucketing, direction, the 20%-or-more threshold) lives in
  // domain.ts, covered by its own unit tests — this route only fetches
  // the two raw daily series and hands them over.
  app.get("/insights/cross-module/sleep-vs-spending", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const [sleepRows, spendingRows] = await Promise.all([
        client.query<{ date: string; duration_minutes: number }>(
          "select wake_date as date, duration_minutes from sleep_logs where user_id = $1",
          [req.userId],
        ),
        client.query<{ date: string; amount_minor: string }>(
          `select date(occurred_at) as date, sum(amount_minor) as amount_minor
           from transactions where user_id = $1 and direction = 'expense'
           group by date(occurred_at)`,
          [req.userId],
        ),
      ]);

      const sleep: DailySleep[] = sleepRows.rows.map((r) => ({ date: r.date, durationMinutes: r.duration_minutes }));
      const spending: DailySpending[] = spendingRows.rows.map((r) => ({ date: r.date, amountMinor: Number(r.amount_minor) }));

      return evaluateSleepVsSpendingPattern(sleep, spending);
    });
  });
}
