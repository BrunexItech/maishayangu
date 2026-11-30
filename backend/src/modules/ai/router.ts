import type { FastifyInstance } from "fastify";
import type { PoolClient } from "pg";
import { z } from "zod";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import { NotFoundError } from "../../core/errors.js";
import { getGrantedAiCategories, hasAiAccessConsent } from "./permission_broker.js";
import { extractDraftTaskTitle, getHabitStreakSummary, getLifePulseSummary, getSpendingSummary } from "./tools.js";
import { CRISIS_RESOURCES, CRISIS_RESPONSE_MESSAGE, detectCrisisLanguage } from "./safety.js";
import { isAnthropicConfigured, runAnthropicChat } from "./anthropic_client.js";

const askSchema = z.object({ question: z.string().min(1).max(1000) });

/**
 * §12.1/§21 Maisha AI. When AI_PROVIDER=anthropic and ANTHROPIC_API_KEY are
 * configured, real tool-calling (anthropic_client.ts) answers genuinely —
 * grounded only in the typed tools (tools.ts) the permission broker allows.
 * Otherwise (the honest default, docs/product/open_decisions.md #6) this
 * answers a small, known set of intents by calling the same tools directly,
 * rather than fabricating general chat capability the app doesn't have
 * (§16.1 rule 3) — the fallback below.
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

    if (isAnthropicConfigured()) {
      const grantedCategories = await withUserTransaction(req.userId!, (client) => getGrantedAiCategories(client, req.userId!));
      const result = await withUserTransaction(req.userId!, (client) => runAnthropicChat(question, client, req.userId!, grantedCategories));
      for (const category of result.dataCategoriesAccessed) {
        await logToolCall(req.userId!, "anthropic_tool_call", [category]);
      }
      if (result.proposal) {
        const proposedAction = result.proposal;
        const proposalRecord = await withUserTransaction(req.userId!, async (client) => {
          const conversationId = await findOrCreateConversation(client, req.userId!);
          const { rows } = await client.query<{ id: string; proposal_type: string; payload_json: { title: string; category?: string } }>(
            `insert into ai_action_proposals (conversation_id, proposal_type, payload_json)
             values ($1, $2, $3) returning id, proposal_type, payload_json`,
            [conversationId, proposedAction.actionType, JSON.stringify({ title: proposedAction.title, category: proposedAction.category })],
          );
          return rows[0]!;
        });
        return {
          type: "action_proposal",
          message: result.message,
          dataUsed: result.dataCategoriesAccessed,
          proposal: { id: proposalRecord.id, proposalType: proposalRecord.proposal_type, payload: proposalRecord.payload_json },
        };
      }
      return { type: "grounded_answer", message: result.message, dataUsed: result.dataCategoriesAccessed, source: "anthropic" };
    }

    // §12.1: "create draft tasks, reminders or goals with confirmation...
    // Write actions return an ai_action_proposal the user must confirm in
    // the UI." Checked before the read-only intents below — a message
    // asking to create something is never silently answered as if it were
    // a question instead.
    const draftTaskTitle = extractDraftTaskTitle(question);
    if (draftTaskTitle) {
      const proposal = await withUserTransaction(req.userId!, async (client) => {
        const conversationId = await findOrCreateConversation(client, req.userId!);
        const { rows } = await client.query<{ id: string; proposal_type: string; payload_json: { title: string } }>(
          `insert into ai_action_proposals (conversation_id, proposal_type, payload_json)
           values ($1, 'create_task', $2) returning id, proposal_type, payload_json`,
          [conversationId, JSON.stringify({ title: draftTaskTitle })],
        );
        return rows[0]!;
      });
      await logToolCall(req.userId!, "draft_task", ["tasks"]);
      return {
        type: "action_proposal",
        message: `I can add this as a task: "${draftTaskTitle}". Would you like me to?`,
        proposal: { id: proposal.id, proposalType: proposal.proposal_type, payload: proposal.payload_json },
      };
    }

    const lower = question.toLowerCase();
    const asksAboutLifePulse = /overall|how am i doing|life pulse|holistic|across|everything/.test(lower);
    const asksAboutSpending = !asksAboutLifePulse && /spend|spent|expense|budget|money/.test(lower);
    const asksAboutHabits = !asksAboutLifePulse && /habit|streak/.test(lower);

    if (asksAboutLifePulse) {
      const result = await withUserTransaction(req.userId!, (client) => getLifePulseSummary(client, req.userId!));
      await logToolCall(req.userId!, "get_life_pulse_summary", result.dataCategoriesAccessed);
      const parts = [
        `You've logged money activity on ${result.financeTrackingPercent}% of the last 7 days`,
        `health-related activity on ${result.healthLoggingPercent}%`,
      ];
      if (result.habitCompletionPercent != null) {
        parts.push(`and completed ${result.habitCompletionPercent}% of your habit check-ins`);
      }
      let message = `${parts.join(", ")}.`;
      if (result.sleepVsSpendingPattern.found) {
        message += ` On days you slept under 6 hours, your spending has tended to be about ${result.sleepVsSpendingPattern.percentHigher}% higher than on other days — that's a pattern in your own data, not a cause-and-effect claim.`;
      }
      return { type: "grounded_answer", message, dataUsed: result.dataCategoriesAccessed, source: "get_life_pulse_summary" };
    }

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
        "Maisha AI can currently only answer questions about your spending this month, your habit streaks, or " +
        "how things look overall across your data. General conversation isn't available yet.",
    };
  });

  app.get("/ai/proposals", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `select p.id, p.proposal_type, p.payload_json, p.status, p.created_at
         from ai_action_proposals p join ai_conversations c on c.id = p.conversation_id
         where c.user_id = $1 and p.status = 'pending' order by p.created_at desc`,
        [req.userId],
      );
      return rows;
    });
  });

  // Confirming is the only path that ever writes the real record — §12.1's
  // whole point is that a proposal by itself changes nothing.
  app.post("/ai/proposals/:id/confirm", async (req) => {
    const { id } = req.params as { id: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query<{ id: string; proposal_type: string; payload_json: { title: string; category?: string } }>(
        `select p.id, p.proposal_type, p.payload_json from ai_action_proposals p
         join ai_conversations c on c.id = p.conversation_id
         where p.id = $1 and c.user_id = $2 and p.status = 'pending'`,
        [id, req.userId],
      );
      const proposal = rows[0];
      if (!proposal) throw new NotFoundError("This proposal doesn't exist or was already resolved");

      if (proposal.proposal_type === "create_task") {
        await client.query("insert into tasks (user_id, title, category) values ($1, $2, $3)", [req.userId, proposal.payload_json.title, proposal.payload_json.category ?? null]);
      } else if (proposal.proposal_type === "create_goal") {
        await client.query(
          "insert into goals (user_id, title, category, goal_type, progress_method) values ($1, $2, $3, 'custom', 'userReported')",
          [req.userId, proposal.payload_json.title, proposal.payload_json.category ?? null],
        );
      }
      await client.query("update ai_action_proposals set status = 'confirmed' where id = $1", [id]);
      return { status: "confirmed" };
    });
  });

  app.post("/ai/proposals/:id/reject", async (req) => {
    const { id } = req.params as { id: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rowCount } = await client.query(
        `update ai_action_proposals set status = 'rejected'
         where id = $1 and status = 'pending'
           and conversation_id in (select id from ai_conversations where user_id = $2)`,
        [id, req.userId],
      );
      if (rowCount === 0) throw new NotFoundError("This proposal doesn't exist or was already resolved");
      return { status: "rejected" };
    });
  });
}

async function findOrCreateConversation(client: PoolClient, userId: string): Promise<string> {
  const { rows } = await client.query<{ id: string }>(
    "select id from ai_conversations where user_id = $1 order by started_at desc limit 1",
    [userId],
  );
  if (rows[0]) return rows[0].id;
  const inserted = await client.query<{ id: string }>(
    "insert into ai_conversations (user_id) values ($1) returning id",
    [userId],
  );
  return inserted.rows[0]!.id;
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
