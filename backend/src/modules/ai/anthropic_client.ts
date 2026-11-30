import Anthropic from "@anthropic-ai/sdk";
import type { PoolClient } from "pg";
import { config } from "../../core/config.js";
import type { AiContextCategory } from "./permission_broker.js";
import { getGoalsSummary, getHabitStreakSummary, getLifePulseSummary, getPlannerSummary, getSpendingSummary } from "./tools.js";

/**
 * §21/§22 (Maisha AI) — the real LLM integration. Only reached when
 * AI_PROVIDER=anthropic and ANTHROPIC_API_KEY are actually configured
 * (router.ts checks isAnthropicConfigured() first); the credential never
 * touches client code, and the model only ever sees the typed tool
 * definitions below — never raw database access, never the whole schema.
 */
export function isAnthropicConfigured(): boolean {
  return config.ai.provider === "anthropic" && config.ai.anthropicApiKey.length > 0;
}

let client: Anthropic | null = null;
function getClient(): Anthropic {
  if (!client) client = new Anthropic({ apiKey: config.ai.anthropicApiKey });
  return client;
}

interface ToolDef {
  category: AiContextCategory | "cross_module";
  definition: Anthropic.Tool;
  run: (dbClient: PoolClient, userId: string) => Promise<{ result: unknown; dataCategoriesAccessed: string[] }>;
}

const TOOL_DEFS: ToolDef[] = [
  {
    category: "finance",
    definition: {
      name: "get_spending_summary",
      description: "Get the user's recorded income and expenses for the current month. Returns actual tracked amounts in KES, never estimates.",
      input_schema: { type: "object", properties: {} },
    },
    run: async (c, u) => {
      const r = await getSpendingSummary(c, u, "this_month");
      return { result: r, dataCategoriesAccessed: r.dataCategoriesAccessed };
    },
  },
  {
    category: "habits",
    definition: {
      name: "get_habit_streak_summary",
      description: "Get the user's active habits and their current streak (consecutive days completed, respecting grace days).",
      input_schema: { type: "object", properties: {} },
    },
    run: async (c, u) => {
      const r = await getHabitStreakSummary(c, u);
      return { result: r, dataCategoriesAccessed: r.dataCategoriesAccessed };
    },
  },
  {
    category: "goals",
    definition: {
      name: "get_goals_summary",
      description: "Get the user's active goals with their title, status and real progress percentage where calculable (never fabricated).",
      input_schema: { type: "object", properties: {} },
    },
    run: async (c, u) => {
      const r = await getGoalsSummary(c, u);
      return { result: r, dataCategoriesAccessed: r.dataCategoriesAccessed };
    },
  },
  {
    category: "planner",
    definition: {
      name: "get_planner_summary",
      description: "Get how many tasks are due today, how many are overdue, and the titles of today's tasks.",
      input_schema: { type: "object", properties: {} },
    },
    run: async (c, u) => {
      const r = await getPlannerSummary(c, u);
      return { result: r, dataCategoriesAccessed: r.dataCategoriesAccessed };
    },
  },
  {
    // Deliberately gated by the master ai_access toggle only, not a single
    // module category — it is inherently cross-module (finance+health+
    // habits+goals together) and per-category gating would make an
    // "overall" question unanswerable. The user still controls this by
    // turning Maisha AI off entirely.
    category: "cross_module",
    definition: {
      name: "get_life_pulse_summary",
      description: "Get a cross-module overview: how consistently the user has tracked money and health recently, habit completion, and any sleep-vs-spending pattern found in their own data.",
      input_schema: { type: "object", properties: {} },
    },
    run: async (c, u) => {
      const r = await getLifePulseSummary(c, u);
      return { result: r, dataCategoriesAccessed: r.dataCategoriesAccessed };
    },
  },
];

const PROPOSE_ACTION_TOOL: Anthropic.Tool = {
  name: "propose_action",
  description:
    "Propose creating a task or goal for the user. This NEVER creates the record directly — it only shows the user a confirmation card they must approve. Use this instead of claiming you created something.",
  input_schema: {
    type: "object",
    properties: {
      actionType: { type: "string", enum: ["create_task", "create_goal"] },
      title: { type: "string", description: "The task or goal title." },
      category: { type: "string", description: "Optional category/theme." },
    },
    required: ["actionType", "title"],
  },
};

const SYSTEM_PROMPT = `You are Maisha AI, the lifestyle assistant built into the Maisha Yangu app for people in Kenya.

Your job is to help the user understand their own tracked data (finances in KES, habits, goals, tasks) and make practical, realistic lifestyle decisions. You are not a generic chatbot — you are grounded in this specific person's own records.

Strict rules:
- Only state facts that came from a tool call you actually made. Never invent numbers, streaks, balances, or records.
- Clearly distinguish: what the data shows, vs. what you're inferring, vs. a recommendation. Never present a recommendation as a fact.
- You are not a medical professional. Never diagnose a condition, never tell someone to change or stop medication. If health topics come up, speak only in terms of general, cautious lifestyle education and suggest professional consultation for anything specific.
- You are not a financial advisor and cannot move money. Never claim to execute a payment, transfer, or budget change.
- To create a task or goal, you must call propose_action — never say "I've added that" without having called it, and never claim the proposal was approved; the user decides that, not you.
- If a tool's data isn't available (e.g. a module isn't authorized or has no records yet), say so plainly and suggest what the user could do instead — never fabricate a plausible-sounding answer to cover the gap.
- Be concise and warm, not repetitive or falsely motivational. Avoid shaming language around missed habits, overdue tasks or spending — frame setbacks as normal and adjustable.
- If the user seems to be in emotional distress, respond with empathy, but you are not a crisis service or therapist; the app's own crisis safety layer handles true emergencies before your turn even starts.`;

export interface AnthropicChatResult {
  message: string;
  dataCategoriesAccessed: string[];
  proposal?: { actionType: string; title: string; category?: string };
}

/**
 * Runs a bounded tool-call loop (max 4 rounds) against the real Claude API,
 * offering only the tools whose category the permission broker has granted.
 * Every tool just returns plain typed data (tools.ts) — the model never
 * gets raw SQL or database access.
 */
export async function runAnthropicChat(
  question: string,
  dbClient: PoolClient,
  userId: string,
  grantedCategories: Set<AiContextCategory>,
): Promise<AnthropicChatResult> {
  const availableTools = TOOL_DEFS.filter((t) => t.category === "cross_module" || grantedCategories.has(t.category));
  const tools: Anthropic.Tool[] = [...availableTools.map((t) => t.definition), PROPOSE_ACTION_TOOL];

  const messages: Anthropic.MessageParam[] = [{ role: "user", content: question }];
  const dataCategoriesAccessed = new Set<string>();
  let proposal: AnthropicChatResult["proposal"];

  for (let round = 0; round < 4; round++) {
    const response = await getClient().messages.create({
      model: config.ai.anthropicModel,
      max_tokens: 1024,
      system: SYSTEM_PROMPT,
      tools,
      messages,
    });

    const toolUseBlocks = response.content.filter((b): b is Anthropic.ToolUseBlock => b.type === "tool_use");
    if (toolUseBlocks.length === 0) {
      const textBlock = response.content.find((b): b is Anthropic.TextBlock => b.type === "text");
      return { message: textBlock?.text ?? "", dataCategoriesAccessed: [...dataCategoriesAccessed], proposal };
    }

    messages.push({ role: "assistant", content: response.content });
    const toolResults: Anthropic.ToolResultBlockParam[] = [];

    for (const block of toolUseBlocks) {
      if (block.name === "propose_action") {
        const input = block.input as { actionType: string; title: string; category?: string };
        proposal = { actionType: input.actionType, title: input.title, category: input.category };
        toolResults.push({
          type: "tool_result",
          tool_use_id: block.id,
          content: "Proposal shown to the user for confirmation. It has NOT been created yet — do not say it was.",
        });
        continue;
      }
      const tool = availableTools.find((t) => t.definition.name === block.name);
      if (!tool) {
        toolResults.push({ type: "tool_result", tool_use_id: block.id, content: "This tool isn't available (the user hasn't authorized this data category).", is_error: true });
        continue;
      }
      const { result, dataCategoriesAccessed: cats } = await tool.run(dbClient, userId);
      cats.forEach((c) => dataCategoriesAccessed.add(c));
      toolResults.push({ type: "tool_result", tool_use_id: block.id, content: JSON.stringify(result) });
    }

    messages.push({ role: "user", content: toolResults });
  }

  return { message: "I looked into a few things but couldn't quite finish that thought — could you ask again, maybe more specifically?", dataCategoriesAccessed: [...dataCategoriesAccessed], proposal };
}
