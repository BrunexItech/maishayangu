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
  databaseUrl: required("DATABASE_URL", "postgres://maisha:changeme@localhost:5432/maisha_yangu"),
  jwt: {
    accessSecret: required("JWT_ACCESS_SECRET", "dev-only-access-secret-do-not-use-in-prod"),
    refreshSecret: required("JWT_REFRESH_SECRET", "dev-only-refresh-secret-do-not-use-in-prod"),
    accessTtlMinutes: Number(process.env.ACCESS_TOKEN_TTL_MINUTES ?? 15),
    refreshTtlDays: Number(process.env.REFRESH_TOKEN_TTL_DAYS ?? 30),
  },
  aiProvider: process.env.AI_PROVIDER ?? "none",
};
