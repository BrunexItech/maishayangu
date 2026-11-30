import type { FastifyInstance } from "fastify";
import type { PoolClient } from "pg";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import { NotFoundError } from "../../core/errors.js";
import { calculateStreak, expandScheduledDates, type HabitFrequency } from "../productivity/domain.js";

export interface Candidate {
  category: "finance" | "habits" | "planner" | "goals" | "system";
  alertType: string;
  title: string;
  body: string;
  severity: "info" | "warning" | "critical";
  route: string | null;
  dedupKey: string;
}

/**
 * §12.4 Notifications, Reminders & Smart Alerts. This module is the central
 * in-app inbox for alerts the app *detects* from the user's own data —
 * budget thresholds, bills due soon, habit streaks at risk, overdue tasks —
 * on top of the per-module local reminder scheduling that already exists
 * client-side (NotificationScheduler). detectSmartAlerts below only ever
 * reads what each alert type names; nothing here is pushed externally.
 *
 * §security/threat_model T10 (notification/reminder flood): overdue tasks
 * are collapsed into a single daily digest rather than one row per task,
 * and every alert type is deduplicated via `dedup_key` so re-running
 * detection (e.g. every time the client opens the inbox) never re-alerts
 * for the same thing twice.
 */
export async function notificationsRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  app.post("/notifications/refresh", async (req) => {
    const created = await withUserTransaction(req.userId!, async (client) => {
      const candidates = await detectSmartAlerts(client, req.userId!);
      let createdCount = 0;
      for (const candidate of candidates) {
        const { rowCount } = await client.query(
          `insert into notifications (user_id, category, alert_type, title, body, severity, route, dedup_key)
           values ($1, $2, $3, $4, $5, $6, $7, $8)
           on conflict (user_id, dedup_key) do nothing`,
          [req.userId, candidate.category, candidate.alertType, candidate.title, candidate.body, candidate.severity, candidate.route, candidate.dedupKey],
        );
        createdCount += rowCount ?? 0;
      }
      return createdCount;
    });
    return { created };
  });

  app.get("/notifications", async (req) => {
    const { unreadOnly } = req.query as { unreadOnly?: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `select id, category, alert_type, title, body, severity, route, created_at, read_at
         from notifications
         where user_id = $1 ${unreadOnly === "true" ? "and read_at is null" : ""}
         order by created_at desc limit 50`,
        [req.userId],
      );
      return rows;
    });
  });

  app.get("/notifications/unread-count", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query<{ count: string }>(
        "select count(*)::text as count from notifications where user_id = $1 and read_at is null",
        [req.userId],
      );
      return { count: Number(rows[0]!.count) };
    });
  });

  app.post("/notifications/:id/read", async (req) => {
    const { id } = req.params as { id: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rowCount } = await client.query(
        "update notifications set read_at = now() where id = $1 and user_id = $2 and read_at is null",
        [id, req.userId],
      );
      if (rowCount === 0) throw new NotFoundError("This notification doesn't exist or was already read");
      return { status: "read" };
    });
  });

  app.post("/notifications/read-all", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("update notifications set read_at = now() where user_id = $1 and read_at is null", [req.userId]);
      return { status: "read" };
    });
  });

  app.delete("/notifications/:id", async (req) => {
    const { id } = req.params as { id: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rowCount } = await client.query("delete from notifications where id = $1 and user_id = $2", [id, req.userId]);
      if (rowCount === 0) throw new NotFoundError("This notification doesn't exist");
      return { status: "deleted" };
    });
  });
}

export async function detectSmartAlerts(client: PoolClient, userId: string): Promise<Candidate[]> {
  const candidates: Candidate[] = [];
  const today = new Date().toISOString().slice(0, 10);

  // --- Budget threshold (reuses budget_periods' own alert_80/100_sent
  // flags to decide whether a threshold was already crossed — this just
  // mirrors that into the inbox and marks it sent). ---
  const { rows: budgetRows } = await client.query<{
    id: string;
    category_name: string;
    amount_minor: string;
    spent_minor_cached: string;
    alert_80_sent: boolean;
    alert_100_sent: boolean;
  }>(
    `select bp.id, tc.name as category_name, b.amount_minor, bp.spent_minor_cached, bp.alert_80_sent, bp.alert_100_sent
     from budget_periods bp
     join budgets b on b.id = bp.budget_id
     join transaction_categories tc on tc.id = b.category_id
     where b.user_id = $1 and b.archived_at is null and $2 between bp.period_start and bp.period_end`,
    [userId, today],
  );
  for (const row of budgetRows) {
    const amount = Number(row.amount_minor);
    const spent = Number(row.spent_minor_cached);
    if (amount <= 0) continue;
    const percent = spent / amount;
    if (percent >= 1 && !row.alert_100_sent) {
      candidates.push({
        category: "finance",
        alertType: "budget_threshold",
        title: `Budget exceeded: ${row.category_name}`,
        body: `You've spent ${Math.round(percent * 100)}% of your ${row.category_name} budget for this period.`,
        severity: "critical",
        route: "/finance/budgets-savings-debts",
        dedupKey: `budget_threshold:${row.id}:100`,
      });
      await client.query("update budget_periods set alert_100_sent = true where id = $1", [row.id]);
    } else if (percent >= 0.8 && !row.alert_80_sent) {
      candidates.push({
        category: "finance",
        alertType: "budget_threshold",
        title: `Approaching budget limit: ${row.category_name}`,
        body: `You've spent ${Math.round(percent * 100)}% of your ${row.category_name} budget for this period.`,
        severity: "warning",
        route: "/finance/budgets-savings-debts",
        dedupKey: `budget_threshold:${row.id}:80`,
      });
      await client.query("update budget_periods set alert_80_sent = true where id = $1", [row.id]);
    }
  }

  // --- Bills due soon (within 3 days), distinct from the exact-time local
  // reminder — this is a standing "heads up" in the inbox, not a push. ---
  const { rows: billRows } = await client.query<{ id: string; title: string; due_date: string }>(
    `select id, title, due_date::text as due_date from bills
     where user_id = $1 and status = 'unpaid' and due_date between $2 and $2::date + interval '3 days'`,
    [userId, today],
  );
  for (const bill of billRows) {
    const dueInDays = Math.round((new Date(bill.due_date).getTime() - new Date(today).getTime()) / (24 * 60 * 60 * 1000));
    candidates.push({
      category: "finance",
      alertType: "bill_due",
      title: `Bill due soon: ${bill.title}`,
      body: dueInDays <= 0 ? `${bill.title} is due today.` : `${bill.title} is due in ${dueInDays} day${dueInDays === 1 ? "" : "s"}.`,
      severity: dueInDays <= 1 ? "warning" : "info",
      route: "/finance/bills",
      dedupKey: `bill_due:${bill.id}:${bill.due_date}`,
    });
  }

  // --- Habit streak at risk: today is scheduled, not yet logged done, and
  // this week's grace day(s) are already used up — one more miss breaks it.
  const { rows: habitRows } = await client.query<{
    id: string;
    name: string;
    frequency: unknown;
    streak_grace_days_per_week: number;
  }>(
    "select id, name, frequency, streak_grace_days_per_week from habits where user_id = $1 and status = 'active' and streaks_enabled = true",
    [userId],
  );
  for (const habit of habitRows) {
    const frequency = habit.frequency as HabitFrequency;
    const isScheduledToday = expandScheduledDates(frequency, today, today).length > 0;
    if (!isScheduledToday) continue;

    const fromIso = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
    const yesterday = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
    const { rows: logRows } = await client.query<{ occurred_on: string; status: "done" | "skipped" }>(
      "select occurred_on::text as occurred_on, status from habit_logs where habit_id = $1 and occurred_on between $2 and $3",
      [habit.id, fromIso, today],
    );
    const loggedToday = logRows.some((r) => r.occurred_on === today && r.status === "done");
    if (loggedToday) continue;

    // Streak/grace as of yesterday — today's still-open miss isn't counted
    // yet, so this reflects whether grace is already exhausted going in.
    const scheduledUpToYesterday = expandScheduledDates(frequency, fromIso, yesterday);
    const streak = calculateStreak(
      scheduledUpToYesterday,
      logRows.filter((r) => r.occurred_on <= yesterday).map((r) => ({ occurredOn: r.occurred_on, status: r.status })),
      habit.streak_grace_days_per_week,
    );
    if (streak.currentStreak > 0 && streak.graceDaysUsedThisWeek >= habit.streak_grace_days_per_week) {
      candidates.push({
        category: "habits",
        alertType: "habit_streak_risk",
        title: `${habit.name}: streak at risk`,
        body: `Your ${streak.currentStreak}-day streak breaks today if ${habit.name.toLowerCase()} isn't logged — no grace days left this week.`,
        severity: "warning",
        route: "/habits/all",
        dedupKey: `habit_streak_risk:${habit.id}:${today}`,
      });
    }
  }

  // --- Overdue tasks: one digest alert per day, not one per task. ---
  const { rows: overdueRows } = await client.query<{ count: string }>(
    `select count(*)::text as count from tasks
     where user_id = $1 and archived = false and due_at is not null and due_at < now()
       and status not in ('completed', 'cancelled')`,
    [userId],
  );
  const overdueCount = Number(overdueRows[0]!.count);
  if (overdueCount > 0) {
    candidates.push({
      category: "planner",
      alertType: "task_overdue",
      title: overdueCount === 1 ? "You have an overdue task" : `You have ${overdueCount} overdue tasks`,
      body: "Some tasks are past their due date. Review and reschedule or complete them.",
      severity: "warning",
      route: "/planner/tasks",
      dedupKey: `task_overdue_summary:${today}`,
    });
  }

  return candidates;
}
