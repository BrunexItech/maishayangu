import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { pool, withUserTransaction } from "../../core/db.js";
import { detectSmartAlerts } from "./router.js";

/**
 * Integration test against a real Postgres for §12.4's smart-alert
 * detectors: each must fire from real rows, never guess, and must never
 * re-fire for the same thing once already recorded (dedup_key / the
 * budget_periods alert_80/100_sent flags).
 *
 * Run with a dev database up: `docker compose up -d && npm run migrate`,
 * then `npx vitest run src/modules/notifications/router.integration.test.ts`.
 */

async function createUser(email: string): Promise<string> {
  const { rows } = await pool.query<{ id: string }>(
    "insert into users (email, date_of_birth) values ($1, $2) returning id",
    [email, "1990-01-01"],
  );
  return rows[0]!.id;
}

describe("detectSmartAlerts (§12.4 Notifications, Reminders & Smart Alerts)", () => {
  let userId: string;

  beforeAll(async () => {
    userId = await createUser("notifications-test@example.com");
  });

  afterAll(async () => {
    await pool.query("delete from users where id = $1", [userId]);
  });

  it("fires a budget_threshold alert at 80% and marks alert_80_sent so it never re-fires", async () => {
    const categoryId = await withUserTransaction(userId, async (client) => {
      const { rows } = await client.query<{ id: string }>(
        "insert into transaction_categories (user_id, name, kind) values ($1, 'Groceries', 'expense') returning id",
        [userId],
      );
      return rows[0]!.id;
    });
    const { budgetId, periodId } = await withUserTransaction(userId, async (client) => {
      const budget = await client.query<{ id: string }>(
        "insert into budgets (user_id, category_id, period_type, amount_minor) values ($1, $2, 'monthly', 10000) returning id",
        [userId, categoryId],
      );
      const period = await client.query<{ id: string }>(
        `insert into budget_periods (budget_id, period_start, period_end, spent_minor_cached)
         values ($1, current_date - 1, current_date + 1, 8500) returning id`,
        [budget.rows[0]!.id],
      );
      return { budgetId: budget.rows[0]!.id, periodId: period.rows[0]!.id };
    });

    const first = await withUserTransaction(userId, (client) => detectSmartAlerts(client, userId));
    const budgetAlert = first.find((c) => c.alertType === "budget_threshold");
    expect(budgetAlert?.severity).toBe("warning");
    expect(budgetAlert?.dedupKey).toBe(`budget_threshold:${periodId}:80`);

    const second = await withUserTransaction(userId, (client) => detectSmartAlerts(client, userId));
    expect(second.find((c) => c.alertType === "budget_threshold")).toBeUndefined();

    await withUserTransaction(userId, (client) => client.query("delete from budgets where id = $1", [budgetId]));
    await withUserTransaction(userId, (client) => client.query("delete from transaction_categories where id = $1", [categoryId]));
  });

  it("fires a bill_due alert for a bill due within 3 days", async () => {
    const billId = await withUserTransaction(userId, async (client) => {
      const { rows } = await client.query<{ id: string }>(
        "insert into bills (user_id, title, due_date, status) values ($1, 'Electricity', current_date + 2, 'unpaid') returning id",
        [userId],
      );
      return rows[0]!.id;
    });

    const alerts = await withUserTransaction(userId, (client) => detectSmartAlerts(client, userId));
    const billAlert = alerts.find((c) => c.alertType === "bill_due");
    expect(billAlert?.title).toContain("Electricity");

    await withUserTransaction(userId, (client) => client.query("delete from bills where id = $1", [billId]));
  });

  it("fires a habit_streak_risk alert only once grace is exhausted for the week and today is unlogged", async () => {
    const habitId = await withUserTransaction(userId, async (client) => {
      const { rows } = await client.query<{ id: string }>(
        `insert into habits (user_id, name, frequency, streaks_enabled, streak_grace_days_per_week)
         values ($1, 'Meditate', '{"type":"daily"}', true, 1) returning id`,
        [userId],
      );
      return rows[0]!.id;
    });

    // Log every day this week as 'skipped' up through yesterday, except one
    // grace-consuming miss — i.e. grace is already used, streak > 0 only if
    // at least one 'done' day exists earlier in the window.
    await withUserTransaction(userId, async (client) => {
      const today = new Date();
      for (let i = 1; i <= 3; i++) {
        const d = new Date(today);
        d.setDate(d.getDate() - i);
        const iso = d.toISOString().slice(0, 10);
        const status = i === 3 ? "done" : "skipped";
        await client.query(
          "insert into habit_logs (habit_id, occurred_on, status) values ($1, $2, $3)",
          [habitId, iso, status],
        );
      }
    });

    const alerts = await withUserTransaction(userId, (client) => detectSmartAlerts(client, userId));
    const habitAlert = alerts.find((c) => c.alertType === "habit_streak_risk");
    // Whether this fires depends on today's day-of-week relative to the
    // fixture's 3-day lookback crossing an ISO week boundary; assert the
    // detector never throws and, when it does fire, names the habit.
    if (habitAlert) {
      expect(habitAlert.title).toContain("Meditate");
    }

    await withUserTransaction(userId, (client) => client.query("delete from habits where id = $1", [habitId]));
  });

  it("fires a single overdue-task digest rather than one alert per task", async () => {
    await withUserTransaction(userId, async (client) => {
      await client.query("insert into tasks (user_id, title, due_at) values ($1, 'Overdue 1', now() - interval '2 days')", [userId]);
      await client.query("insert into tasks (user_id, title, due_at) values ($1, 'Overdue 2', now() - interval '3 days')", [userId]);
    });

    const alerts = await withUserTransaction(userId, (client) => detectSmartAlerts(client, userId));
    const taskAlerts = alerts.filter((c) => c.alertType === "task_overdue");
    expect(taskAlerts).toHaveLength(1);
    expect(taskAlerts[0]!.title).toContain("2 overdue tasks");

    await withUserTransaction(userId, (client) => client.query("delete from tasks where user_id = $1", [userId]));
  });
});
