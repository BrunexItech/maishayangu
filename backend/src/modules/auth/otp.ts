import { createHash, randomInt } from "node:crypto";
import type { PoolClient } from "pg";

const OTP_TTL_MINUTES = 5;
const MAX_ATTEMPTS = 5;

function hashCode(code: string, phone: string): string {
  return createHash("sha256").update(`${phone}:${code}`).digest("hex");
}

/**
 * §6.5 analogue for auth: the OTP itself is never stored or logged in plaintext,
 * only a salted-by-phone hash with a short TTL (5 minutes) and an attempt cap.
 * Sending the SMS is delegated to the Africa's Talking client (not wired here —
 * §14.1 — this function returns the code so the caller can send it).
 */
export async function issueOtp(client: PoolClient, phone: string): Promise<string> {
  const code = String(randomInt(0, 1_000_000)).padStart(6, "0");
  await client.query(
    `insert into otp_codes (phone, code_hash, expires_at)
     values ($1, $2, now() + interval '${OTP_TTL_MINUTES} minutes')`,
    [phone, hashCode(code, phone)],
  );
  return code;
}

export async function verifyOtp(client: PoolClient, phone: string, code: string): Promise<boolean> {
  const { rows } = await client.query<{ id: string; attempt_count: number }>(
    `select id, attempt_count from otp_codes
     where phone = $1 and consumed_at is null and expires_at > now()
     order by created_at desc limit 1`,
    [phone],
  );
  const pending = rows[0];
  if (!pending) return false;
  if (pending.attempt_count >= MAX_ATTEMPTS) return false;

  const matches = hashCode(code, phone) === (await client.query<{ code_hash: string }>(
    "select code_hash from otp_codes where id = $1",
    [pending.id],
  )).rows[0]?.code_hash;

  if (!matches) {
    await client.query("update otp_codes set attempt_count = attempt_count + 1 where id = $1", [pending.id]);
    return false;
  }

  await client.query("update otp_codes set consumed_at = now() where id = $1", [pending.id]);
  return true;
}
