import {
  createAgentSession,
  ModelRuntime,
  SessionManager,
} from "@earendil-works/pi-coding-agent";

import type { FastifyPluginAsync } from "fastify";

interface AskBody {
  prompt: string;
}

const askRoutes: FastifyPluginAsync = async (app) => {
  const workspace = process.env.WORKSPACE || "/workspace";
  const modelId = process.env.PI_MODEL_ID || "qwen.qwen3-next-80b-a3b";

  // Initialise Pi model registry
  const modelRuntime = await ModelRuntime.create();

  // Resolve Bedrock model
  const model = modelRuntime.getModel(
    "amazon-bedrock",
    modelId,
  );

  if (!model) {
    throw new Error(
      `Bedrock model not found: ${modelId}`,
    );
  }

  app.post<{ Body: AskBody }>("/ask", {
    schema: {
      body: {
        type: "object",
        required: ["prompt"],
        additionalProperties: false,
        properties: {
          prompt: {
            type: "string",
            minLength: 1,
            maxLength: 20000,
          },
        },
      },
    },
  }, async (request, reply) => {
    let session;

    try {
      const result = await createAgentSession({
        cwd: workspace,
        model,
        modelRuntime,
        sessionManager: SessionManager.inMemory(),
        tools: [],
      });

      session = result.session;

      const response = await session.prompt(request.body.prompt);
      request.log.info({ response }, "Raw prompt result");

      const output = session.getLastAssistantText();
      request.log.info({
        output,
        outputType: typeof output,
      }, "Pi execution completed");

      return {
        success: true,
        output: output,
      };

    } catch (error) {
      request.log.error(error);

      return reply.code(500).send({
        success: false,
        error: "Pi execution failed",
      });

    } finally {
      session?.dispose();
    }
  });
};

export default askRoutes;
