import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { pool, withUserTransaction } from "../../core/db.js";
import { ValidationError, UnauthorizedError } from "../../core/errors.js";
import { issueOtp, verifyOtp } from "./otp.js";
import { signAccessToken, signRefreshToken, verifyRefreshToken } from "./tokens.js";
import { createHash } from "node:crypto";
import { requireAuth } from "./middleware.js";

const requestOtpSchema = z.object({ phone: z.string().min(9).max(16) });

const verifyOtpSchema = z.object({
  phone: z.string().min(9).max(16),
  code: z.string().length(6),
  deviceName: z.string().max(100).default("Unknown device"),
  // Required only when the phone number has no existing account — the 18+ age
  // gate (§16.3 #1) is enforced by the users table check constraint too, so this
  // is defence in depth, not the only enforcement point.
  dateOfBirth: z.coerce.date().optional(),
});

const refreshSchema = z.object({ refreshToken: z.string() });

function hashToken(token: string): string {
  return createHash("sha256").update(token).digest("hex");
}

export async function authRoutes(app: FastifyInstance): Promise<void> {
  app.post("/auth/otp/request", async (req) => {
    const { phone } = requestOtpSchema.parse(req.body);
    const client = await pool.connect();
    try {
      const code = await issueOtp(client, phone);
      // TODO(§14.1): send via Africa's Talking. Never in production; this
      // dev-only echo (log + response field) lets the app be exercised
      // before an SMS provider is wired. devOtp is never present once
      // NODE_ENV=production, so there's no code path that could leak a
      // real code to the response in production.
      if (process.env.NODE_ENV !== "production") {
        app.log.info({ phone }, `[dev-only] OTP issued (not sent): ${code}`);
        return { status: "sent", devOtp: code };
      }
      return { status: "sent" };
    } finally {
      client.release();
    }
  });

  app.post("/auth/otp/verify", async (req) => {
    const body = verifyOtpSchema.parse(req.body);
    const client = await pool.connect();
    try {
      const ok = await verifyOtp(client, body.phone, body.code);
      if (!ok) throw new UnauthorizedError("Incorrect or expired code");

      let { rows: userRows } = await client.query<{ id: string }>(
        "select id from users where phone = $1",
        [body.phone],
      );

      let userId = userRows[0]?.id;
      let isNewUser = false;
      if (!userId) {
        if (!body.dateOfBirth) {
          throw new ValidationError("dateOfBirth is required to create a new account (18+ age gate)");
        }
        try {
          const inserted = await client.query<{ id: string }>(
            "insert into users (phone, date_of_birth) values ($1, $2) returning id",
            [body.phone, body.dateOfBirth],
          );
          userId = inserted.rows[0]!.id;
          isNewUser = true;
        } catch (error) {
          if ((error as { message?: string }).message?.includes("users_age_gate")) {
            throw new ValidationError("You must be 18 or older to use Maisha Yangu");
          }
          throw error;
        }
      }

      // user_preferences/devices/refresh_tokens are all RLS-protected (§13.2),
      // and this connection has been operating outside any user context up to
      // now (there was no user to scope to until the lookup/insert above).
      // Every insert against them from here on needs the session variable set
      // first, or FORCE ROW LEVEL SECURITY rejects the write — see
      // migrations/0000_app_role.sql.
      await client.query("select set_config('app.current_user_id', $1, false)", [userId]);

      if (isNewUser) {
        await client.query("insert into user_preferences (user_id) values ($1)", [userId]);
      }

      const deviceInsert = await client.query<{ id: string }>(
        "insert into devices (user_id, device_name) values ($1, $2) returning id",
        [userId, body.deviceName],
      );
      const deviceId = deviceInsert.rows[0]!.id;

      const accessToken = signAccessToken({ sub: userId, deviceId });
      const refreshToken = signRefreshToken({ sub: userId, deviceId });
      await client.query(
        `insert into refresh_tokens (user_id, device_id, token_hash, expires_at)
         values ($1, $2, $3, now() + interval '30 days')`,
        [userId, deviceId, hashToken(refreshToken)],
      );

      return { accessToken, refreshToken, userId, deviceId };
    } finally {
      client.release();
    }
  });

  // Refresh-token rotation (§4.1, §13.2): the presented token is revoked and a
  // new one issued on every use, so a replayed stolen token fails immediately.
  app.post("/auth/refresh", async (req) => {
    const { refreshToken } = refreshSchema.parse(req.body);
    let payload;
    try {
      payload = verifyRefreshToken(refreshToken);
    } catch {
      throw new UnauthorizedError("Invalid refresh token");
    }

    const client = await pool.connect();
    try {
      const tokenHash = hashToken(refreshToken);
      const { rows } = await client.query<{ id: string; revoked_at: Date | null }>(
        "select id, revoked_at from refresh_tokens where token_hash = $1 and device_id = $2",
        [tokenHash, payload.deviceId],
      );
      const stored = rows[0];
      if (!stored || stored.revoked_at) {
        throw new UnauthorizedError("Refresh token has been revoked or reused");
      }

      await client.query("update refresh_tokens set revoked_at = now() where id = $1", [stored.id]);

      const newAccessToken = signAccessToken(payload);
      const newRefreshToken = signRefreshToken(payload);
      await client.query(
        `insert into refresh_tokens (user_id, device_id, token_hash, expires_at)
         values ($1, $2, $3, now() + interval '30 days')`,
        [payload.sub, payload.deviceId, hashToken(newRefreshToken)],
      );

      return { accessToken: newAccessToken, refreshToken: newRefreshToken };
    } finally {
      client.release();
    }
  });

  app.get("/auth/devices", { preHandler: requireAuth }, async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select id, device_name, last_seen_at, created_at, revoked_at from devices where user_id = $1 order by created_at desc",
        [req.userId],
      );
      return rows;
    });
  });

  // "Sign out everywhere" (§4.1).
  app.post("/auth/devices/revoke-all", { preHandler: requireAuth }, async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("update devices set revoked_at = now() where user_id = $1", [req.userId]);
      await client.query(
        "update refresh_tokens set revoked_at = now() where user_id = $1 and revoked_at is null",
        [req.userId],
      );
      return { status: "ok" };
    });
  });
}
