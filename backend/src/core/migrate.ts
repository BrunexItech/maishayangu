import { readdir, readFile } from "node:fs/promises";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { Pool } from "pg";
import { config } from "./config.js";

const __dirname = dirname(fileURLToPath(import.meta.url));
const migrationsDir = join(__dirname, "../../migrations");

// Migrations run as the schema-owning role (MIGRATION_DATABASE_URL), never as
// the least-privilege maisha_app role the server uses — see
// migrations/0000_app_role.sql for why that separation matters for RLS.
const migrationPool = new Pool({ connectionString: config.migrationDatabaseUrl });

async function run(): Promise<void> {
  const client = await migrationPool.connect();
  try {
    await client.query(
      `create table if not exists schema_migrations (
         filename text primary key,
         applied_at timestamptz not null default now()
       )`,
    );

    const files = (await readdir(migrationsDir)).filter((f) => f.endsWith(".sql")).sort();
    const { rows: applied } = await client.query<{ filename: string }>(
      "select filename from schema_migrations",
    );
    const appliedSet = new Set(applied.map((r) => r.filename));

    for (const file of files) {
      if (appliedSet.has(file)) continue;
      const sql = await readFile(join(migrationsDir, file), "utf8");
      console.log(`Applying migration ${file}...`);
      await client.query("BEGIN");
      try {
        await client.query(sql);
        await client.query("insert into schema_migrations (filename) values ($1)", [file]);
        await client.query("COMMIT");
      } catch (error) {
        await client.query("ROLLBACK");
        throw new Error(`Migration ${file} failed: ${(error as Error).message}`);
      }
    }
    console.log("Migrations up to date.");

    // Idempotently (re)sets the app role's password from the environment.
    // Never logged, never committed — see migrations/0000_app_role.sql.
    const escapedPassword = config.appDbPassword.replace(/'/g, "''");
    await client.query(`alter role maisha_app with password '${escapedPassword}'`);
    console.log("App role password synced from APP_DB_PASSWORD.");
  } finally {
    client.release();
    await migrationPool.end();
  }
}

run().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
