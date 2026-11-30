import type { PoolClient } from "pg";

/**
 * §12.1: "A permission broker builds the context from only the modules and
 * records the user has authorised (least privilege)." Checked before any
 * tool runs — a tool is simply never invoked if its category isn't granted,
 * rather than invoked and then filtered.
 */
export async function hasAiAccessConsent(client: PoolClient, userId: string): Promise<boolean> {
  return await hasConsent(client, userId, "ai_access");
}

/**
 * §7 per-module AI context toggles — the "true per-module toggles" the old
 * comment in tools.ts flagged as missing. Each tool in tools.ts is tagged
 * with the module category it needs (AI_TOOL_CATEGORIES below); a tool is
 * only ever offered to the model if both the master ai_access consent AND
 * this specific category are granted. Reuses the existing generic
 * consent_records table/privacy routes — no new schema or endpoint.
 */
export type AiContextCategory = "finance" | "health" | "fitness" | "habits" | "goals" | "planner";

function categoryKey(category: AiContextCategory): string {
  return `ai_access_${category}`;
}

async function hasConsent(client: PoolClient, userId: string, category: string): Promise<boolean> {
  const { rows } = await client.query<{ granted: boolean }>(
    `select (granted_at is not null and revoked_at is null) as granted
     from consent_records
     where user_id = $1 and category = $2
     order by created_at desc
     limit 1`,
    [userId, category],
  );
  return rows[0]?.granted ?? false;
}

export async function hasAiCategoryConsent(client: PoolClient, userId: string, category: AiContextCategory): Promise<boolean> {
  return hasConsent(client, userId, categoryKey(category));
}

/** Which categories (of the six above) the user has currently granted, for building the model's tool list. */
export async function getGrantedAiCategories(client: PoolClient, userId: string): Promise<Set<AiContextCategory>> {
  const categories: AiContextCategory[] = ["finance", "health", "fitness", "habits", "goals", "planner"];
  const granted = await Promise.all(categories.map((c) => hasAiCategoryConsent(client, userId, c)));
  return new Set(categories.filter((_, i) => granted[i]));
}
