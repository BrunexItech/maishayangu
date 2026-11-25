import type { FastifyInstance } from "fastify";
import { requireAuth } from "../auth/middleware.js";
import { withUserTransaction } from "../../core/db.js";
import {
  createActivityLogSchema,
  createBpMeasurementSchema,
  createGlucoseMeasurementSchema,
  createHydrationLogSchema,
  createMoodLogSchema,
  createSleepLogSchema,
  createWeightMeasurementSchema,
} from "./schemas.js";
import { classifyBloodPressure, classifyGlucose, classifyWeightOrWaist, detectHighTrend } from "./thresholds.js";
import { computeSleepSession } from "./domain.js";
import {
  completeAppointmentSchema,
  createAppointmentSchema,
  createMedicationSchema,
  recordMedicationEventSchema,
} from "./medication_schemas.js";

export async function healthRoutes(app: FastifyInstance): Promise<void> {
  app.addHook("preHandler", requireAuth);

  // §7.1: measurements are never stored with a cached diagnosis-like verdict —
  // classification is computed here, on write, purely to hand back to the
  // client so an emergency message can be shown immediately ("before any
  // logging or AI step" means before anything ELSE happens next, not before
  // the value itself is saved — the original value is always saved first).

  app.post("/health/measurements/bp", async (req) => {
    const body = createBpMeasurementSchema.parse(req.body);
    const classification = classifyBloodPressure(body.systolic, body.diastolic);

    const measurement = await withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into health_measurements (user_id, type, value_json, context, measured_at, notes)
         values ($1, 'bp', $2, $3, $4, $5) returning *`,
        [
          req.userId,
          JSON.stringify({ systolic: body.systolic, diastolic: body.diastolic }),
          [body.arm, body.position].filter(Boolean).join(" / ") || null,
          body.measuredAt,
          body.notes ?? null,
        ],
      );
      return rows[0];
    });

    const trend = await checkTrend(req.userId!, "bp");
    return { measurement, classification, trendFlag: trend };
  });

  app.post("/health/measurements/glucose", async (req) => {
    const body = createGlucoseMeasurementSchema.parse(req.body);
    const classification = classifyGlucose(body.mmolPerL, body.context);

    const measurement = await withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into health_measurements (user_id, type, value_json, unit, context, measured_at, notes)
         values ($1, 'glucose', $2, 'mmol/L', $3, $4, $5) returning *`,
        [req.userId, JSON.stringify({ value: body.mmolPerL }), body.context, body.measuredAt, body.notes ?? null],
      );
      return rows[0];
    });

    const trend = await checkTrend(req.userId!, "glucose");
    return { measurement, classification, trendFlag: trend };
  });

  app.post("/health/measurements/weight", async (req) => {
    const body = createWeightMeasurementSchema.parse(req.body);
    const classification = classifyWeightOrWaist(); // §7.1: always neutral, never alarming

    const measurement = await withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into health_measurements (user_id, type, value_json, unit, measured_at, notes)
         values ($1, 'weight', $2, 'kg', $3, $4) returning *`,
        [req.userId, JSON.stringify({ value: body.kg }), body.measuredAt, body.notes ?? null],
      );
      return rows[0];
    });

    return { measurement, classification };
  });

  app.get("/health/measurements", async (req) => {
    const query = req.query as { type?: string; from?: string; to?: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `select * from health_measurements
         where user_id = $1 and deleted_at is null
           and ($2::text is null or type = $2)
           and ($3::timestamptz is null or measured_at >= $3)
           and ($4::timestamptz is null or measured_at <= $4)
         order by measured_at desc`,
        [req.userId, query.type ?? null, query.from ?? null, query.to ?? null],
      );
      return rows;
    });
  });

  app.delete("/health/measurements/:id", async (req) => {
    const { id } = req.params as { id: string };
    return withUserTransaction(req.userId!, async (client) => {
      await client.query("update health_measurements set deleted_at = now() where id = $1", [id]);
      return { status: "ok" };
    });
  });

  // --- Fitness / hydration / sleep / mood (§9, §10 mood only) --------------

  app.post("/activity-logs", async (req) => {
    const body = createActivityLogSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into activity_logs (user_id, type, duration_minutes, intensity, distance_km, steps, occurred_at, notes)
         values ($1,$2,$3,$4,$5,$6,$7,$8) returning *`,
        [req.userId, body.type, body.durationMinutes, body.intensity ?? null, body.distanceKm ?? null, body.steps ?? null, body.occurredAt, body.notes ?? null],
      );
      return rows[0];
    });
  });

  app.get("/activity-logs", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("select * from activity_logs where user_id = $1 order by occurred_at desc", [req.userId]);
      return rows;
    });
  });

  app.post("/hydration-logs", async (req) => {
    const body = createHydrationLogSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "insert into hydration_logs (user_id, amount_ml, occurred_at) values ($1,$2,$3) returning *",
        [req.userId, body.amountMl, body.occurredAt],
      );
      return rows[0];
    });
  });

  // §9.3: daily total resets on the user's LOCAL date — the client passes
  // its own local date string so the server never guesses a timezone.
  app.get("/hydration-logs/daily-total", async (req) => {
    const query = req.query as { localDate: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `select coalesce(sum(amount_ml), 0) as total_ml from hydration_logs
         where user_id = $1 and occurred_at::date = $2::date`,
        [req.userId, query.localDate],
      );
      return { localDate: query.localDate, totalMl: Number(rows[0].total_ml) };
    });
  });

  app.post("/sleep-logs", async (req) => {
    const body = createSleepLogSchema.parse(req.body);
    const session = computeSleepSession({
      startedAtIso: body.startedAt.toISOString(),
      endedAtIso: body.endedAt.toISOString(),
      utcOffsetMinutes: body.utcOffsetMinutes,
    });

    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into sleep_logs (user_id, started_at, ended_at, duration_minutes, wake_date, quality, interruptions, naps_minutes, notes)
         values ($1,$2,$3,$4,$5,$6,$7,$8,$9) returning *`,
        [
          req.userId,
          body.startedAt,
          body.endedAt,
          session.durationMinutes,
          session.wakeDateLocal,
          body.quality ?? null,
          body.interruptions,
          body.napsMinutes,
          body.notes ?? null,
        ],
      );
      return rows[0];
    });
  });

  app.get("/sleep-logs", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("select * from sleep_logs where user_id = $1 order by wake_date desc", [req.userId]);
      return rows;
    });
  });

  app.post("/mood-logs", async (req) => {
    const body = createMoodLogSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into mood_logs (user_id, scale_value, emotion_tags, stress_rating, energy_rating, occurred_at)
         values ($1,$2,$3,$4,$5,$6) returning *`,
        [req.userId, body.scaleValue, body.emotionTags, body.stressRating ?? null, body.energyRating ?? null, body.occurredAt],
      );
      return rows[0];
    });
  });

  app.get("/mood-logs", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from mood_logs where user_id = $1 order by occurred_at desc limit 100",
        [req.userId],
      );
      return rows;
    });
  });

  // --- Medication reminders (§7.2) -----------------------------------------
  // "the app MUST NOT prescribe, change doses, stop medication or suggest
  // substitutions" — this module only ever records the user's or
  // clinician's existing instructions, never generates or alters them.

  app.post("/medications", async (req) => {
    const body = createMedicationSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into medications (user_id, name, dose_instructions, schedule_json, start_date, end_date, notes)
         values ($1,$2,$3,$4,$5,$6,$7) returning *`,
        [req.userId, body.name, body.doseInstructions ?? null, body.schedule, body.startDate ?? null, body.endDate ?? null, body.notes ?? null],
      );
      return rows[0];
    });
  });

  app.get("/medications", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from medications where user_id = $1 and status != 'archived' order by created_at",
        [req.userId],
      );
      return rows;
    });
  });

  // §7.2 acceptance criterion: "adherence is recorded without shaming; no
  // automatic dose recommendations" — this just logs what the user reports.
  app.post("/medications/:medicationId/events", async (req) => {
    const { medicationId } = req.params as { medicationId: string };
    const body = recordMedicationEventSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into medication_events (medication_id, scheduled_at, status, recorded_at)
         values ($1,$2,$3, case when $3 != 'not_recorded' then now() else null end) returning *`,
        [medicationId, body.scheduledAt, body.status],
      );
      return rows[0];
    });
  });

  app.get("/medications/:medicationId/events", async (req) => {
    const { medicationId } = req.params as { medicationId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from medication_events where medication_id = $1 order by scheduled_at desc",
        [medicationId],
      );
      return rows;
    });
  });

  app.post("/medications/:medicationId/pause", async (req) => {
    const { medicationId } = req.params as { medicationId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query("update medications set status = 'paused' where id = $1 returning *", [medicationId]);
      return rows[0];
    });
  });

  // --- Appointments (§7.3) --------------------------------------------------

  app.post("/appointments", async (req) => {
    const body = createAppointmentSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        `insert into appointments (user_id, title, provider, facility, scheduled_at, preparation_notes)
         values ($1,$2,$3,$4,$5,$6) returning *`,
        [req.userId, body.title, body.provider ?? null, body.facility ?? null, body.scheduledAt, body.preparationNotes ?? null],
      );
      return rows[0];
    });
  });

  app.get("/appointments", async (req) => {
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "select * from appointments where user_id = $1 order by scheduled_at",
        [req.userId],
      );
      return rows;
    });
  });

  app.post("/appointments/:appointmentId/complete", async (req) => {
    const { appointmentId } = req.params as { appointmentId: string };
    const body = completeAppointmentSchema.parse(req.body);
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "update appointments set status = 'completed', post_visit_notes = $1 where id = $2 returning *",
        [body.postVisitNotes ?? null, appointmentId],
      );
      return rows[0];
    });
  });

  app.post("/appointments/:appointmentId/cancel", async (req) => {
    const { appointmentId } = req.params as { appointmentId: string };
    return withUserTransaction(req.userId!, async (client) => {
      const { rows } = await client.query(
        "update appointments set status = 'cancelled' where id = $1 returning *",
        [appointmentId],
      );
      return rows[0];
    });
  });
}

async function checkTrend(userId: string, type: "bp" | "glucose"): Promise<boolean> {
  return withUserTransaction(userId, async (client) => {
    const { rows } = await client.query(
      `select value_json, context, measured_at::date::text as occurred_on_date
       from health_measurements
       where user_id = $1 and type = $2 and deleted_at is null
       order by measured_at desc limit 10`,
      [userId, type],
    );
    const points = rows.map((r) => {
      const classification =
        type === "bp"
          ? classifyBloodPressure(r.value_json.systolic, r.value_json.diastolic)
          : classifyGlucose(r.value_json.value, r.context);
      return { band: classification.band, occurredOnDate: r.occurred_on_date as string };
    });
    return detectHighTrend(points);
  });
}
