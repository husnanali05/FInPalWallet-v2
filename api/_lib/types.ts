export type JsonPrimitive = string | number | boolean | null;

export type JsonValue = JsonPrimitive | JsonObject | JsonArray;

export type JsonArray = JsonValue[];

export interface JsonObject {
  [key: string]: JsonValue | undefined;
}

export type BoundaryValue = JsonValue | ByokConfig | ChatHistoryItem | ChatHistoryItem[] | undefined;

export interface ApiRequest {
  method?: string;
  headers: Record<string, string | string[] | undefined>;
  body?: BoundaryValue;
  socket?: { remoteAddress?: string };
}

export type ApiJsonPayload =
  | JsonValue
  | TransactionExtractionResult
  | CritiqueResult
  | HealthResponse
  | ConfigResponse
  | ErrorResponse;

export interface ApiResponse {
  status: (code: number) => ApiResponse;
  json: (body: ApiJsonPayload) => void;
  setHeader: (name: string, value: string) => void;
  end: (body?: string) => void;
}

export interface ErrorResponse {
  error: string;
}

export interface HealthResponse {
  status: string;
  service: string;
  version: string;
  timestamp: string;
  providersConfigured: {
    gemini: boolean;
    groq: boolean;
    openrouter: boolean;
    localFallback: boolean;
  };
}

export interface ConfigResponse {
  cloudSyncEnabled: boolean;
  supabaseUrl: string | null;
  supabaseAnonKey: string | null;
}

export interface CritiquePromptPair {
  systemPrompt: string;
  userPrompt: string;
}

export type GeminiPart =
  | { text: string }
  | { inlineData: { mimeType: string; data: string } };

export interface GeminiContent {
  role: string;
  parts: GeminiPart[];
}

export type OpenAiContentPart =
  | { type: 'image_url'; image_url: { url: string } }
  | { type: 'text'; text: string };

export interface OpenAiMessage {
  role: string;
  content: string | OpenAiContentPart[];
}

export type AiProviderTier = 'gemini' | 'groq' | 'openrouter' | 'local-fallback';

export type ByokProvider = 'gemini' | 'groq' | 'openrouter';

export interface ByokConfig {
  provider: ByokProvider;
  apiKey: string;
  model?: string;
}

export interface ChatHistoryItem {
  role: 'user' | 'assistant';
  content: string;
}

export interface ChatRequest {
  message: string;
  history?: ChatHistoryItem[];
  today?: string;
  language?: string;
  currency?: string;
  byok?: ByokConfig;
}

export interface ReceiptRequest {
  message?: string;
  imageDataUrl: string;
  today?: string;
  language?: string;
  currency?: string;
  byok?: ByokConfig;
}

export interface CritiqueRequest {
  topCategory: string;
  topCategoryAmount: number;
  totalExpenses: number;
  totalSavings: number;
  savingsTarget: number;
  daysSinceLastSaving: number;
  language?: string;
  currency?: string;
  byok?: ByokConfig;
}

export interface ProviderAttempt {
  provider: string;
  tier: number;
  status?: number;
  reason: string;
}

export interface AiMeta {
  provider: AiProviderTier;
  tier: number;
  model: string;
  fallbackUsed: boolean;
  attempts: ProviderAttempt[];
}

export interface ExtractedTransactionItem {
  date: string;
  category: string;
  amount: number;
  description: string;
  type: 'expense' | 'income';
  slangExplanation: string;
}

export interface TransactionExtractionResult extends ExtractedTransactionItem {
  transactions: ExtractedTransactionItem[];
  reply: string;
  meta?: AiMeta;
}

export interface CritiqueResult {
  critiques: string[];
  meta?: AiMeta;
}
