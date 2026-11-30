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
  reason: z.string().max(1000).optional(),
  goalType: z.enum(["numeric", "milestone", "completion", "habitLinked", "custom"]).default("custom"),
  targetDate: z.coerce.date().optional(),
  startDate: z.coerce.date().optional(),
  priority: z.enum(["low", "medium", "high"]).default("medium"),
  progressMethod: z.enum(["savingsGoal", "milestones", "userReported", "numeric", "completion"]).default("userReported"),
  linkedSavingsGoalId: z.string().uuid().optional(),
  startingValue: z.number().optional(),
  targetValue: z.number().optional(),
  currentValue: z.number().optional(),
  unit: z.string().max(50).optional(),
  direction: z.enum(["increase", "decrease"]).default("increase"),
  isPrivate: z.boolean().default(true),
});

export const updateGoalSchema = z.object({
  title: z.string().min(1).max(200).optional(),
  category: z.string().max(100).optional(),
  description: z.string().max(1000).optional(),
  reason: z.string().max(1000).optional(),
  targetDate: z.coerce.date().nullable().optional(),
  priority: z.enum(["low", "medium", "high"]).optional(),
  status: z.enum(["active", "paused", "completed", "archived"]).optional(),
  startingValue: z.number().optional(),
  targetValue: z.number().optional(),
  unit: z.string().max(50).optional(),
  direction: z.enum(["increase", "decrease"]).optional(),
  isPrivate: z.boolean().optional(),
});

export const createMilestoneSchema = z.object({
  title: z.string().min(1).max(200),
  description: z.string().max(1000).optional(),
  dueDate: z.coerce.date().optional(),
  weight: z.number().min(0).default(0),
  notes: z.string().max(1000).optional(),
});

export const updateMilestoneSchema = z.object({
  title: z.string().min(1).max(200).optional(),
  description: z.string().max(1000).optional(),
  dueDate: z.coerce.date().nullable().optional(),
  weight: z.number().min(0).optional(),
  notes: z.string().max(1000).optional(),
  status: z.enum(["upcoming", "in_progress", "completed"]).optional(),
  position: z.number().int().optional(),
});

export const updateUserReportedProgressSchema = z.object({
  fraction: z.number().min(0).max(1),
});

// §14: the client must say explicitly whether a value is a new total or an
// incremental change — the server never guesses, per the spec's own warning
// against silently misinterpreting an update.
export const recordGoalProgressSchema = z.object({
  mode: z.enum(["setValue", "increment"]),
  amount: z.number(),
  note: z.string().max(1000).optional(),
  occurredOn: z.coerce.date().optional(),
});

export const createActionStepSchema = z.object({
  title: z.string().min(1).max(200),
  description: z.string().max(1000).optional(),
  dueDate: z.coerce.date().optional(),
  priority: z.enum(["low", "normal", "high"]).default("normal"),
  durationMinutes: z.number().int().positive().optional(),
  notes: z.string().max(1000).optional(),
});

export const updateActionStepSchema = z.object({
  title: z.string().min(1).max(200).optional(),
  description: z.string().max(1000).optional(),
  dueDate: z.coerce.date().nullable().optional(),
  priority: z.enum(["low", "normal", "high"]).optional(),
  status: z.enum(["pending", "completed"]).optional(),
  durationMinutes: z.number().int().positive().nullable().optional(),
  notes: z.string().max(1000).optional(),
  position: z.number().int().optional(),
});

export const createReflectionSchema = z.object({
  goalId: z.string().uuid().optional(),
  milestoneId: z.string().uuid().optional(),
  title: z.string().max(200).optional(),
  body: z.string().min(1).max(5000),
  tags: z.array(z.string().max(50)).default([]),
  occurredOn: z.coerce.date().optional(),
});

export const updateReflectionSchema = z.object({
  title: z.string().max(200).optional(),
  body: z.string().min(1).max(5000).optional(),
  tags: z.array(z.string().max(50)).optional(),
});

const plannerRecurrenceSchema = z.discriminatedUnion("type", [
  z.object({ type: z.literal("daily") }),
  z.object({ type: z.literal("weekly"), days: z.array(z.number().int().min(0).max(6)) }),
  z.object({ type: z.literal("monthly"), dayOfMonth: z.number().int().min(1).max(31) }),
  z.object({ type: z.literal("everyNDays"), n: z.number().int().positive() }),
]);

export const createTaskSchema = z.object({
  title: z.string().min(1).max(200),
  description: z.string().max(1000).optional(),
  priority: z.enum(["low", "normal", "high", "urgent"]).default("normal"),
  category: z.string().max(100).optional(),
  dueAt: z.coerce.date().optional(),
  startAt: z.coerce.date().optional(),
  estimatedDurationMinutes: z.number().int().positive().optional(),
  notes: z.string().max(2000).optional(),
  habitId: z.string().uuid().optional(),
  goalId: z.string().uuid().optional(),
  recurrence: plannerRecurrenceSchema.optional(),
  recurrenceEndDate: z.coerce.date().optional(),
});

export const updateTaskSchema = z.object({
  title: z.string().min(1).max(200).optional(),
  description: z.string().max(1000).optional(),
  priority: z.enum(["low", "normal", "high", "urgent"]).optional(),
  category: z.string().max(100).optional(),
  status: z.enum(["pending", "in_progress", "completed", "deferred", "cancelled"]).optional(),
  dueAt: z.coerce.date().nullable().optional(),
  startAt: z.coerce.date().nullable().optional(),
  estimatedDurationMinutes: z.number().int().positive().nullable().optional(),
  actualDurationMinutes: z.number().int().positive().nullable().optional(),
  notes: z.string().max(2000).optional(),
  priorityDate: z.coerce.date().nullable().optional(),
  archived: z.boolean().optional(),
});

export const createChecklistItemSchema = z.object({
  title: z.string().min(1).max(200),
});

export const updateChecklistItemSchema = z.object({
  title: z.string().min(1).max(200).optional(),
  completed: z.boolean().optional(),
  position: z.number().int().optional(),
});

export const createEventSchema = z.object({
  title: z.string().min(1).max(200),
  description: z.string().max(1000).optional(),
  startsAt: z.coerce.date(),
  endsAt: z.coerce.date().optional(),
  allDay: z.boolean().default(false),
  location: z.string().max(300).optional(),
  category: z.string().max(100).optional(),
  notes: z.string().max(2000).optional(),
  recurrence: plannerRecurrenceSchema.optional(),
  recurrenceEndDate: z.coerce.date().optional(),
});

export const updateEventSchema = z.object({
  title: z.string().min(1).max(200).optional(),
  description: z.string().max(1000).optional(),
  startsAt: z.coerce.date().optional(),
  endsAt: z.coerce.date().nullable().optional(),
  allDay: z.boolean().optional(),
  location: z.string().max(300).optional(),
  category: z.string().max(100).optional(),
  notes: z.string().max(2000).optional(),
});

export const createTimeBlockSchema = z.object({
  title: z.string().min(1).max(200),
  date: z.coerce.date(),
  startTime: z.string().regex(/^\d{2}:\d{2}$/),
  endTime: z.string().regex(/^\d{2}:\d{2}$/),
  category: z.string().max(100).optional(),
  notes: z.string().max(1000).optional(),
  linkedTaskId: z.string().uuid().optional(),
});

export const updateTimeBlockSchema = z.object({
  title: z.string().min(1).max(200).optional(),
  date: z.coerce.date().optional(),
  startTime: z.string().regex(/^\d{2}:\d{2}$/).optional(),
  endTime: z.string().regex(/^\d{2}:\d{2}$/).optional(),
  category: z.string().max(100).optional(),
  notes: z.string().max(1000).optional(),
  linkedTaskId: z.string().uuid().nullable().optional(),
});

export const putDailyPlanSchema = z.object({
  notes: z.string().max(2000).optional(),
});

export const putWeeklyReviewSchema = z.object({
  reflection: z.record(z.string(), z.string().max(2000)).default({}),
});
