import type { PoolClient } from "pg";

/**
 * §12.1: "A permission broker builds the context from only the modules and
 * records the user has authorised (least privilege)." Checked before any
 * tool runs — a tool is simply never invoked if its category isn't granted,
 * rather than invoked and then filtered.
 */
export async function hasAiAccessConsent(client: PoolClient, userId: string): Promise<boolean> {
  const { rows } = await client.query<{ granted: boolean }>(
    `select (granted_at is not null and revoked_at is null) as granted
     from consent_records
     where user_id = $1 and category = 'ai_access'
     order by created_at desc
     limit 1`,
    [userId],
  );
  return rows[0]?.granted ?? false;
}
