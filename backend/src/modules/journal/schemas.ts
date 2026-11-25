import { z } from "zod";

// §10/§16.3 #4: ciphertext and nonce are opaque, client-produced base64 —
// this server never sees or validates plaintext journal content.
export const createJournalEntrySchema = z.object({
  entryType: z.enum(["journal", "gratitude"]),
  promptKey: z.string().max(100).optional(),
  ciphertext: z.string().min(1).max(20000),
  nonce: z.string().min(1).max(200),
  occurredAt: z.coerce.date(),
});

export const updateJournalEntrySchema = z.object({
  ciphertext: z.string().min(1).max(20000),
  nonce: z.string().min(1).max(200),
});
