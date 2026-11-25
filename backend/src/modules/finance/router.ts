import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import { ValidationError } from "../../core/errors.js";
import {
  createAccountSchema,
  createBudgetSchema,
  createDebtSchema,
  createSavingsGoalSchema,
  createTransactionSchema,
  createTransferSchema,
  debtPayoffPlanSchema,
  safeToSpendQuerySchema,
} from "./schemas.js";
import { createBillSchema } from "./bills_schemas.js";
import {
  createAccount,
  createTransferPair,
  existingMpesaCodes,
  getAccountBalance,
  insertTransaction,
  listAccounts,
  listTransactions,
} from "./repository.js";
import { calculateSafeToSpend, isDuplicateMpesaCode, planDebtPayoff } from "./domain.js";

export async function financeRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  app.post("/finance/accounts", async (req) => {
    const body = createAccountSchema.parse(req.body);
    return withUserTransaction(req.userId!, (client) => createAccount(client, req.userId!, body));
  });

  app.get("/finance/accounts", async (req) => {
    return withUserTransaction(req.userId!, (client) => listAccounts(client, req.userId!));
  });

  // §5.3: the default Kenyan category set plus any custom categories the
  // user has added (is_system_default rows have no user_id, per migrations/0002_finance.sql).
  app.get("/finance/categories", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from transaction_categories where user_id is null or user_id = $1 order by is_system_default desc, name",
        [req.userId],
      );
      return rows;
    });
  });

  app.get("/finance/accounts/:accountId/balance", async (req) => {
    const { accountId } = req.params as { accountId: string };
    const balanceMinor = await withUserTransaction(req.userId!, (client) =>
      getAccountBalance(client, req.userId!, accountId),
    );
    return { accountId, balanceMinor };
  });

  // Income / expense / fee — NOT transfers. §5.4 keeps transfers on their own endpoint
  // so a single-leg "transfer" can never be created by mistake.
  app.post("/finance/transactions", async (req) => {
    const body = createTransactionSchema.parse(req.body);

    return withUserTransaction(req.userId!, async (client) => {
      if (body.mpesaCode) {
        const codes = await existingMpesaCodes(client, req.userId!);
        if (isDuplicateMpesaCode(codes, body.mpesaCode)) {
          throw new ValidationError(`Transaction code ${body.mpesaCode} has already been imported`);
        }
      }
      return insertTransaction(client, req.userId!, body);
    });
  });

  app.post("/finance/transfers", async (req) => {
    const body = createTransferSchema.parse(req.body);
    if (body.fromAccountId === body.toAccountId) {
      throw new ValidationError("A transfer must be between two different accounts");
    }
    return withUserTransaction(req.userId!, (client) => createTransferPair(client, req.userId!, body));
  });

  app.get("/finance/transactions", async (req) => {
    const query = req.query as { accountId?: string; from?: string; to?: string };
    return withUserTransaction(req.userId!, (client) =>
      listTransactions(client, req.userId!, {
        accountId: query.accountId,
        from: query.from ? new Date(query.from) : undefined,
        to: query.to ? new Date(query.to) : undefined,
      }),
    );
  });

  // §5.6 safe-to-spend — every component the formula uses is returned, never
  // just a final number, so the UI can show its own working (spec requirement).
  app.post("/finance/safe-to-spend", async (req) => {
    const body = safeToSpendQuerySchema.parse(req.body);

    return withUserTransaction(req.userId!, async (client) => {
      const balances = await Promise.all(
        body.accountIds.map((id) => getAccountBalance(client, req.userId!, id)),
      );
      const now = new Date();
      const daysRemaining = Math.max(
        1,
        Math.ceil((body.endDate.getTime() - now.getTime()) / (1000 * 60 * 60 * 24)),
      );

      // Bills/savings due before endDate are read from their own modules once built;
      // left at 0 here pending the bills/savings endpoints, with the component still
      // named explicitly in the response so nothing is silently hidden.
      const result = calculateSafeToSpend({
        includedAccountBalancesMinor: balances,
        billsDueBeforeEndMinor: 0,
        plannedSavingsBeforeEndMinor: 0,
        reserveMinor: body.reserveMinor,
        daysRemainingUntilEnd: daysRemaining,
      });

      return {
        ...result,
        components: {
          includedAccountBalancesMinor: balances,
          billsDueBeforeEndMinor: 0,
          plannedSavingsBeforeEndMinor: 0,
          reserveMinor: body.reserveMinor,
          endDate: body.endDate,
          daysRemainingUntilEnd: daysRemaining,
        },
        label: "Estimate",
      };
    });
  });

  app.post("/finance/budgets", async (req) => {
    const body = createBudgetSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into budgets (user_id, category_id, period_type, amount_minor, rollover)
         values ($1,$2,$3,$4,$5) returning *`,
        [req.userId, body.categoryId, body.periodType, body.amountMinor, body.rollover],
      );
      return rows[0];
    });
  });

  app.get("/finance/budgets", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from budgets where user_id = $1 and archived_at is null order by created_at",
        [req.userId],
      );
      return rows;
    });
  });

  app.get("/finance/savings-goals", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from savings_goals where user_id = $1 and status != 'archived' order by created_at",
        [req.userId],
      );
      return rows;
    });
  });

  app.get("/finance/debts", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from debts where user_id = $1 and archived_at is null order by created_at",
        [req.userId],
      );
      return rows;
    });
  });

  app.post("/finance/savings-goals", async (req) => {
    const body = createSavingsGoalSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into savings_goals (user_id, title, target_minor, deadline, source_account_id)
         values ($1,$2,$3,$4,$5) returning *`,
        [req.userId, body.title, body.targetMinor, body.deadline ?? null, body.sourceAccountId ?? null],
      );
      return rows[0];
    });
  });

  app.post("/finance/debts", async (req) => {
    const body = createDebtSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into debts (user_id, name, lender_type, direction, principal_minor, current_balance_minor,
                             interest_rate_pct, fee_minor, minimum_payment_minor, due_date)
         values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) returning *`,
        [
          req.userId,
          body.name,
          body.lenderType,
          body.direction,
          body.principalMinor,
          body.currentBalanceMinor,
          body.interestRatePct ?? null,
          body.feeMinor ?? null,
          body.minimumPaymentMinor ?? null,
          body.dueDate ?? null,
        ],
      );
      return rows[0];
    });
  });

  // §5.8 repayment planner — explicitly "not financial advice"; the client
  // surfaces that label alongside this response.
  app.post("/finance/debts/payoff-plan", async (req) => {
    const body = debtPayoffPlanSchema.parse(req.body);
    const debts = await withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `select id, current_balance_minor as "currentBalanceMinor",
                interest_rate_pct as "interestRatePct", minimum_payment_minor as "minimumPaymentMinor"
         from debts where user_id = $1 and archived_at is null`,
        [req.userId],
      );
      return rows as { id: string; currentBalanceMinor: number; interestRatePct: number | null; minimumPaymentMinor: number }[];
    });

    const schedule = planDebtPayoff(
      debts.map((d) => ({ ...d, id: d.id })),
      body.method,
      body.extraMonthlyMinor,
    );
    return { method: body.method, label: "Estimate — not financial advice", schedule };
  });

  // --- Bills and reminders (§5.9) -------------------------------------------

  app.post("/finance/bills", async (req) => {
    const body = createBillSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into bills (user_id, title, amount_minor, is_variable, due_date, recurrence, category_id, payment_account_id, reminder_offset_minutes)
         values ($1,$2,$3,$4,$5,$6,$7,$8,$9) returning *`,
        [
          req.userId,
          body.title,
          body.amountMinor ?? null,
          body.isVariable,
          body.dueDate,
          body.recurrence ?? null,
          body.categoryId ?? null,
          body.paymentAccountId ?? null,
          body.reminderOffsetMinutes,
        ],
      );
      return rows[0];
    });
  });

  app.get("/finance/bills", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("select * from bills where user_id = $1 order by due_date", [req.userId]);
      return rows;
    });
  });

  app.post("/finance/bills/:billId/mark-paid", async (req) => {
    const { billId } = req.params as { billId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("update bills set status = 'paid' where id = $1 returning *", [billId]);
      return rows[0];
    });
  });

  app.post("/finance/bills/:billId/snooze", async (req) => {
    const { billId } = req.params as { billId: string };
    const body = z.object({ newDueDate: z.coerce.date() }).parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "update bills set due_date = $1 where id = $2 returning *",
        [body.newDueDate, billId],
      );
      return rows[0];
    });
  });
}
