import { z } from "zod";

export const accountTypeSchema = z.enum([
  "cash",
  "bank",
  "mpesa",
  "airtel",
  "savings",
  "sacco",
  "chama",
  "other",
]);

export const createAccountSchema = z.object({
  name: z.string().min(1).max(100),
  type: accountTypeSchema,
  openingBalanceMinor: z.number().int().default(0),
  currency: z.string().length(3).default("KES"),
});

export const createTransactionSchema = z.object({
  accountId: z.string().uuid(),
  direction: z.enum(["income", "expense", "fee"]), // transfers use the dedicated endpoint below
  amountMinor: z.number().int().positive(),
  currency: z.string().length(3).default("KES"),
  categoryId: z.string().uuid().optional(),
  counterparty: z.string().max(200).optional(),
  notes: z.string().max(1000).optional(),
  mpesaCode: z.string().max(20).optional(),
  source: z.enum(["manual", "paste", "statement", "api"]).default("manual"),
  occurredAt: z.coerce.date(),
});

// §5.4: a transfer is modelled as its own request so the API can never be asked
// to create a single-leg "transfer" by mistake — it always produces both legs.
export const createTransferSchema = z.object({
  fromAccountId: z.string().uuid(),
  toAccountId: z.string().uuid(),
  amountMinor: z.number().int().positive(),
  currency: z.string().length(3).default("KES"),
  notes: z.string().max(1000).optional(),
  occurredAt: z.coerce.date(),
});

export const createBudgetSchema = z.object({
  categoryId: z.string().uuid(),
  periodType: z.enum(["weekly", "monthly", "custom", "pay_cycle"]),
  amountMinor: z.number().int().positive(),
  rollover: z.boolean().default(false),
});

export const safeToSpendQuerySchema = z.object({
  accountIds: z.array(z.string().uuid()).min(1),
  endDate: z.coerce.date(),
  reserveMinor: z.number().int().min(0).default(0),
});

export const createSavingsGoalSchema = z.object({
  title: z.string().min(1).max(200),
  targetMinor: z.number().int().positive(),
  deadline: z.coerce.date().optional(),
  sourceAccountId: z.string().uuid().optional(),
});

export const createDebtSchema = z.object({
  name: z.string().min(1).max(200),
  lenderType: z.string().min(1).max(100),
  direction: z.enum(["owed_by_user", "owed_to_user"]),
  principalMinor: z.number().int().positive(),
  currentBalanceMinor: z.number().int().nonnegative(),
  interestRatePct: z.number().optional(),
  feeMinor: z.number().int().optional(),
  minimumPaymentMinor: z.number().int().optional(),
  dueDate: z.coerce.date().optional(),
});

export const debtPayoffPlanSchema = z.object({
  method: z.enum(["avalanche", "snowball"]),
  extraMonthlyMinor: z.number().int().nonnegative().default(0),
});
