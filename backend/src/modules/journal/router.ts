import type { FastifyInstance } from "fastify";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import { createJournalEntrySchema, updateJournalEntrySchema } from "./schemas.js";

/**
 * §10/§16.3 #4: journaling. The server stores and returns ciphertext+nonce
 * only — it never decrypts, parses or scans journal content. "Journal text
 * is NOT scanned unless the user opts in" (§10 crisis protocol #1) — there
 * is no opt-in flow yet, so no scanning happens anywhere in this module.
 */
export async function journalRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  app.post("/journal/entries", async (req) => {
    const body = createJournalEntrySchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into journal_entries (user_id, entry_type, prompt_key, ciphertext, nonce, occurred_at)
         values ($1,$2,$3,$4,$5,$6) returning *`,
        [req.userId, body.entryType, body.promptKey ?? null, body.ciphertext, body.nonce, body.occurredAt],
      );
      return rows[0];
    });
  });

  app.get("/journal/entries", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from journal_entries where user_id = $1 order by occurred_at desc limit 200",
        [req.userId],
      );
      return rows;
    });
  });

  app.patch("/journal/entries/:id", async (req) => {
    const { id } = req.params as { id: string };
    const body = updateJournalEntrySchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `update journal_entries set ciphertext = $1, nonce = $2, updated_at = now()
         where id = $3 and user_id = $4 returning *`,
        [body.ciphertext, body.nonce, id, req.userId],
      );
      return rows[0];
    });
  });

  app.delete("/journal/entries/:id", async (req) => {
    const { id } = req.params as { id: string };
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("delete from journal_entries where id = $1 and user_id = $2", [id, req.userId]);
      return { status: "ok" };
    });
  });
}
