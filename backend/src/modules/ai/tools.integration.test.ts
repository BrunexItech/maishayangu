import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { pool, withUserTransaction } from "../../core/db.js";
import { getGoalsSummary, getPlannerSummary } from "./tools.js";

/**
 * Integration test against a real Postgres for the two Maisha AI tools
 * added alongside the real LLM integration (anthropic_client.ts) — they
 * must report real progress/counts from actual rows, never a guess.
 *
 * Run with a dev database up: `docker compose up -d && npm run migrate`,
 * then `npx vitest run src/modules/ai/tools.integration.test.ts`.
 */

async function createUser(email: string): Promise<string> {
  const { rows } = await pool.query<{ id: string }>(
    "insert into users (email, date_of_birth) values ($1, $2) returning id",
    [email, "1990-01-01"],
  );
  return rows[0]!.id;
}

describe("getGoalsSummary (Maisha AI tool)", () => {
  let userId: string;

  beforeAll(async () => {
    userId = await createUser("ai-tools-goals-test@example.com");
  });

  afterAll(async () => {
    await pool.query("delete from users where id = $1", [userId]);
  });

  it("calculates increasing numeric goal progress correctly", async () => {
    await withUserTransaction(userId, (client) =>
      client.query(
        `insert into goals (user_id, title, goal_type, progress_method, starting_value, current_value, target_value, direction)
         values ($1, 'Save for a laptop', 'numeric', 'numeric', 0, 25000, 100000, 'increase')`,
        [userId],
      ),
    );

    const result = await withUserTransaction(userId, (client) => getGoalsSummary(client, userId));
    expect(result.goals).toHaveLength(1);
    expect(result.goals[0]!.progressPercent).toBe(25);
    expect(result.dataCategoriesAccessed).toEqual(["goals"]);
  });

  it("calculates decreasing numeric goal progress as distance closed, not distance from zero", async () => {
    await withUserTransaction(userId, (client) =>
      client.query(
        `insert into goals (user_id, title, goal_type, progress_method, starting_value, current_value, target_value, direction)
         values ($1, 'Pay off debt', 'numeric', 'numeric', 100000, 60000, 0, 'decrease')`,
        [userId],
      ),
    );

    const result = await withUserTransaction(userId, (client) => getGoalsSummary(client, userId));
    const debtGoal = result.goals.find((g) => g.title === "Pay off debt");
    expect(debtGoal?.progressPercent).toBe(40);
  });
});

describe("getPlannerSummary (Maisha AI tool)", () => {
  let userId: string;

  beforeAll(async () => {
    userId = await createUser("ai-tools-planner-test@example.com");
  });

  afterAll(async () => {
    await pool.query("delete from users where id = $1", [userId]);
  });

  it("counts today's tasks and overdue tasks separately", async () => {
    await withUserTransaction(userId, async (client) => {
      await client.query("insert into tasks (user_id, title, due_at) values ($1, 'Due today', now() + interval '2 hours')", [userId]);
      await client.query("insert into tasks (user_id, title, due_at) values ($1, 'Overdue', now() - interval '2 days')", [userId]);
      await client.query("insert into tasks (user_id, title, due_at, status) values ($1, 'Completed overdue', now() - interval '2 days', 'completed')", [userId]);
    });

    const result = await withUserTransaction(userId, (client) => getPlannerSummary(client, userId));
    expect(result.todayCount).toBe(1);
    expect(result.overdueCount).toBe(1);
    expect(result.upcomingTitles).toContain("Due today");
    expect(result.dataCategoriesAccessed).toEqual(["tasks"]);
  });
});
