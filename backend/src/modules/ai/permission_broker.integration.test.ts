import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { pool, withUserTransaction } from "../../core/db.js";
import { getGrantedAiCategories, hasAiCategoryConsent } from "./permission_broker.js";

/**
 * Integration test against a real Postgres (backend/docker-compose.yml) for
 * §7/§12.1's per-module AI context toggles: a tool's category must be
 * individually granted — granting one category must never leak access to
 * another, and revoking must take effect immediately.
 *
 * Run with a dev database up: `docker compose up -d && npm run migrate`,
 * then `npx vitest run src/modules/ai/permission_broker.integration.test.ts`.
 */

async function createUser(email: string): Promise<string> {
  const { rows } = await pool.query<{ id: string }>(
    "insert into users (email, date_of_birth) values ($1, $2) returning id",
    [email, "1990-01-01"],
  );
  return rows[0]!.id;
}

describe("Per-module AI context consent (§7/§12.1: least privilege)", () => {
  let userId: string;

  beforeAll(async () => {
    userId = await createUser("ai-permission-broker-test@example.com");
  });

  afterAll(async () => {
    await pool.query("delete from users where id = $1", [userId]);
  });

  it("grants no categories before anything is authorized", async () => {
    const granted = await withUserTransaction(userId, (client) => getGrantedAiCategories(client, userId));
    expect(granted.size).toBe(0);
  });

  it("granting one category does not grant any other", async () => {
    await withUserTransaction(userId, (client) =>
      client.query(
        "insert into consent_records (user_id, category, version, granted_at) values ($1, 'ai_access_finance', '1', now())",
        [userId],
      ),
    );

    const financeGranted = await withUserTransaction(userId, (client) => hasAiCategoryConsent(client, userId, "finance"));
    const habitsGranted = await withUserTransaction(userId, (client) => hasAiCategoryConsent(client, userId, "habits"));
    expect(financeGranted).toBe(true);
    expect(habitsGranted).toBe(false);

    const granted = await withUserTransaction(userId, (client) => getGrantedAiCategories(client, userId));
    expect(granted).toEqual(new Set(["finance"]));
  });

  it("revoking a category takes effect immediately", async () => {
    await withUserTransaction(userId, (client) =>
      client.query(
        "update consent_records set revoked_at = now() where user_id = $1 and category = 'ai_access_finance' and revoked_at is null",
        [userId],
      ),
    );
    const financeGranted = await withUserTransaction(userId, (client) => hasAiCategoryConsent(client, userId, "finance"));
    expect(financeGranted).toBe(false);
  });
});
