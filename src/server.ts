import Fastify from "fastify";

import askRoutes from "./routes/ask.js";

const app = Fastify({
  logger: true,
});

const PORT = Number(process.env.PORT || 3000);

// Health check
app.get("/health", async () => ({
  status: "ok",
}));

// Authentication
app.addHook("preHandler", async (request, reply) => {
  if (request.url === "/health") return;
});

// Register routes
await app.register(askRoutes);

// Start server
try {
  await app.listen({
    port: PORT,
    host: "0.0.0.0",
  });
} catch (error) {
  app.log.error(error);
  process.exit(1);
}
