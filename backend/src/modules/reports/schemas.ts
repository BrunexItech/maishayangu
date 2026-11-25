import { z } from "zod";

export const logExportSchema = z.object({
  reportType: z.string().min(1).max(50),
  format: z.enum(["csv", "pdf"]),
  dataCategories: z.array(z.string().max(50)).default([]),
});
