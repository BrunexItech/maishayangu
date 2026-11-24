import jwt from "jsonwebtoken";
import { config } from "../../core/config.js";

export interface AccessTokenPayload {
  sub: string; // user id
  deviceId: string;
}

export function signAccessToken(payload: AccessTokenPayload): string {
  return jwt.sign(payload, config.jwt.accessSecret, {
    expiresIn: `${config.jwt.accessTtlMinutes}m`,
  });
}

/**
 * Refresh tokens are device-bound (§4.1, §13.2): each one is tied to a specific
 * deviceId so a stolen token can be revoked per-device via the user's device list
 * without signing every other device out. Rotated on every use — see
 * modules/auth/router.ts refresh handler.
 */
export function signRefreshToken(payload: AccessTokenPayload): string {
  return jwt.sign(payload, config.jwt.refreshSecret, {
    expiresIn: `${config.jwt.refreshTtlDays}d`,
  });
}

export function verifyAccessToken(token: string): AccessTokenPayload {
  return jwt.verify(token, config.jwt.accessSecret) as AccessTokenPayload;
}

export function verifyRefreshToken(token: string): AccessTokenPayload {
  return jwt.verify(token, config.jwt.refreshSecret) as AccessTokenPayload;
}
