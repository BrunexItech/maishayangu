import { z } from "zod";

const frequencySchema = z.discriminatedUnion("type", [
  z.object({ type: z.literal("daily") }),
  z.object({ type: z.literal("timesPerWeek"), count: z.number().int().positive() }),
  z.object({ type: z.literal("specificDays"), days: z.array(z.number().int().min(0).max(6)) }),
  z.object({ type: z.literal("everyNDays"), n: z.number().int().positive() }),
]);

export const createHabitSchema = z.object({
  name: z.string().min(1).max(200),
  category: z.string().max(100).optional(),
  description: z.string().max(1000).optional(),
  frequency: frequencySchema,
  streaksEnabled: z.boolean().default(true),
  streakGraceDaysPerWeek: z.number().int().min(0).max(7).default(1),
});

export const logHabitSchema = z.object({
  occurredOn: z.coerce.date(),
  status: z.enum(["done", "skipped"]),
});

export const createGoalSchema = z.object({
  title: z.string().min(1).max(200),
  category: z.string().max(100).optional(),
  description: z.string().max(1000).optional(),
  targetDate: z.coerce.date().optional(),
  priority: z.string().max(50).default("normal"),
  progressMethod: z.enum(["savingsGoal", "milestones", "userReported"]).default("userReported"),
  linkedSavingsGoalId: z.string().uuid().optional(),
});

export const createMilestoneSchema = z.object({
  title: z.string().min(1).max(200),
  weight: z.number().min(0).default(0),
});

export const updateUserReportedProgressSchema = z.object({
  fraction: z.number().min(0).max(1),
});

export const createTaskSchema = z.object({
  title: z.string().min(1).max(200),
  description: z.string().max(1000).optional(),
  priority: z.string().max(50).default("normal"),
  dueAt: z.coerce.date().optional(),
  category: z.string().max(100).optional(),
  habitId: z.string().uuid().optional(),
  goalId: z.string().uuid().optional(),
});
