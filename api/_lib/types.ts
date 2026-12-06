export interface ApiRequest {
  method?: string;
  headers: Record<string, string | string[] | undefined>;
  body?: unknown;
  socket?: { remoteAddress?: string };
}

export interface ApiResponse {
  status: (code: number) => ApiResponse;
  json: (body: unknown) => void;
  setHeader: (name: string, value: string) => void;
  end: (body?: string) => void;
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
