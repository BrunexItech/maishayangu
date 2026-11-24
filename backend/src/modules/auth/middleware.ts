import type { FastifyRequest, FastifyReply } from "fastify";
import { verifyAccessToken } from "./tokens.js";
import { UnauthorizedError } from "../../core/errors.js";

declare module "fastify" {
  interface FastifyRequest {
    userId?: string;
    deviceId?: string;
  }
}

/**
 * Populates request.userId from the access token. The server NEVER trusts a
 * user_id supplied in a request body or query string (docs/security/threat_model.md T2) —
 * every route that touches user data reads req.userId set here.
 */
export async function requireAuth(req: FastifyRequest, _reply: FastifyReply): Promise<void> {
  const header = req.headers.authorization;
  if (!header?.startsWith("Bearer ")) {
    throw new UnauthorizedError("Missing bearer token");
  }
  try {
    const payload = verifyAccessToken(header.slice("Bearer ".length));
    req.userId = payload.sub;
    req.deviceId = payload.deviceId;
  } catch {
    throw new UnauthorizedError("Invalid or expired token");
  }
}
