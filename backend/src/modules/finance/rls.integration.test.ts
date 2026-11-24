import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { pool, withUserTransaction } from "../../core/db.js";

/**
 * Integration test against a real Postgres (backend/docker-compose.yml) for
 * the single most important security property in docs/security/threat_model.md
 * (T2): user A can never read user B's rows, even though both go through the
 * same application code, because Row Level Security enforces it in the
 * database itself — not just in a route handler that a future change could
 * get wrong.
 *
 * Run with a dev database up: `docker compose up -d && npm run migrate`,
 * then `npx vitest run src/modules/finance/rls.integration.test.ts`.
 */

async function createUser(phone: string): Promise<string> {
  const { rows } = await pool.query<{ id: string }>(
    "insert into users (phone, date_of_birth) values ($1, $2) returning id",
    [phone, "1990-01-01"],
  );
  return rows[0]!.id;
}

describe("Row Level Security isolates users from each other (§13.2, threat model T2)", () => {
  let userA: string;
  let userB: string;

  beforeAll(async () => {
    userA = await createUser("+254700000001");
    userB = await createUser("+254700000002");

    await withUserTransaction(userA, async (client) => {
      await client.query(
        "insert into finance_accounts (user_id, name, type) values ($1, 'A''s M-Pesa', 'mpesa')",
        [userA],
      );
    });
    await withUserTransaction(userB, async (client) => {
      await client.query(
        "insert into finance_accounts (user_id, name, type) values ($1, 'B''s M-Pesa', 'mpesa')",
        [userB],
      );
    });
  });

  afterAll(async () => {
    await pool.query("delete from users where id = any($1)", [[userA, userB]]);
    await pool.end();
  });

  it("returns only the requesting user's accounts, never the other user's", async () => {
    const asA = await withUserTransaction(userA, async (client) => {
      const { rows } = await client.query("select name from finance_accounts");
      return rows;
    });
    expect(asA).toHaveLength(1);
    expect(asA[0].name).toBe("A's M-Pesa");

    const asB = await withUserTransaction(userB, async (client) => {
      const { rows } = await client.query("select name from finance_accounts");
      return rows;
    });
    expect(asB).toHaveLength(1);
    expect(asB[0].name).toBe("B's M-Pesa");
  });

  it("blocks a direct attempt to read another user's row by id, even with the exact row id known", async () => {
    const bAccountId = await withUserTransaction(userB, async (client) => {
      const { rows } = await client.query("select id from finance_accounts limit 1");
      return rows[0].id as string;
    });

    const resultAsA = await withUserTransaction(userA, async (client) => {
      const { rows } = await client.query("select * from finance_accounts where id = $1", [bAccountId]);
      return rows;
    });

    expect(resultAsA).toHaveLength(0);
  });
});
