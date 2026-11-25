import { z } from "zod";

export const createBillSchema = z.object({
  title: z.string().min(1).max(200),
  amountMinor: z.number().int().positive().optional(),
  isVariable: z.boolean().default(false),
  dueDate: z.coerce.date(),
  recurrence: z.string().max(50).optional(), // e.g. 'monthly'; recurrence generation is Phase 2 scope
  categoryId: z.string().uuid().optional(),
  paymentAccountId: z.string().uuid().optional(),
  reminderOffsetMinutes: z.number().int().min(0).default(1440),
});
