import "dotenv/config";

function required(name: string, fallbackForDev = ""): string {
  const value = process.env[name];
  if (value && value.length > 0) return value;
  if (process.env.NODE_ENV !== "production") return fallbackForDev;
  throw new Error(`Missing required environment variable: ${name}`);
}

export const config = {
  env: process.env.NODE_ENV ?? "development",
  port: Number(process.env.PORT ?? 8080),
  // Least-privilege role the running API connects as (never the schema owner —
  // see migrations/0000_app_role.sql for why that distinction is load-bearing).
  databaseUrl: required(
    "DATABASE_URL",
    "postgres://maisha_app:changeme@localhost:5432/maisha_yangu",
  ),
  // Schema-owning role, used only by `npm run migrate` — never by the server.
  migrationDatabaseUrl: required(
    "MIGRATION_DATABASE_URL",
    "postgres://maisha:changeme@localhost:5432/maisha_yangu",
  ),
  appDbPassword: required("APP_DB_PASSWORD", "changeme"),
  jwt: {
    accessSecret: required("JWT_ACCESS_SECRET", "dev-only-access-secret-do-not-use-in-prod"),
    refreshSecret: required("JWT_REFRESH_SECRET", "dev-only-refresh-secret-do-not-use-in-prod"),
    accessTtlMinutes: Number(process.env.ACCESS_TOKEN_TTL_MINUTES ?? 15),
    refreshTtlDays: Number(process.env.REFRESH_TOKEN_TTL_DAYS ?? 30),
  },
  ai: {
    // "none" (default) keeps Maisha AI on its rule-based, no-external-call
    // fallback (router.ts) — never claims to be a real LLM until both of
    // these are actually set. Set AI_PROVIDER=anthropic and fill in
    // ANTHROPIC_API_KEY (console.anthropic.com) to turn on real tool-calling.
    provider: process.env.AI_PROVIDER ?? "none",
    anthropicApiKey: process.env.ANTHROPIC_API_KEY ?? "",
    anthropicModel: process.env.ANTHROPIC_MODEL ?? "claude-sonnet-5-5",
  },
};
