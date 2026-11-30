import type { FastifyInstance } from "fastify";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import {
  createActionStepSchema,
  createGoalLinkSchema,
  createGoalSchema,
  createHabitSchema,
  createMilestoneSchema,
  createReflectionSchema,
  createRoutineSchema,
  createTaskSchema,
  logHabitSchema,
  recordGoalProgressSchema,
  updateActionStepSchema,
  updateGoalSchema,
  updateHabitSchema,
  updateMilestoneSchema,
  updateReflectionSchema,
  updateRoutineSchema,
  updateUserReportedProgressSchema,
} from "./schemas.js";
import { calculateGoalProgress, calculateStreak, expandScheduledDates } from "./domain.js";

export async function productivityRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  // --- Habits (§11.1) ------------------------------------------------------

  app.post("/habits", async (req) => {
    const body = createHabitSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into habits (
           user_id, name, category, description, frequency, streaks_enabled, streak_grace_days_per_week,
           tracking_type, target_value, target_unit, icon, schedule_time
         ) values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12) returning *`,
        [
          req.userId,
          body.name,
          body.category ?? null,
          body.description ?? null,
          body.frequency,
          body.streaksEnabled,
          body.streakGraceDaysPerWeek,
          body.trackingType,
          body.targetValue ?? null,
          body.targetUnit ?? null,
          body.icon ?? null,
          body.scheduleTime ?? null,
        ],
      );
      return rows[0];
    });
  });

  app.get("/habits", async (req) => {
    const query = req.query as { status?: string };
    return withUserTransaction(req.userId!, async (client) => {
      if (query.status) {
        const { rows } = await client.query("select * from habits where user_id = $1 and status = $2 order by created_at", [
          req.userId,
          query.status,
        ]);
        return rows;
      }
      const { rows } = await client.query(
        "select * from habits where user_id = $1 and status != 'archived' order by created_at",
        [req.userId],
      );
      return rows;
    });
  });

  app.get("/habits/:habitId", async (req) => {
    const { habitId } = req.params as { habitId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("select * from habits where id = $1 and user_id = $2", [habitId, req.userId]);
      return rows[0] ?? { error: "not_found" };
    });
  });

  app.patch("/habits/:habitId", async (req) => {
    const { habitId } = req.params as { habitId: string };
    const body = updateHabitSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `update habits set
           name = coalesce($3, name),
           category = coalesce($4, category),
           description = coalesce($5, description),
           frequency = coalesce($6, frequency),
           streaks_enabled = coalesce($7, streaks_enabled),
           streak_grace_days_per_week = coalesce($8, streak_grace_days_per_week),
           status = coalesce($9, status),
           tracking_type = coalesce($10, tracking_type),
           target_value = coalesce($11, target_value),
           target_unit = coalesce($12, target_unit),
           icon = coalesce($13, icon),
           schedule_time = coalesce($14, schedule_time),
           updated_at = now()
         where id = $1 and user_id = $2
         returning *`,
        [
          habitId,
          req.userId,
          body.name ?? null,
          body.category ?? null,
          body.description ?? null,
          body.frequency ?? null,
          body.streaksEnabled ?? null,
          body.streakGraceDaysPerWeek ?? null,
          body.status ?? null,
          body.trackingType ?? null,
          body.targetValue ?? null,
          body.targetUnit ?? null,
          body.icon ?? null,
          body.scheduleTime ?? null,
        ],
      );
      return rows[0] ?? { error: "not_found" };
    });
  });

  // §7 "deletion must require confirmation" is a client-side concern — this
  // is a real hard delete; archiving (PATCH status='archived') is the
  // reversible alternative and what the habit list/UI defaults to offering.
  app.delete("/habits/:habitId", async (req) => {
    const { habitId } = req.params as { habitId: string };
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("delete from habits where id = $1 and user_id = $2", [habitId, req.userId]);
      return { deleted: true };
    });
  });

  // §9 habit history: real completion records, not derived/estimated.
  app.get("/habits/:habitId/logs", async (req) => {
    const { habitId } = req.params as { habitId: string };
    const query = req.query as { from?: string; to?: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows: owned } = await client.query("select 1 from habits where id = $1 and user_id = $2", [habitId, req.userId]);
      if (owned.length === 0) return { error: "not_found" };
      const { rows } = await client.query(
        `select occurred_on::text as occurred_on, status, value, recorded_at from habit_logs
         where habit_id = $1
           and ($2::date is null or occurred_on >= $2)
           and ($3::date is null or occurred_on <= $3)
         order by occurred_on desc`,
        [habitId, query.from ?? null, query.to ?? null],
      );
      return rows;
    });
  });

  app.post("/habits/:habitId/logs", async (req) => {
    const { habitId } = req.params as { habitId: string };
    const body = logHabitSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into habit_logs (habit_id, occurred_on, status, value)
         values ($1,$2,$3,$4)
         on conflict (habit_id, occurred_on) do update set status = excluded.status, value = excluded.value, recorded_at = now()
         returning *`,
        [habitId, body.occurredOn, body.status, body.value ?? null],
      );
      return rows[0];
    });
  });

  // §11.1: streak is never computed just from logs — it's always relative to
  // what was actually scheduled, so an unscheduled day is never a "miss".
  app.get("/habits/:habitId/streak", async (req) => {
    const { habitId } = req.params as { habitId: string };
    const query = req.query as { from?: string; to?: string };
    const toIso = (query.to ?? new Date().toISOString()).slice(0, 10);
    const fromIso = (query.from ?? toIso).slice(0, 10);

    return withUserTransaction(req.userId!, async (client) => {
      const { rows: habitRows } = await client.query(
        "select frequency, streaks_enabled, streak_grace_days_per_week from habits where id = $1",
        [habitId],
      );
      const habit = habitRows[0];
      if (!habit) return { error: "not_found" };
      if (!habit.streaks_enabled) return { streaksEnabled: false };

      const { rows: logRows } = await client.query(
        "select occurred_on::text as occurred_on, status from habit_logs where habit_id = $1 and occurred_on between $2 and $3",
        [habitId, fromIso, toIso],
      );

      const scheduled = expandScheduledDates(habit.frequency, fromIso, toIso);
      const streak = calculateStreak(
        scheduled,
        logRows.map((r) => ({ occurredOn: r.occurred_on, status: r.status })),
        habit.streak_grace_days_per_week,
      );
      return { streaksEnabled: true, ...streak };
    });
  });

  // --- Routines (Habits & Lifestyle §10/§11) --------------------------------

  app.post("/routines", async (req) => {
    const body = createRoutineSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into routines (user_id, name, description, schedule_days, start_time, steps)
         values ($1,$2,$3,$4,$5,$6) returning *`,
        [req.userId, body.name, body.description ?? null, JSON.stringify(body.scheduleDays), body.startTime ?? null, JSON.stringify(body.steps)],
      );
      return rows[0];
    });
  });

  app.get("/routines", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from routines where user_id = $1 and status != 'archived' order by created_at",
        [req.userId],
      );
      return rows;
    });
  });

  app.get("/routines/:routineId", async (req) => {
    const { routineId } = req.params as { routineId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("select * from routines where id = $1 and user_id = $2", [routineId, req.userId]);
      return rows[0] ?? { error: "not_found" };
    });
  });

  app.patch("/routines/:routineId", async (req) => {
    const { routineId } = req.params as { routineId: string };
    const body = updateRoutineSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `update routines set
           name = coalesce($3, name),
           description = coalesce($4, description),
           schedule_days = coalesce($5, schedule_days),
           start_time = coalesce($6, start_time),
           steps = coalesce($7, steps),
           status = coalesce($8, status),
           updated_at = now()
         where id = $1 and user_id = $2
         returning *`,
        [
          routineId,
          req.userId,
          body.name ?? null,
          body.description ?? null,
          body.scheduleDays ? JSON.stringify(body.scheduleDays) : null,
          body.startTime ?? null,
          body.steps ? JSON.stringify(body.steps) : null,
          body.status ?? null,
        ],
      );
      return rows[0] ?? { error: "not_found" };
    });
  });

  app.delete("/routines/:routineId", async (req) => {
    const { routineId } = req.params as { routineId: string };
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("delete from routines where id = $1 and user_id = $2", [routineId, req.userId]);
      return { deleted: true };
    });
  });

  // --- Goals (§11.2, Goals & Personal Growth module) ------------------------

  app.post("/goals", async (req) => {
    const body = createGoalSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into goals (
           user_id, title, category, description, reason, goal_type, target_date, priority,
           progress_method, linked_savings_goal_id, starting_value, target_value, current_value,
           unit, direction, is_private
         ) values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16) returning *`,
        [
          req.userId,
          body.title,
          body.category ?? null,
          body.description ?? null,
          body.reason ?? null,
          body.goalType,
          body.targetDate ?? null,
          body.priority,
          body.progressMethod,
          body.linkedSavingsGoalId ?? null,
          body.startingValue ?? null,
          body.targetValue ?? null,
          body.currentValue ?? body.startingValue ?? null,
          body.unit ?? null,
          body.direction,
          body.isPrivate,
        ],
      );
      return rows[0];
    });
  });

  app.get("/goals", async (req) => {
    const { status } = req.query as { status?: string };
    return withUserTransaction(req.userId!, async (client) => {
      if (status) {
        const { rows } = await client.query(
          "select * from goals where user_id = $1 and status = $2 order by created_at desc",
          [req.userId, status],
        );
        return rows;
      }
      const { rows } = await client.query(
        "select * from goals where user_id = $1 and status != 'archived' order by created_at desc",
        [req.userId],
      );
      return rows;
    });
  });

  app.get("/goals/:goalId", async (req) => {
    const { goalId } = req.params as { goalId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("select * from goals where id = $1 and user_id = $2", [goalId, req.userId]);
      return rows[0] ?? { error: "not_found" };
    });
  });

  app.patch("/goals/:goalId", async (req) => {
    const { goalId } = req.params as { goalId: string };
    const body = updateGoalSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `update goals set
           title = coalesce($1, title),
           category = coalesce($2, category),
           description = coalesce($3, description),
           reason = coalesce($4, reason),
           target_date = case when $5::boolean then $6 else target_date end,
           priority = coalesce($7, priority),
           status = coalesce($8, status),
           starting_value = coalesce($9, starting_value),
           target_value = coalesce($10, target_value),
           unit = coalesce($11, unit),
           direction = coalesce($12, direction),
           is_private = coalesce($13, is_private),
           completed_at = case when $8 = 'completed' then now() when $8 is not null then null else completed_at end,
           archived_at = case when $8 = 'archived' then now() else archived_at end,
           updated_at = now()
         where id = $14 and user_id = $15 returning *`,
        [
          body.title ?? null,
          body.category ?? null,
          body.description ?? null,
          body.reason ?? null,
          body.targetDate !== undefined,
          body.targetDate ?? null,
          body.priority ?? null,
          body.status ?? null,
          body.startingValue ?? null,
          body.targetValue ?? null,
          body.unit ?? null,
          body.direction ?? null,
          body.isPrivate ?? null,
          goalId,
          req.userId,
        ],
      );
      return rows[0] ?? { error: "not_found" };
    });
  });

  app.delete("/goals/:goalId", async (req) => {
    const { goalId } = req.params as { goalId: string };
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("delete from goals where id = $1 and user_id = $2", [goalId, req.userId]);
      return { deleted: true };
    });
  });

  app.get("/goals/:goalId/milestones", async (req) => {
    const { goalId } = req.params as { goalId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from goal_milestones where goal_id = $1 order by position, created_at",
        [goalId],
      );
      return rows;
    });
  });

  app.post("/goals/:goalId/milestones", async (req) => {
    const { goalId } = req.params as { goalId: string };
    const body = createMilestoneSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into goal_milestones (goal_id, title, description, due_date, weight, notes)
         values ($1,$2,$3,$4,$5,$6) returning *`,
        [goalId, body.title, body.description ?? null, body.dueDate ?? null, body.weight, body.notes ?? null],
      );
      return rows[0];
    });
  });

  app.patch("/goals/:goalId/milestones/:milestoneId", async (req) => {
    const { milestoneId } = req.params as { goalId: string; milestoneId: string };
    const body = updateMilestoneSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `update goal_milestones set
           title = coalesce($1, title),
           description = coalesce($2, description),
           due_date = case when $3::boolean then $4 else due_date end,
           weight = coalesce($5, weight),
           notes = coalesce($6, notes),
           status = coalesce($7, status),
           position = coalesce($8, position),
           completed_at = case when $7 = 'completed' then now() when $7 is not null then null else completed_at end,
           updated_at = now()
         where id = $9 returning *`,
        [
          body.title ?? null,
          body.description ?? null,
          body.dueDate !== undefined,
          body.dueDate ?? null,
          body.weight ?? null,
          body.notes ?? null,
          body.status ?? null,
          body.position ?? null,
          milestoneId,
        ],
      );
      return rows[0] ?? { error: "not_found" };
    });
  });

  app.post("/goals/:goalId/milestones/:milestoneId/complete", async (req) => {
    const { milestoneId } = req.params as { goalId: string; milestoneId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "update goal_milestones set completed_at = now(), status = 'completed' where id = $1 returning *",
        [milestoneId],
      );
      return rows[0];
    });
  });

  app.delete("/goals/:goalId/milestones/:milestoneId", async (req) => {
    const { milestoneId } = req.params as { goalId: string; milestoneId: string };
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("delete from goal_milestones where id = $1", [milestoneId]);
      return { deleted: true };
    });
  });

  // --- Goal action steps -----------------------------------------------------

  app.get("/goals/:goalId/action-steps", async (req) => {
    const { goalId } = req.params as { goalId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from goal_action_steps where goal_id = $1 order by position, created_at",
        [goalId],
      );
      return rows;
    });
  });

  app.post("/goals/:goalId/action-steps", async (req) => {
    const { goalId } = req.params as { goalId: string };
    const body = createActionStepSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into goal_action_steps (goal_id, title, description, due_date, priority, duration_minutes, notes)
         values ($1,$2,$3,$4,$5,$6,$7) returning *`,
        [goalId, body.title, body.description ?? null, body.dueDate ?? null, body.priority, body.durationMinutes ?? null, body.notes ?? null],
      );
      return rows[0];
    });
  });

  app.patch("/goals/:goalId/action-steps/:stepId", async (req) => {
    const { stepId } = req.params as { goalId: string; stepId: string };
    const body = updateActionStepSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `update goal_action_steps set
           title = coalesce($1, title),
           description = coalesce($2, description),
           due_date = case when $3::boolean then $4 else due_date end,
           priority = coalesce($5, priority),
           status = coalesce($6, status),
           duration_minutes = case when $7::boolean then $8 else duration_minutes end,
           notes = coalesce($9, notes),
           position = coalesce($10, position),
           completed_at = case when $6 = 'completed' then now() when $6 is not null then null else completed_at end,
           updated_at = now()
         where id = $11 returning *`,
        [
          body.title ?? null,
          body.description ?? null,
          body.dueDate !== undefined,
          body.dueDate ?? null,
          body.priority ?? null,
          body.status ?? null,
          body.durationMinutes !== undefined,
          body.durationMinutes ?? null,
          body.notes ?? null,
          body.position ?? null,
          stepId,
        ],
      );
      return rows[0] ?? { error: "not_found" };
    });
  });

  app.delete("/goals/:goalId/action-steps/:stepId", async (req) => {
    const { stepId } = req.params as { goalId: string; stepId: string };
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("delete from goal_action_steps where id = $1", [stepId]);
      return { deleted: true };
    });
  });

  // --- Goal progress (numeric history + user-reported fraction) -------------

  app.put("/goals/:goalId/progress", async (req) => {
    const { goalId } = req.params as { goalId: string };
    const body = updateUserReportedProgressSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "update goals set user_reported_fraction = $1 where id = $2 and progress_method = 'userReported' returning *",
        [body.fraction, goalId],
      );
      return rows[0];
    });
  });

  // §14: mode is explicit from the client — "setValue" replaces current_value,
  // "increment" adds to it — so the server never has to guess the user's intent.
  app.post("/goals/:goalId/progress-updates", async (req) => {
    const { goalId } = req.params as { goalId: string };
    const body = recordGoalProgressSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows: goalRows } = await client.query(
        "select current_value from goals where id = $1 and user_id = $2",
        [goalId, req.userId],
      );
      if (goalRows.length === 0) return { error: "not_found" };
      const previous = Number(goalRows[0].current_value ?? 0);
      const newValue = body.mode === "setValue" ? body.amount : previous + body.amount;
      const changeAmount = body.mode === "increment" ? body.amount : newValue - previous;

      const { rows: updated } = await client.query(
        "update goals set current_value = $1, updated_at = now() where id = $2 returning *",
        [newValue, goalId],
      );
      await client.query(
        "insert into goal_progress_updates (goal_id, value, change_amount, note, occurred_on) values ($1,$2,$3,$4, coalesce($5, current_date))",
        [goalId, newValue, changeAmount, body.note ?? null, body.occurredOn ?? null],
      );
      return updated[0];
    });
  });

  app.get("/goals/:goalId/progress-updates", async (req) => {
    const { goalId } = req.params as { goalId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from goal_progress_updates where goal_id = $1 order by occurred_on desc, created_at desc",
        [goalId],
      );
      return rows;
    });
  });

  // §11.2/§25: always returns which calculation method produced the number.
  app.get("/goals/:goalId/progress", async (req) => {
    const { goalId } = req.params as { goalId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows: goalRows } = await client.query("select * from goals where id = $1", [goalId]);
      const goal = goalRows[0];
      if (!goal) return { error: "not_found" };

      if (goal.progress_method === "savingsGoal" && goal.linked_savings_goal_id) {
        const { rows } = await client.query(
          "select current_minor_cached, target_minor from savings_goals where id = $1",
          [goal.linked_savings_goal_id],
        );
        const sg = rows[0];
        return calculateGoalProgress({
          method: "savingsGoal",
          savingsGoal: { currentMinor: Number(sg?.current_minor_cached ?? 0), targetMinor: Number(sg?.target_minor ?? 1) },
        });
      }

      if (goal.progress_method === "milestones") {
        const { rows } = await client.query(
          "select completed_at is not null as completed, weight from goal_milestones where goal_id = $1",
          [goalId],
        );
        return calculateGoalProgress({
          method: "milestones",
          milestones: rows.map((r) => ({ completed: r.completed, weight: Number(r.weight) })),
        });
      }

      if (goal.progress_method === "numeric") {
        return calculateGoalProgress({
          method: "numeric",
          numeric: {
            startingValue: Number(goal.starting_value ?? 0),
            currentValue: Number(goal.current_value ?? goal.starting_value ?? 0),
            targetValue: Number(goal.target_value ?? 0),
            direction: goal.direction,
          },
        });
      }

      if (goal.progress_method === "completion") {
        return calculateGoalProgress({ method: "completion", completion: { completed: goal.status === "completed" } });
      }

      return calculateGoalProgress({ method: "userReported", userReportedFraction: Number(goal.user_reported_fraction) });
    });
  });

  // --- Personal Growth Journal (goal reflections) ----------------------------

  app.get("/goal-reflections", async (req) => {
    const { goalId } = req.query as { goalId?: string };
    return withUserTransaction(req.userId!, async (client) => {
      if (goalId) {
        const { rows } = await client.query(
          "select * from goal_reflections where user_id = $1 and goal_id = $2 order by occurred_on desc, created_at desc",
          [req.userId, goalId],
        );
        return rows;
      }
      const { rows } = await client.query(
        "select * from goal_reflections where user_id = $1 order by occurred_on desc, created_at desc",
        [req.userId],
      );
      return rows;
    });
  });

  app.post("/goal-reflections", async (req) => {
    const body = createReflectionSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into goal_reflections (user_id, goal_id, milestone_id, title, body, tags, occurred_on)
         values ($1,$2,$3,$4,$5,$6, coalesce($7, current_date)) returning *`,
        [req.userId, body.goalId ?? null, body.milestoneId ?? null, body.title ?? null, body.body, JSON.stringify(body.tags), body.occurredOn ?? null],
      );
      return rows[0];
    });
  });

  app.patch("/goal-reflections/:reflectionId", async (req) => {
    const { reflectionId } = req.params as { reflectionId: string };
    const body = updateReflectionSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `update goal_reflections set
           title = coalesce($1, title),
           body = coalesce($2, body),
           tags = coalesce($3, tags),
           updated_at = now()
         where id = $4 and user_id = $5 returning *`,
        [body.title ?? null, body.body ?? null, body.tags ? JSON.stringify(body.tags) : null, reflectionId, req.userId],
      );
      return rows[0] ?? { error: "not_found" };
    });
  });

  app.delete("/goal-reflections/:reflectionId", async (req) => {
    const { reflectionId } = req.params as { reflectionId: string };
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("delete from goal_reflections where id = $1 and user_id = $2", [reflectionId, req.userId]);
      return { deleted: true };
    });
  });

  // §19 "link habits to goals" — goal_links is a generic polymorphic table
  // (0003_productivity.sql) that already existed but had no route.
  app.post("/goals/:goalId/links", async (req) => {
    const { goalId } = req.params as { goalId: string };
    const body = createGoalLinkSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows: owned } = await client.query("select 1 from goals where id = $1 and user_id = $2", [goalId, req.userId]);
      if (owned.length === 0) return { error: "not_found" };
      const { rows } = await client.query(
        "insert into goal_links (goal_id, linked_table, linked_id) values ($1,$2,$3) returning *",
        [goalId, body.linkedTable, body.linkedId],
      );
      return rows[0];
    });
  });

  app.get("/goals/:goalId/links", async (req) => {
    const { goalId } = req.params as { goalId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("select * from goal_links where goal_id = $1", [goalId]);
      return rows;
    });
  });

  app.delete("/goals/:goalId/links/:linkId", async (req) => {
    const { linkId } = req.params as { goalId: string; linkId: string };
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("delete from goal_links where id = $1", [linkId]);
      return { deleted: true };
    });
  });

  // --- Tasks / planner (§11.3) ----------------------------------------------

  app.post("/tasks", async (req) => {
    const body = createTaskSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into tasks (user_id, title, description, priority, due_at, category, habit_id, goal_id)
         values ($1,$2,$3,$4,$5,$6,$7,$8) returning *`,
        [req.userId, body.title, body.description ?? null, body.priority, body.dueAt ?? null, body.category ?? null, body.habitId ?? null, body.goalId ?? null],
      );
      return rows[0];
    });
  });

  app.get("/tasks", async (req) => {
    const query = req.query as { from?: string; to?: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `select * from tasks where user_id = $1
           and ($2::timestamptz is null or due_at >= $2)
           and ($3::timestamptz is null or due_at <= $3)
         order by due_at`,
        [req.userId, query.from ?? null, query.to ?? null],
      );
      return rows;
    });
  });

  app.post("/tasks/:taskId/complete", async (req) => {
    const { taskId } = req.params as { taskId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "update tasks set status = 'completed', completed_at = now() where id = $1 returning *",
        [taskId],
      );
      return rows[0];
    });
  });
}
