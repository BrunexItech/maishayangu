-- Nutrition — spec §9.2. FORCE is required alongside ENABLE — see
-- migrations/0000_app_role.sql.

create table food_items (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  nutrition_json jsonb, -- left null until a real data source is confirmed (see comment below)
  nutrition_source text,
  is_estimate boolean not null default true
);

create table meal_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  meal_type text not null check (meal_type in ('breakfast', 'lunch', 'supper', 'snack', 'custom')),
  occurred_at timestamptz not null,
  notes text
);

create table meal_items (
  id uuid primary key default gen_random_uuid(),
  meal_log_id uuid not null references meal_logs(id) on delete cascade,
  food_item_id uuid references food_items(id),
  free_text_description text, -- used when there's no matching food_items row
  portion_description text -- e.g. "1 medium plate", "2 chapatis" (§9.2: descriptive portions, not false precision)
);

alter table food_items enable row level security;
alter table food_items force row level security;
alter table meal_logs enable row level security;
alter table meal_logs force row level security;
alter table meal_items enable row level security;
alter table meal_items force row level security;

-- food_items has no user_id — it's a shared reference table (like
-- transaction_categories' system defaults), readable by every user,
-- writable by none through the app today.
create policy food_items_read_only on food_items for select using (true);
create policy meal_logs_isolation on meal_logs
  using (user_id = current_setting('app.current_user_id', true)::uuid);
create policy meal_items_isolation on meal_items
  using (meal_log_id in (select id from meal_logs where user_id = current_setting('app.current_user_id', true)::uuid));

-- §9.2 minimum seed list, reproduced verbatim from the spec. nutrition_json
-- is intentionally left null: "evaluate the Kenya Food Composition Tables...
-- Confirm licensing before publishing values, and label every value as an
-- estimate" — that licensing confirmation hasn't happened, so this build
-- ships the food NAMES (useful for search/logging today) without inventing
-- or guessing nutrition numbers that were never actually sourced and
-- reviewed (§16.1 rule 3: never fabricate data).
insert into food_items (name, is_estimate) values
  ('Ugali (maize)', true), ('Ugali (millet)', true), ('Ugali (sorghum)', true),
  ('Sukuma wiki', true), ('Managu', true), ('Terere', true), ('Kunde', true),
  ('Githeri', true), ('Beans', true), ('Ndengu', true), ('Chapati', true),
  ('Mandazi', true), ('Matoke', true), ('Mukimo', true), ('Pilau', true),
  ('Rice', true), ('Nyama choma', true), ('Tilapia', true), ('Omena/dagaa', true),
  ('Eggs', true), ('Chicken', true), ('Mursik', true), ('Maziwa lala', true),
  ('Chai', true), ('Uji', true), ('Arrow roots (nduma)', true), ('Sweet potatoes', true),
  ('Cassava', true), ('Avocado', true), ('Mango', true), ('Banana', true),
  ('Pawpaw', true), ('Samosa', true), ('Chips (fries)', true), ('Smokie', true),
  ('Soda', true);
