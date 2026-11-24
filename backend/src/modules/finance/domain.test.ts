import { describe, expect, it } from "vitest";
import {
  calculateSafeToSpend,
  isCountedTowardCashFlow,
  isDuplicateMpesaCode,
  planDebtPayoff,
  projectedSpend,
  sumIncomeExpense,
  type TransactionLike,
} from "./domain.js";

describe("transfers never count as income or expense (§5.4)", () => {
  it("excludes transfer direction from cash flow", () => {
    expect(isCountedTowardCashFlow("transfer")).toBe(false);
    expect(isCountedTowardCashFlow("income")).toBe(true);
    expect(isCountedTowardCashFlow("expense")).toBe(true);
    expect(isCountedTowardCashFlow("fee")).toBe(true);
  });

  it("sumIncomeExpense ignores transfers but counts fees as expense", () => {
    const transactions: TransactionLike[] = [
      { id: "1", direction: "income", amountMinor: 10_000, occurredAt: new Date() },
      { id: "2", direction: "expense", amountMinor: 3_000, occurredAt: new Date() },
      { id: "3", direction: "transfer", amountMinor: 5_000, occurredAt: new Date() }, // M-Pesa -> bank
      { id: "4", direction: "fee", amountMinor: 50, occurredAt: new Date() }, // M-Pesa transaction cost
    ];
    const { incomeMinor, expenseMinor } = sumIncomeExpense(transactions);
    expect(incomeMinor).toBe(10_000);
    expect(expenseMinor).toBe(3_050);
  });
});

describe("projected overspend (§5.5)", () => {
  it("matches the spec formula: spent_so_far / days_elapsed * days_in_period", () => {
    expect(projectedSpend({ spentSoFarMinor: 9_000, daysElapsed: 3, daysInPeriod: 30 })).toBe(90_000);
  });

  it("returns 0 when no days have elapsed yet, instead of dividing by zero", () => {
    expect(projectedSpend({ spentSoFarMinor: 1_000, daysElapsed: 0, daysInPeriod: 30 })).toBe(0);
  });
});

describe("safe-to-spend (§5.6)", () => {
  it("is reproducible from its stated components", () => {
    const result = calculateSafeToSpend({
      includedAccountBalancesMinor: [50_000, 20_000],
      billsDueBeforeEndMinor: 15_000,
      plannedSavingsBeforeEndMinor: 5_000,
      reserveMinor: 2_000,
      daysRemainingUntilEnd: 10,
    });
    // 70,000 - 15,000 - 5,000 - 2,000 = 48,000
    expect(result.totalMinor).toBe(48_000);
    expect(result.perDayMinor).toBe(4_800);
    expect(result.isShort).toBe(false);
  });

  it("flags a shortfall with the exact shortfall amount, never a negative 'available' number silently", () => {
    const result = calculateSafeToSpend({
      includedAccountBalancesMinor: [10_000],
      billsDueBeforeEndMinor: 15_000,
      plannedSavingsBeforeEndMinor: 0,
      reserveMinor: 0,
      daysRemainingUntilEnd: 5,
    });
    expect(result.totalMinor).toBe(-5_000);
    expect(result.isShort).toBe(true);
    expect(result.shortByMinor).toBe(5_000);
  });
});

describe("debt payoff planner (§5.8)", () => {
  const debts = [
    { id: "fuliza", currentBalanceMinor: 5_000, interestRatePct: 1, minimumPaymentMinor: 5_000 },
    { id: "tala", currentBalanceMinor: 50_000, interestRatePct: 15, minimumPaymentMinor: 5_000 },
  ];

  it("avalanche pays the highest-interest debt first with the extra amount", () => {
    const steps = planDebtPayoff(debts, "avalanche", 10_000);
    const firstMonthTala = steps.find((s) => s.debtId === "tala" && s.monthIndex === 1)!;
    const firstMonthFuliza = steps.find((s) => s.debtId === "fuliza" && s.monthIndex === 1)!;
    // Tala has the higher rate (15% > 1%), so it should receive the extra payment, not just its minimum.
    expect(firstMonthTala.paymentMinor).toBeGreaterThan(5_000);
    expect(firstMonthFuliza.paymentMinor).toBe(5_000);
  });

  it("snowball pays off the smallest balance first", () => {
    const steps = planDebtPayoff(debts, "snowball", 10_000);
    const fulizaSteps = steps.filter((s) => s.debtId === "fuliza");
    // Fuliza (5,000) is smaller than Tala (50,000), so it should clear within the first couple of months.
    expect(fulizaSteps.length).toBeLessThanOrEqual(2);
    expect(fulizaSteps.at(-1)!.remainingBalanceMinor).toBe(0);
  });

  it("never produces a negative balance and terminates", () => {
    const steps = planDebtPayoff(debts, "avalanche", 100_000);
    for (const step of steps) {
      expect(step.remainingBalanceMinor).toBeGreaterThanOrEqual(0);
    }
    expect(steps.length).toBeGreaterThan(0);
  });
});

describe("M-Pesa de-duplication key (§6.2)", () => {
  it("flags a transaction code that has already been imported", () => {
    const existing = new Set(["TKA1B2C3D4"]);
    expect(isDuplicateMpesaCode(existing, "TKA1B2C3D4")).toBe(true);
    expect(isDuplicateMpesaCode(existing, "TKZ9Y8X7W6")).toBe(false);
    expect(isDuplicateMpesaCode(existing, null)).toBe(false);
  });
});
