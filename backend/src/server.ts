import Fastify, { type FastifyError } from "fastify";
import cors from "@fastify/cors";
import helmet from "@fastify/helmet";
import { ZodError } from "zod";
import { config } from "./core/config.js";
import { HttpError } from "./core/errors.js";
import { authRoutes } from "./modules/auth/router.js";
import { financeRoutes } from "./modules/finance/router.js";
import { productivityRoutes } from "./modules/productivity/router.js";
import { healthRoutes } from "./modules/health/router.js";
import { privacyRoutes } from "./modules/privacy/router.js";
import { aiRoutes } from "./modules/ai/router.js";
import { nutritionRoutes } from "./modules/nutrition/router.js";
import { journalRoutes } from "./modules/journal/router.js";
import { crisisRoutes } from "./modules/crisis/router.js";
import { insightsRoutes } from "./modules/insights/router.js";
import { reportsRoutes } from "./modules/reports/router.js";
import { notificationsRoutes } from "./modules/notifications/router.js";

const app = Fastify({ logger: true });

await app.register(helmet);
await app.register(cors, { origin: false }); // tightened per-environment before any real deployment

app.setErrorHandler((error: FastifyError | HttpError | ZodError, _req, reply) => {
  if (error instanceof HttpError) {
    reply.status(error.statusCode).send({ error: error.code, message: error.message });
    return;
  }
  if (error instanceof ZodError) {
    reply.status(422).send({ error: "validation_error", message: error.message, issues: error.issues });
    return;
  }
  if (error.validation) {
    reply.status(422).send({ error: "validation_error", message: error.message });
    return;
  }
  app.log.error(error);
  reply.status(500).send({ error: "internal_error", message: "Something went wrong" });
});

app.get("/health", async () => ({ status: "ok" }));

await app.register(authRoutes);
await app.register(financeRoutes);
await app.register(productivityRoutes);
await app.register(healthRoutes);
await app.register(privacyRoutes);
await app.register(aiRoutes);
await app.register(nutritionRoutes);
await app.register(journalRoutes);
await app.register(crisisRoutes);
await app.register(insightsRoutes);
await app.register(reportsRoutes);
await app.register(notificationsRoutes);

app.listen({ port: config.port, host: "0.0.0.0" }).catch((error) => {
  app.log.error(error);
  process.exit(1);
});
