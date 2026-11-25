import { z } from "zod";

export const createMealSchema = z.object({
  mealType: z.enum(["breakfast", "lunch", "supper", "snack", "custom"]),
  occurredAt: z.coerce.date(),
  notes: z.string().max(500).optional(),
  items: z
    .array(
      z.object({
        foodItemId: z.string().uuid().optional(),
        freeTextDescription: z.string().max(200).optional(),
        portionDescription: z.string().max(100).optional(),
      }),
    )
    .min(1),
});
