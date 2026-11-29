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
  trackingType: z.enum(["simple", "numeric", "duration"]).default("simple"),
  targetValue: z.number().positive().optional(),
  targetUnit: z.string().max(50).optional(),
  icon: z.string().max(50).optional(),
  scheduleTime: z.string().max(20).optional(),
});

export const logHabitSchema = z.object({
  occurredOn: z.coerce.date(),
  status: z.enum(["done", "skipped"]),
  value: z.number().min(0).optional(),
});

// Every field optional — a PATCH only ever touches what the client sends,
// including `status` for pause/resume/archive (§7 "pause, resume, archive").
export const updateHabitSchema = z.object({
  name: z.string().min(1).max(200).optional(),
  category: z.string().max(100).optional(),
  description: z.string().max(1000).optional(),
  frequency: frequencySchema.optional(),
  streaksEnabled: z.boolean().optional(),
  streakGraceDaysPerWeek: z.number().int().min(0).max(7).optional(),
  status: z.enum(["active", "paused", "archived"]).optional(),
  trackingType: z.enum(["simple", "numeric", "duration"]).optional(),
  targetValue: z.number().positive().optional(),
  targetUnit: z.string().max(50).optional(),
  icon: z.string().max(50).optional(),
  scheduleTime: z.string().max(20).optional(),
});

const routineStepSchema = z.discriminatedUnion("type", [
  z.object({ type: z.literal("habit"), habitId: z.string().uuid(), durationMinutes: z.number().int().positive().optional() }),
  z.object({ type: z.literal("custom"), title: z.string().min(1).max(200), durationMinutes: z.number().int().positive().optional() }),
]);

export const createRoutineSchema = z.object({
  name: z.string().min(1).max(200),
  description: z.string().max(1000).optional(),
  scheduleDays: z.array(z.number().int().min(0).max(6)).default([]),
  startTime: z.string().regex(/^\d{2}:\d{2}$/).optional(),
  steps: z.array(routineStepSchema).default([]),
});

export const updateRoutineSchema = z.object({
  name: z.string().min(1).max(200).optional(),
  description: z.string().max(1000).optional(),
  scheduleDays: z.array(z.number().int().min(0).max(6)).optional(),
  startTime: z.string().regex(/^\d{2}:\d{2}$/).optional(),
  steps: z.array(routineStepSchema).optional(),
  status: z.enum(["active", "archived"]).optional(),
});

export const createGoalLinkSchema = z.object({
  linkedTable: z.enum(["habits", "savings_goals", "tasks"]),
  linkedId: z.string().uuid(),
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
