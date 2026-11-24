-- Creates the least-privilege role the running API connects as. Migrations
-- run as the database OWNER role (superuser in the dev container); Postgres
-- superusers bypass Row Level Security unconditionally, no matter how many
-- FORCE ROW LEVEL SECURITY clauses exist. If the API connected as that same
-- owner/superuser role, every RLS policy in these migrations would be a
-- no-op — exactly the bug caught by
-- src/modules/finance/rls.integration.test.ts. The app must connect as a
-- separate, non-superuser role instead.
--
-- This migration only creates the role and schema-level grants. Its login
-- password is set separately by core/migrate.ts from the APP_DB_PASSWORD
-- environment variable — never hardcoded or committed here.

do $$
begin
  if not exists (select from pg_roles where rolname = 'maisha_app') then
    create role maisha_app with login noinherit;
  end if;
end
$$;

grant usage on schema public to maisha_app;
grant select, insert, update, delete on all tables in schema public to maisha_app;
grant usage, select on all sequences in schema public to maisha_app;

-- Applies to tables/sequences created later in this same migration run by
-- the owner role (0001_shared.sql, 0002_finance.sql, and everything after),
-- so maisha_app never needs a manual grant added per future migration.
alter default privileges in schema public grant select, insert, update, delete on tables to maisha_app;
alter default privileges in schema public grant usage, select on sequences to maisha_app;
