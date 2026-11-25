import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import { hasAiAccessConsent } from "./permission_broker.js";
import { getHabitStreakSummary, getSpendingSummary } from "./tools.js";
import { CRISIS_RESOURCES, CRISIS_RESPONSE_MESSAGE, detectCrisisLanguage } from "./safety.js";

const askSchema = z.object({ question: z.string().min(1).max(1000) });

/**
 * §12.1 Maisha AI. No LLM provider is configured yet
 * (docs/product/open_decisions.md #6 — needs a zero-retention contract
 * before any real user data goes to one). This endpoint answers a small,
 * honest set of known intents by calling the same typed tools a real LLM
 * would call (tools.ts), grounded in the user's own data, rather than
 * fabricating general chat capability the app doesn't have (§16.1 rule 3).
 */
export async function aiRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  app.post("/ai/ask", async (req) => {
    const { question } = askSchema.parse(req.body);

    // Safety layer runs before any data access or tool call — §10/§12.1.
    if (detectCrisisLanguage(question)) {
      await withUserTransaction(req.userId!, async (client) => {
        await client.query(
          "insert into ai_tool_audit (user_id, tool_name, data_categories_accessed) values ($1, 'crisis_protocol', '{}')",
          [req.userId],
        );
      });
      return {
        type: "crisis_response",
        message: CRISIS_RESPONSE_MESSAGE,
        resources: CRISIS_RESOURCES,
      };
    }

    const hasConsent = await withUserTransaction(req.userId!, (client) => hasAiAccessConsent(client, req.userId!));
    if (!hasConsent) {
      return {
        type: "consent_required",
        message: "Maisha AI can only read your data once you turn this on in your privacy settings.",
      };
    }

    const lower = question.toLowerCase();
    const asksAboutSpending = /spend|spent|expense|budget|money/.test(lower);
    const asksAboutHabits = /habit|streak/.test(lower);

    if (asksAboutSpending) {
      const result = await withUserTransaction(req.userId!, (client) =>
        getSpendingSummary(client, req.userId!, "this_month"),
      );
      await logToolCall(req.userId!, "get_spending_summary", result.dataCategoriesAccessed);
      return {
        type: "grounded_answer",
        message: `This month you've recorded ${formatKsh(result.incomeMinor)} income and ${formatKsh(result.expenseMinor)} expenses.`,
        dataUsed: result.dataCategoriesAccessed,
        source: "get_spending_summary",
      };
    }

    if (asksAboutHabits) {
      const result = await withUserTransaction(req.userId!, (client) => getHabitStreakSummary(client, req.userId!));
      await logToolCall(req.userId!, "get_habit_streak_summary", result.dataCategoriesAccessed);
      if (result.habits.length === 0) {
        return { type: "grounded_answer", message: "You don't have any active habits yet.", dataUsed: result.dataCategoriesAccessed };
      }
      const lines = result.habits.map((h) => `${h.name}: ${h.currentStreak} day streak`).join("; ");
      return { type: "grounded_answer", message: lines, dataUsed: result.dataCategoriesAccessed, source: "get_habit_streak_summary" };
    }

    return {
      type: "unsupported",
      message:
        "Maisha AI can currently only answer questions about your spending this month or your habit streaks. " +
        "General conversation isn't available yet.",
    };
  });
}

async function logToolCall(userId: string, toolName: string, dataCategoriesAccessed: string[]): Promise<void> {
  await withUserTransaction(userId, async (client) => {
    await client.query(
      "insert into ai_tool_audit (user_id, tool_name, data_categories_accessed) values ($1, $2, $3)",
      [userId, toolName, dataCategoriesAccessed],
    );
  });
}

function formatKsh(amountMinor: number): string {
  const shillings = amountMinor / 100;
  return `KSh ${shillings.toLocaleString()}`;
}
