/**
 * FinPal Wallet v2 — Local & Portable Express Server
 *
 * Delegates API routes directly to the Vercel Serverless handlers in ./api
 * and serves the compiled Flutter Web SPA from ./build/web.
 */

import dotenv from 'dotenv';
import express, { type Request, type Response } from 'express';
import fs from 'fs';
import path from 'path';
import type { ApiJsonPayload, ApiRequest, ApiResponse } from './api/_lib/types';
import chatHandler from './api/ai/chat';
import critiqueHandler from './api/ai/critique';
import receiptHandler from './api/ai/receipt';
import configHandler from './api/config';
import healthHandler from './api/health';

dotenv.config();

const app = express();
const PORT = Number(process.env.PORT) || 3000;

app.use(express.json({ limit: '6mb' }));

app.use(express.urlencoded({ limit: '6mb', extended: true }));

function toApiRequest(req: Request): ApiRequest {
  return {
    method: req.method,
    // SAFETY: Express IncomingHttpHeaders maps header names to string | string[] | undefined.
    headers: req.headers as Record<string, string | string[] | undefined>,
    body: req.body,
    socket: req.socket,
  };
}

function toApiResponse(res: Response): ApiResponse {
  const wrapped: ApiResponse = {
    status(code: number) {
      res.status(code);

      return wrapped;
    },
    json(body: ApiJsonPayload) {
      res.json(body);
    },
    setHeader(name: string, value: string) {
      res.setHeader(name, value);
    },
    end(body?: string) {
      res.end(body);
    },
  };

  return wrapped;
}

app.all('/api/health', async (req: Request, res: Response) => {
  await healthHandler(toApiRequest(req), toApiResponse(res));
});

app.all('/api/config', async (req: Request, res: Response) => {
  await configHandler(toApiRequest(req), toApiResponse(res));
});

app.all('/api/ai/chat', async (req: Request, res: Response) => {
  await chatHandler(toApiRequest(req), toApiResponse(res));
});

app.all('/api/ai/receipt', async (req: Request, res: Response) => {
  await receiptHandler(toApiRequest(req), toApiResponse(res));
});

app.all('/api/ai/critique', async (req: Request, res: Response) => {
  await critiqueHandler(toApiRequest(req), toApiResponse(res));
});

const flutterWebPath = path.join(process.cwd(), 'build/web');

if (fs.existsSync(flutterWebPath)) {
  app.use(express.static(flutterWebPath));
  app.get('*', (_req: Request, res: Response) => {
    res.sendFile(path.join(flutterWebPath, 'index.html'));
  });
} else {
  app.get('/', (_req: Request, res: Response) => {
    res.status(200).json({
      status: 'api-only',
      message: 'Flutter Web build not found at build/web. Run "flutter build web" to serve UI.',
    });
  });
}

app.listen(PORT, '0.0.0.0', () => {
  console.log(`[FInPalWallet-v2] Server listening on http://0.0.0.0:${PORT}`);
});
