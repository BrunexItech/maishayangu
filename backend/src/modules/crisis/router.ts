import type { FastifyInstance } from "fastify";
import { requireAuth } from "../auth/middleware.js";
import { CRISIS_RESOURCES } from "../ai/safety.js";

/**
 * §10 crisis protocol #4: "store the resource list as server-managed
 * content... so numbers can be updated without an app release." There is
 * no admin console yet to edit these at runtime (tracked in
 * docs/architecture/roadmap.md), so this still serves the same static
 * list ai/safety.ts uses for Maisha AI — but the client now fetches it
 * from here instead of keeping its own hardcoded copy, which is the part
 * of #4 achievable without building that admin console first.
 */
export async function crisisRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  app.get("/crisis/resources", async () => CRISIS_RESOURCES);
}
