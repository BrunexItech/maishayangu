import { Pool, type PoolClient } from "pg";
import { config } from "./config.js";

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
