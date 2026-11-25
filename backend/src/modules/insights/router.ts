import type { FastifyInstance } from "fastify";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import { computeLifePulse, computeSleepVsSpending } from "./queries.js";

/**
 * §12.2 Life Pulse. "The default MUST NOT be one opaque 'life score'" —
 * this returns separate, explainable indicators, never a combined number.
 * Every indicator ships its raw basis (counts/days), not pre-rendered
 * English text, so the client localizes the explanation itself (same
 * pattern as the rest of this backend never hardcoding user-facing copy
 * the client could render in the user's own language).
 *
 * Deliberately NOT implemented: "movement against the user's own goal" —
 * there is no movement/activity goal concept anywhere in the Goals data
 * model (backend/migrations/0003_productivity.sql) to compare against, so
 * this ships 7-day activity-logging consistency instead, in the same
 * family as the other logging-consistency indicators, rather than
 * inventing a goal field that was never asked for or designed.
 *
 * The actual queries live in queries.ts, not here — ../ai/tools.ts's
 * get_life_pulse_summary tool calls the exact same functions, so the HTTP
 * route and the AI path can never silently drift apart.
 */
export async function insightsRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  app.get("/insights/life-pulse", async (req) => {
    return withUserTransaction(req.userId!, (client) => computeLifePulse(client, req.userId!));
  });

  // §12.3 cross-module insight. All the statistical judgment (minimum
  // data, bucketing, direction, the 20%-or-more threshold) lives in
  // domain.ts, covered by its own unit tests.
  app.get("/insights/cross-module/sleep-vs-spending", async (req) => {
    return withUserTransaction(req.userId!, (client) => computeSleepVsSpending(client, req.userId!));
  });
}
