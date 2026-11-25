import pg, { Pool, type PoolClient } from "pg";
import { config } from "./config.js";

// pg's default DATE parser builds a JS Date from the raw "YYYY-MM-DD" string
// using the Node PROCESS's local timezone, then callers serialize it to
// UTC/ISO — on any host not already running in UTC (e.g. Africa/Nairobi,
// UTC+3), that round-trip silently shifts the date by a day. That's exactly
// the bug §9.4 (sleep sessions crossing midnight) exists to prevent, so DATE
// columns are read back as the plain "YYYY-MM-DD" string instead, never as a
// Date object. OID 1082 = date. See modules/health/domain.test.ts for the
// case this protects.
pg.types.setTypeParser(1082, (value: string) => value);

// pg's default BIGINT parser returns a JS string, not a number, to avoid
// silently losing precision above Number.MAX_SAFE_INTEGER (~9 quadrillion).
// Every amount_minor/target_minor/etc. column is BIGINT (migrations/*.sql),
// and every TypeScript interface in this codebase types those fields as
// `number`, matching the domain-layer convention (modules/finance/domain.ts)
// of treating money as a JS-safe integer — KES amounts in minor units never
// approach that ceiling. Without this, every finance API response would
// hand the client a numeric-looking field that is actually a string, which
// crashes any strongly-typed client parser expecting a number (e.g. the
// Flutter models' `json['amount_minor'] as int`). OID 20 = int8/bigint.
pg.types.setTypeParser(20, (value: string) => parseInt(value, 10));

export const pool = new Pool({ connectionString: config.databaseUrl });

/**
 * Runs a callback inside a transaction with the Postgres session variable
 * `app.current_user_id` set, so Row Level Security policies (backend/migrations)
 * can enforce per-user isolation inside the database itself, not only in route
 * handlers. See docs/security/threat_model.md T2.
 */
export async function withUserTransaction<T>(
  userId: string,
  callback: (client: PoolClient) => Promise<T>,
): Promise<T> {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    await client.query("SELECT set_config('app.current_user_id', $1, true)", [userId]);
    const result = await callback(client);
    await client.query("COMMIT");
    return result;
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
  }
}
