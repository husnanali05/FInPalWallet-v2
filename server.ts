/**
 * FinPal Wallet — Backend API Server
 *
 * Serves the Flutter web frontend and provides a proxy endpoint for Llama 3.2 Vision:
 *   POST /api/llama/chat — Llama 3.2 Vision proxy (receipt scanning & chat)
 */

import tracer from "dd-trace";
tracer.init({
  service: process.env.DD_SERVICE || "finpal-app",
  env: process.env.DD_ENV || process.env.NODE_ENV || "production",
  version: process.env.DD_VERSION || "1.0.0",
  llmobs: {
    mlApp: process.env.DD_LLMOBS_ML_APP || "finpal-app",
  },
});
const llmobs = tracer.llmobs;

import express, { Request, Response, NextFunction } from "express";
import path from "path";
import dotenv from "dotenv";

dotenv.config();

// ─────────────────────────────────────────────────────────────────
// Constants
// ─────────────────────────────────────────────────────────────────

const app = express();
const PORT = 3000;

// ─────────────────────────────────────────────────────────────────
// Middleware
// ─────────────────────────────────────────────────────────────────

// CORS — allow all origins (acceptable for GKE internal LoadBalancer)
app.use((req: Request, res: Response, next: NextFunction) => {
  res.header("Access-Control-Allow-Origin", "*");
  res.header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
  res.header(
    "Access-Control-Allow-Headers",
    "Origin, X-Requested-With, Content-Type, Accept, Authorization, x-datadog-origin, x-datadog-parent-id, x-datadog-sampling-priority, x-datadog-trace-id, traceparent, tracestate, b3, x-b3-traceid, x-b3-spanid, x-b3-parentspanid, x-b3-sampled"
  );
  if (req.method === "OPTIONS") {
    res.sendStatus(200);
    return;
  }
  next();
});

// Body parsing — high limit for base64 image payloads
app.use(express.json({ limit: "50mb" }));
app.use(express.urlencoded({ limit: "50mb", extended: true }));

// ─────────────────────────────────────────────────────────────────
// Types
// ─────────────────────────────────────────────────────────────────

interface LlamaChatRequestBody {
  messages?: Array<{ role: string; content: string | unknown }>;
  [key: string]: unknown;
}

// ─────────────────────────────────────────────────────────────────
// Routes
// ─────────────────────────────────────────────────────────────────

/**
 * POST /api/llama/chat
 * Proxies requests to the Llama 3.2 Vision service running inside GKE.
 * Bypasses browser CORS restrictions and adds Datadog LLM tracing.
 */
app.post("/api/llama/chat", async (req: Request<{}, {}, LlamaChatRequestBody>, res: Response) => {
  try {
    const llamaUrl = process.env.LLAMA_URL || "http://localhost:8000";
    const body = req.body;

    const data = await llmobs.trace(
      {
        kind: "llm",
        name: "llama-vision-chat",
        modelName: "meta-llama/Llama-3.2-11B-Vision-Instruct",
        modelProvider: "vllm",
      },
      async () => {
        const response = await fetch(`${llamaUrl}/v1/chat/completions`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(body),
        });

        if (!response.ok) {
          const errText = await response.text();
          throw new Error(`Llama API Error: ${response.status} — ${errText}`);
        }

        const result = await response.json() as {
          choices?: Array<{ message?: { role?: string; content?: string } }>;
          usage?: { prompt_tokens?: number; completion_tokens?: number };
        };

        llmobs.annotate({
          inputData: (body.messages ?? []).map((m) => ({
            role: m.role || "user",
            content: typeof m.content === "string" ? m.content : JSON.stringify(m.content),
          })),
          outputData: {
            role: result.choices?.[0]?.message?.role || "assistant",
            content: result.choices?.[0]?.message?.content || "",
          },
          metrics: {
            inputTokens: result.usage?.prompt_tokens || 0,
            outputTokens: result.usage?.completion_tokens || 0,
          },
        });

        return result;
      }
    );

    res.json(data);
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : "Failed to reach Llama service. 💀";
    console.error("Llama proxy error:", error);
    res.status(500).json({ error: message });
  }
});

// ─────────────────────────────────────────────────────────────────
// Static Assets — Flutter Web
// ─────────────────────────────────────────────────────────────────

async function startServer(): Promise<void> {
  const flutterWebPath = path.join(process.cwd(), "build/web");

  app.use(express.static(flutterWebPath));

  // SPA fallback — all unmatched routes serve index.html
  app.get("*", (_req: Request, res: Response) => {
    res.sendFile(path.join(flutterWebPath, "index.html"));
  });

  app.listen(PORT, "0.0.0.0", () => {
    console.log(`[FinPal Wallet] Server listening on http://0.0.0.0:${PORT}`);
    console.log(`[FinPal Wallet] LLM Observability: ${process.env.DD_LLMOBS_ENABLED === "true" ? "enabled" : "disabled"}`);
  });
}

startServer().catch((err: unknown) => {
  console.error("Server initialization error:", err);
  process.exit(1);
});
