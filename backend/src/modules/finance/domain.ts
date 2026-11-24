/**
 * Pure finance calculations — spec §5. Kept framework-free and side-effect-free
 * so they can be unit-tested directly (backend/src/modules/finance/domain.test.ts)
 * and so the same formulas can be ported to the Flutter client's domain layer
 * (§14.2 layer 3) without drift between client and server.
 *
 * All money amounts are integer minor units (cents) — never floats.
 */

export type TransactionDirection = "income" | "expense" | "transfer" | "fee";

export interface TransactionLike {
  id: string;
  direction: TransactionDirection;
  amountMinor: number;
  occurredAt: Date;
  categoryId?: string | null;
}

/**
 * §5.4: transfers between a user's own accounts MUST NOT count as income or
 * expense. This is the single place that decides inclusion, so no call site
 * can "forget" to filter transfers out.
 */
export function isCountedTowardCashFlow(direction: TransactionDirection): boolean {
  return direction === "income" || direction === "expense" || direction === "fee";
}

export function sumIncomeExpense(transactions: TransactionLike[]): {
  incomeMinor: number;
  expenseMinor: number; // includes fees, per §5.4 ("M-Pesa transaction fees ARE expenses")
} {
  let incomeMinor = 0;
  let expenseMinor = 0;
  for (const t of transactions) {
    if (t.direction === "income") incomeMinor += t.amountMinor;
    if (t.direction === "expense" || t.direction === "fee") expenseMinor += t.amountMinor;
  }
  return { incomeMinor, expenseMinor };
}

/**
 * §5.5 projected overspend: projected = spent_so_far ÷ days_elapsed × days_in_period.
 * Only meaningful after 3+ days of data, per spec — callers check `daysElapsed >= 3`
 * before displaying this; the function itself just computes the number.
 */
export function projectedSpend(params: {
  spentSoFarMinor: number;
  daysElapsed: number;
  daysInPeriod: number;
}): number {
  const { spentSoFarMinor, daysElapsed, daysInPeriod } = params;
  if (daysElapsed <= 0) return 0;
  return Math.round((spentSoFarMinor / daysElapsed) * daysInPeriod);
}

export interface SafeToSpendInput {
  /** Balances of only the accounts the user chose to include (A_incl, §5.6). */
  includedAccountBalancesMinor: number[];
  billsDueBeforeEndMinor: number;
  plannedSavingsBeforeEndMinor: number;
  reserveMinor: number;
  daysRemainingUntilEnd: number; // for the per-day variant
}

export interface SafeToSpendResult {
  totalMinor: number;
  perDayMinor: number;
  isShort: boolean;
  shortByMinor: number;
}

/**
 * §5.6 SafeToSpend = Σ(included account balances) − bills due before d
 *                    − planned savings before d − reserve.
 * Every component is returned so the UI can show them individually (spec:
 * "Show every component... Never imply access to money that isn't connected").
 */
export function calculateSafeToSpend(input: SafeToSpendInput): SafeToSpendResult {
  const balanceTotal = input.includedAccountBalancesMinor.reduce((a, b) => a + b, 0);
  const totalMinor =
    balanceTotal -
    input.billsDueBeforeEndMinor -
    input.plannedSavingsBeforeEndMinor -
    input.reserveMinor;

  const perDayMinor =
    input.daysRemainingUntilEnd > 0 ? Math.floor(totalMinor / input.daysRemainingUntilEnd) : totalMinor;

  return {
    totalMinor,
    perDayMinor,
    isShort: totalMinor < 0,
    shortByMinor: totalMinor < 0 ? Math.abs(totalMinor) : 0,
  };
}

export type DebtPayoffMethod = "avalanche" | "snowball";

export interface DebtLike {
  id: string;
  currentBalanceMinor: number;
  interestRatePct: number | null; // monthly rate the user entered, or null if unknown
  minimumPaymentMinor: number;
}

export interface DebtPayoffStep {
  debtId: string;
  monthIndex: number;
  paymentMinor: number;
  remainingBalanceMinor: number;
}

/**
 * §5.8 repayment planner. This is explicitly labelled "not financial advice" and
 * an estimate in the UI — the function only produces the schedule under the
 * user-chosen method and a user-supplied extra monthly amount to apply beyond
 * minimums, applied snowball-first (smallest balance) or avalanche-first
 * (highest interest rate).
 */
export function planDebtPayoff(
  debts: DebtLike[],
  method: DebtPayoffMethod,
  extraMonthlyMinor: number,
  maxMonths = 600,
): DebtPayoffStep[] {
  const balances = new Map(debts.map((d) => [d.id, d.currentBalanceMinor]));
  const steps: DebtPayoffStep[] = [];

  const order = [...debts].sort((a, b) =>
    method === "avalanche"
      ? (b.interestRatePct ?? 0) - (a.interestRatePct ?? 0)
      : a.currentBalanceMinor - b.currentBalanceMinor,
  );

  for (let month = 1; month <= maxMonths; month++) {
    let extraPool = extraMonthlyMinor;
    let anyRemaining = false;

    for (const debt of order) {
      const balance = balances.get(debt.id) ?? 0;
      if (balance <= 0) continue;
      anyRemaining = true;

      const monthlyRate = (debt.interestRatePct ?? 0) / 100;
      const interest = Math.round(balance * monthlyRate);
      const basePayment = Math.min(debt.minimumPaymentMinor, balance + interest);
      let payment = basePayment;

      if (extraPool > 0) {
        const extraApplied = Math.min(extraPool, balance + interest - basePayment);
        if (extraApplied > 0) {
          payment += extraApplied;
          extraPool -= extraApplied;
        }
      }

      const remaining = Math.max(0, balance + interest - payment);
      balances.set(debt.id, remaining);
      steps.push({ debtId: debt.id, monthIndex: month, paymentMinor: payment, remainingBalanceMinor: remaining });
    }

    if (!anyRemaining) break;
  }

  return steps;
}

/**
 * §6.2: the M-Pesa transaction code is the de-duplication key across manual,
 * paste and statement capture. The DB also enforces this with a unique index
 * (migrations/0002_finance.sql); this helper is for pre-insert client-side checks.
 */
export function isDuplicateMpesaCode(existingCodes: Set<string>, candidateCode: string | null): boolean {
  if (!candidateCode) return false;
  return existingCodes.has(candidateCode);
}
