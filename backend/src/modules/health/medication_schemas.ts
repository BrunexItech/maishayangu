import { z } from "zod";

export const createMedicationSchema = z.object({
  name: z.string().min(1).max(200),
  doseInstructions: z.string().max(500).optional(),
  schedule: z.object({
    times: z.array(z.string().regex(/^\d{2}:\d{2}$/)).default([]),
    frequency: z.string().default("daily"),
  }),
  startDate: z.coerce.date().optional(),
  endDate: z.coerce.date().optional(),
  notes: z.string().max(1000).optional(),
});

export const recordMedicationEventSchema = z.object({
  scheduledAt: z.coerce.date(),
  status: z.enum(["taken", "skipped", "snoozed", "not_recorded"]),
});

export const createAppointmentSchema = z.object({
  title: z.string().min(1).max(200),
  provider: z.string().max(200).optional(),
  facility: z.string().max(200).optional(),
  scheduledAt: z.coerce.date(),
  preparationNotes: z.string().max(2000).optional(),
});

export const completeAppointmentSchema = z.object({
  postVisitNotes: z.string().max(2000).optional(),
});
