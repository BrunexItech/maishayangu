import type { FastifyInstance } from "fastify";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import { logExportSchema } from "./schemas.js";

/**
 * §12.3: "PDF/CSV export only after user action." Report content is
 * computed entirely client-side (the finance reports screen already did
 * this before report_exports existed) — this endpoint is only the audit
 * record that an export happened, called once the client has already
 * written the file, never before.
 */
export async function reportsRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  app.post("/reports/log-export", async (req) => {
    const body = logExportSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into report_exports (user_id, report_type, format, data_categories)
         values ($1, $2, $3, $4) returning *`,
        [req.userId, body.reportType, body.format, body.dataCategories],
      );
      return rows[0];
    });
  });
}
