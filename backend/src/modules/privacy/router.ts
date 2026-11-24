import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";

const grantConsentSchema = z.object({
  category: z.string().min(1).max(100), // e.g. 'health_data', 'cycle_data', 'ai_access', 'journal_ai_access'
  version: z.string().min(1).max(20),
});

const setModulePreferenceSchema = z.object({
  moduleKey: z.string().min(1).max(100),
  enabled: z.boolean(),
  discreetMode: z.boolean().optional(),
});

const setNotificationPreferenceSchema = z.object({
  category: z.string().min(1).max(100),
  enabled: z.boolean(),
  quietHoursStart: z.string().optional(),
  quietHoursEnd: z.string().optional(),
  showContent: z.boolean().optional(),
});

/**
 * §4.1 / §13.2: explicit, granular, revocable consent per sensitive category,
 * recorded with a version and timestamp — never a single global "I agree".
 */
export async function privacyRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  app.get("/privacy/consent", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      // Latest record per category — a category can be granted, then revoked,
      // then granted again under a new version; history is kept, never deleted.
      const { rows } = await client.query(
        `select distinct on (category) category, version, granted_at, revoked_at
         from consent_records where user_id = $1 order by category, created_at desc`,
        [req.userId],
      );
      return rows;
    });
  });

  app.post("/privacy/consent/grant", async (req) => {
    const body = grantConsentSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into consent_records (user_id, category, version, granted_at)
         values ($1, $2, $3, now()) returning *`,
        [req.userId, body.category, body.version],
      );
      return rows[0];
    });
  });

  // Revoking stops FUTURE access immediately; it never deletes the historical
  // record of when consent was given, which the spec requires for audit.
  app.post("/privacy/consent/:category/revoke", async (req) => {
    const { category } = req.params as { category: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `update consent_records set revoked_at = now()
         where user_id = $1 and category = $2 and revoked_at is null
         returning *`,
        [req.userId, category],
      );
      return rows;
    });
  });

  app.get("/privacy/module-preferences", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("select * from module_preferences where user_id = $1", [req.userId]);
      return rows;
    });
  });

  // Any module can be disabled at any time (§1 core principle 4) — this is
  // the single place that toggle is persisted, so disabling takes effect
  // everywhere a module reads its own `enabled` flag, not just on one screen.
  app.put("/privacy/module-preferences", async (req) => {
    const body = setModulePreferenceSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into module_preferences (user_id, module_key, enabled, discreet_mode)
         values ($1, $2, $3, coalesce($4, false))
         on conflict (user_id, module_key) do update
           set enabled = excluded.enabled,
               discreet_mode = coalesce($4, module_preferences.discreet_mode),
               updated_at = now()
         returning *`,
        [req.userId, body.moduleKey, body.enabled, body.discreetMode ?? null],
      );
      return rows[0];
    });
  });

  app.get("/privacy/notification-preferences", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("select * from notification_preferences where user_id = $1", [req.userId]);
      return rows;
    });
  });

  app.put("/privacy/notification-preferences", async (req) => {
    const body = setNotificationPreferenceSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into notification_preferences (user_id, category, enabled, quiet_hours_start, quiet_hours_end, show_content)
         values ($1, $2, $3, coalesce($4, '21:00'), coalesce($5, '07:00'), coalesce($6, true))
         on conflict (user_id, category) do update
           set enabled = excluded.enabled,
               quiet_hours_start = coalesce($4, notification_preferences.quiet_hours_start),
               quiet_hours_end = coalesce($5, notification_preferences.quiet_hours_end),
               show_content = coalesce($6, notification_preferences.show_content)
         returning *`,
        [req.userId, body.category, body.enabled, body.quietHoursStart ?? null, body.quietHoursEnd ?? null, body.showContent ?? null],
      );
      return rows[0];
    });
  });

  // §13.2 / §13.3: data export and account deletion, everywhere.
  app.get("/privacy/export", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      // Tables with their own user_id column — a flat "where user_id = $1" is correct.
      const directTables = [
        "finance_accounts", "transactions", "budgets", "savings_goals", "debts", "bills",
        "habits", "goals", "tasks",
        "health_measurements", "activity_logs", "hydration_logs", "sleep_logs", "mood_logs",
        "consent_records",
      ];
      const exportData: Record<string, unknown[]> = {};
      for (const table of directTables) {
        const { rows } = await client.query(`select * from ${table} where user_id = $1`, [req.userId]);
        exportData[table] = rows;
      }

      // Child tables keyed by their parent's id, not their own user_id —
      // RLS still scopes these correctly (the policy on habit_logs/goal_milestones
      // checks the parent's user_id), so this just needs the right join, not a
      // user_id column that doesn't exist on these tables.
      const { rows: habitLogs } = await client.query(
        `select hl.* from habit_logs hl join habits h on h.id = hl.habit_id where h.user_id = $1`,
        [req.userId],
      );
      exportData.habit_logs = habitLogs;

      const { rows: goalMilestones } = await client.query(
        `select gm.* from goal_milestones gm join goals g on g.id = gm.goal_id where g.user_id = $1`,
        [req.userId],
      );
      exportData.goal_milestones = goalMilestones;

      return exportData;
    });
  });

  app.post("/privacy/delete-account", async (req) => {
    // Cascading FKs remove every user-owned row; see migrations for ON DELETE CASCADE.
    // A real deployment also needs this to propagate to backups within the
    // stated retention period (§13.2) -- that is an infra/ops runbook step,
    // not something this single query can do.
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("delete from users where id = $1", [req.userId]);
      return { status: "deleted" };
    });
  });
}
