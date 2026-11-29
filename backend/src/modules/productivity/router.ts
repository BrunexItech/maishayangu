import type { FastifyInstance } from "fastify";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import {
  createGoalLinkSchema,
  createGoalSchema,
  createHabitSchema,
  createMilestoneSchema,
  createRoutineSchema,
  createTaskSchema,
  logHabitSchema,
  updateHabitSchema,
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

  // --- Goals (§11.2) --------------------------------------------------------

  app.post("/goals", async (req) => {
    const body = createGoalSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into goals (user_id, title, category, description, target_date, priority, progress_method, linked_savings_goal_id)
         values ($1,$2,$3,$4,$5,$6,$7,$8) returning *`,
        [
          req.userId,
          body.title,
          body.category ?? null,
          body.description ?? null,
          body.targetDate ?? null,
          body.priority,
          body.progressMethod,
          body.linkedSavingsGoalId ?? null,
        ],
      );
      return rows[0];
    });
  });

  app.get("/goals", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from goals where user_id = $1 and status != 'archived' order by created_at",
        [req.userId],
      );
      return rows;
    });
  });

  app.get("/goals/:goalId/milestones", async (req) => {
    const { goalId } = req.params as { goalId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("select * from goal_milestones where goal_id = $1", [goalId]);
      return rows;
    });
  });

  app.post("/goals/:goalId/milestones", async (req) => {
    const { goalId } = req.params as { goalId: string };
    const body = createMilestoneSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "insert into goal_milestones (goal_id, title, weight) values ($1,$2,$3) returning *",
        [goalId, body.title, body.weight],
      );
      return rows[0];
    });
  });

  app.post("/goals/:goalId/milestones/:milestoneId/complete", async (req) => {
    const { milestoneId } = req.params as { goalId: string; milestoneId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "update goal_milestones set completed_at = now() where id = $1 returning *",
        [milestoneId],
      );
      return rows[0];
    });
  });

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

  // §11.2: always returns which calculation method produced the number.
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

      return calculateGoalProgress({ method: "userReported", userReportedFraction: Number(goal.user_reported_fraction) });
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
