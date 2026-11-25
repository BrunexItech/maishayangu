import type { FastifyInstance } from "fastify";
import { requireAuth } from "../auth/middleware.js";
import { pool, withUserTransaction } from "../../core/db.js";
import { createMealSchema } from "./schemas.js";

/**
 * §9.2 nutrition. "No false precision... no calorie targets by default":
 * this module stores descriptive portions as free text (never computes a
 * calorie number anywhere), and food_items.nutrition_json is intentionally
 * null for every seeded row — see migrations/0007_nutrition.sql.
 */
export async function nutritionRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  // food_items has no RLS-restricted user data, so a plain pool query (app
  // role, still least-privilege — see migrations/0000_app_role.sql) is fine
  // without the per-user transaction wrapper.
  app.get("/nutrition/foods", async (req) => {
    const query = req.query as { search?: string };
    if (query.search) {
      const { rows } = await pool.query(
        "select * from food_items where name ilike $1 order by name limit 50",
        [`%${query.search}%`],
      );
      return rows;
    }
    const { rows } = await pool.query("select * from food_items order by name limit 100");
    return rows;
  });

  app.post("/nutrition/meals", async (req) => {
    const body = createMealSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows: mealRows } = await client.query(
        "insert into meal_logs (user_id, meal_type, occurred_at, notes) values ($1,$2,$3,$4) returning *",
        [req.userId, body.mealType, body.occurredAt, body.notes ?? null],
      );
      const meal = mealRows[0];

      const items = [];
      for (const item of body.items) {
        const { rows: itemRows } = await client.query(
          `insert into meal_items (meal_log_id, food_item_id, free_text_description, portion_description)
           values ($1,$2,$3,$4) returning *`,
          [meal.id, item.foodItemId ?? null, item.freeTextDescription ?? null, item.portionDescription ?? null],
        );
        items.push(itemRows[0]);
      }
      return { ...meal, items };
    });
  });

  app.get("/nutrition/meals", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows: meals } = await client.query(
        "select * from meal_logs where user_id = $1 order by occurred_at desc limit 100",
        [req.userId],
      );
      for (const meal of meals) {
        const { rows: items } = await client.query(
          `select mi.*, fi.name as food_name from meal_items mi
           left join food_items fi on fi.id = mi.food_item_id
           where mi.meal_log_id = $1`,
          [meal.id],
        );
        meal.items = items;
      }
      return meals;
    });
  });
}
