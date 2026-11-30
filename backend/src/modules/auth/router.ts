import type { FastifyInstance } from "fastify";
import { z } from "zod";
import bcrypt from "bcryptjs";
import { pool, withUserTransaction } from "../../core/db.js";
import { ValidationError, UnauthorizedError } from "../../core/errors.js";
import { signAccessToken, signRefreshToken, verifyRefreshToken } from "./tokens.js";
import { createHash } from "node:crypto";
import { requireAuth } from "./middleware.js";

const BCRYPT_ROUNDS = 12;

const registerSchema = z.object({
  email: z.string().email().max(254),
  password: z.string().min(8).max(200),
  // The 18+ age gate (§16.3 #1) is enforced by the users table check
  // constraint too, so this is defence in depth, not the only enforcement point.
  dateOfBirth: z.coerce.date(),
  deviceName: z.string().max(100).default("Unknown device"),
});

const loginSchema = z.object({
  email: z.string().email().max(254),
  password: z.string().min(1).max(200),
  deviceName: z.string().max(100).default("Unknown device"),
});

const refreshSchema = z.object({ refreshToken: z.string() });

function hashToken(token: string): string {
  return createHash("sha256").update(token).digest("hex");
}

export async function authRoutes(app: FastifyInstance): Promise<void> {
  app.post("/auth/register", async (req) => {
    const body = registerSchema.parse(req.body);
    const email = body.email.toLowerCase();
    const client = await pool.connect();
    try {
      const { rows: existing } = await client.query<{ id: string }>("select id from users where email = $1", [email]);
      if (existing.length > 0) {
        throw new ValidationError("An account with this email already exists");
      }

      const passwordHash = await bcrypt.hash(body.password, BCRYPT_ROUNDS);

      let userId: string;
      try {
        const inserted = await client.query<{ id: string }>(
          "insert into users (email, password_hash, date_of_birth) values ($1, $2, $3) returning id",
          [email, passwordHash, body.dateOfBirth],
        );
        userId = inserted.rows[0]!.id;
      } catch (error) {
        if ((error as { message?: string }).message?.includes("users_age_gate")) {
          throw new ValidationError("You must be 18 or older to use Maisha Yangu");
        }
        throw error;
      }

      // user_preferences/devices/refresh_tokens are all RLS-protected (§13.2);
      // this connection has had no user context until the insert above, so
      // every write against them from here on needs the session variable set
      // first, or FORCE ROW LEVEL SECURITY rejects the write — see
      // migrations/0000_app_role.sql.
      await client.query("select set_config('app.current_user_id', $1, false)", [userId]);
      await client.query("insert into user_preferences (user_id) values ($1)", [userId]);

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

  app.post("/auth/login", async (req) => {
    const body = loginSchema.parse(req.body);
    const email = body.email.toLowerCase();
    const client = await pool.connect();
    try {
      const { rows } = await client.query<{ id: string; password_hash: string | null }>(
        "select id, password_hash from users where email = $1",
        [email],
      );
      const user = rows[0];
      // Run bcrypt.compare even when there's no matching user/hash, against a
      // fixed dummy hash, so a non-existent email doesn't respond measurably
      // faster than a wrong password and leak which emails are registered.
      const hashToCheck = user?.password_hash ?? "$2a$12$CwTycUXWue0Thq9StjUM0uJ8qK.YV9Y9Y9Y9Y9Y9Y9Y9Y9Y9Y9Y9";
      const passwordOk = await bcrypt.compare(body.password, hashToCheck);
      if (!user || !user.password_hash || !passwordOk) {
        throw new UnauthorizedError("Incorrect email or password");
      }
      const userId = user.id;

      await client.query("select set_config('app.current_user_id', $1, false)", [userId]);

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
