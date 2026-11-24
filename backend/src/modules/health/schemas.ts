import { z } from "zod";

export const createBpMeasurementSchema = z.object({
  systolic: z.number().int().positive(),
  diastolic: z.number().int().positive(),
  arm: z.string().max(20).optional(),
  position: z.string().max(20).optional(),
  measuredAt: z.coerce.date(),
  notes: z.string().max(1000).optional(),
});

export const createGlucoseMeasurementSchema = z.object({
  mmolPerL: z.number().positive(),
  context: z.enum(["fasting", "before_meal", "after_meal", "random", "bedtime"]),
  measuredAt: z.coerce.date(),
  notes: z.string().max(1000).optional(),
});

export const createWeightMeasurementSchema = z.object({
  kg: z.number().positive(),
  measuredAt: z.coerce.date(),
  notes: z.string().max(1000).optional(),
});

export const createActivityLogSchema = z.object({
  type: z.string().min(1).max(100),
  durationMinutes: z.number().int().positive(),
  intensity: z.string().max(50).optional(),
  distanceKm: z.number().positive().optional(),
  steps: z.number().int().positive().optional(),
  occurredAt: z.coerce.date(),
  notes: z.string().max(1000).optional(),
});

export const createHydrationLogSchema = z.object({
  amountMl: z.number().int().positive(),
  occurredAt: z.coerce.date(),
});

export const createSleepLogSchema = z.object({
  startedAt: z.coerce.date(),
  endedAt: z.coerce.date(),
  utcOffsetMinutes: z.number().int().default(180), // Africa/Nairobi default (§1)
  quality: z.string().max(50).optional(),
  interruptions: z.number().int().min(0).default(0),
  napsMinutes: z.number().int().min(0).default(0),
  notes: z.string().max(1000).optional(),
});

export const createMoodLogSchema = z.object({
  scaleValue: z.number().int().min(1).max(5),
  emotionTags: z.array(z.string().max(50)).default([]),
  stressRating: z.number().int().min(1).max(5).optional(),
  energyRating: z.number().int().min(1).max(5).optional(),
  occurredAt: z.coerce.date(),
});
