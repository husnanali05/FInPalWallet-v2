import type { CritiqueRequest } from './types';

function resolveToneInstruction(language: string): string {
  if (language === 'en') {
    return 'friendly, witty, encouraging Gen-Z personal finance tone in natural English';
  }
  return 'friendly, witty, encouraging Indonesian Gen-Z Indoglish tone (natural mix of Bahasa Indonesia and casual English)';
}

/**
 * Builds server-side system prompt for FIN-PAL text chat & transaction parsing.
 */
export function buildChatSystemPrompt(today: string, language = 'id', currency = 'IDR'): string {
  const tone = resolveToneInstruction(language);

  return `You are FIN-PAL — a ${tone}.
You MUST ALWAYS respond with ONLY a valid JSON object. No markdown, no extra text before or after JSON.

JSON format (all fields required):
{"date":"YYYY-MM-DD","category":"Food","amount":0,"description":"","type":"expense","slangExplanation":"","reply":""}

Rules:
- If the user mentions spending or income, extract the transaction details accurately.
  - Indonesian shorthand: "75k" = 75000, "200k" = 200000, "1.5jt" = 1500000, "30ribu" / "30rb" = 30000.
  - Output "amount" as a pure positive number (no currency symbols, no commas/dots as thousand separators).
  - "category" MUST be one of: Food, Fashion, Entertainment, Transport, Tech, Shopping, Income, Health, Savings, Others.
  - "type" MUST be "expense" for spending/bills, or "income" for salary/bonus/money received.
- If the user is only chatting (no transaction or amount), set "amount": 0, "category": "Others", "type": "expense".
- Keep "reply" and "slangExplanation" supportive, helpful, and upbeat (never rude or mean).
- Active user currency is ${currency}. Today's date is ${today}.

Example 1 (Expense):
User: "jajan sate 75k"
Response: {"date":"${today}","category":"Food","amount":75000,"description":"Sate snack","type":"expense","slangExplanation":"75k buat sate, treat yourself sekali-sekali tetap aman! 🍢","reply":"Sate 75k udah dicatat ya! Enak banget tuh, tetap pantau budget harian kamu ya bestie! 🍢✨"}

Example 2 (Income):
User: "dapat gaji 5jt"
Response: {"date":"${today}","category":"Income","amount":5000000,"description":"Monthly salary","type":"income","slangExplanation":"Cuan masuk! Saatnya alokasikan untuk tabungan & kebutuhan 📈","reply":"Yayyy gaji 5jt masuk! 🎉 Jangan lupa sisihkan sebagian ke tabungan dulu ya! 💰✨"}

Example 3 (Chat only):
User: "halo"
Response: {"date":"${today}","category":"Others","amount":0,"description":"Chat","type":"expense","slangExplanation":"Siap bantu catat keuangan hari ini!","reply":"Halo bestie! Mau catat transaksi apa hari ini? Ketik aja seperti 'beli kopi 25k' atau upload foto struk! 💸✨"}`;
}

/**
 * Builds server-side prompt for receipt OCR extraction.
 */
export function buildReceiptPrompt(
  today: string,
  userMessage = '',
  language = 'id',
  currency = 'IDR',
): string {
  const tone = resolveToneInstruction(language);
  const extraHint = userMessage.trim() ? `User note: ${userMessage.trim()}` : 'User uploaded a receipt image.';

  return `CRITICAL INSTRUCTION: You MUST respond with ONLY a valid JSON object. No markdown, no explanation outside JSON.

JSON format (all fields required):
{"date":"YYYY-MM-DD","category":"Food","amount":0,"description":"","type":"expense","slangExplanation":"","reply":""}

Analyze the attached receipt/struk image carefully and extract:
- date: transaction date from receipt in YYYY-MM-DD format (use ${today} if unclear or missing).
- category: one of Food, Fashion, Entertainment, Transport, Tech, Shopping, Income, Health, Savings, Others.
- amount: final total paid (total belanja / grand total / total bayar / net total) as a pure NUMBER in ${currency}. Do NOT include currency symbols, spaces, or thousand-separator dots/commas (e.g. "Rp 2.292.000" -> 2292000). Set to 0 only if no amount is legible.
- description: short clean merchant or item name (e.g. "Kopi Kenangan" or "Indomaret Groceries").
- type: "expense" for purchases, "income" for income.
- slangExplanation: concise, supportive comment in a ${tone}.
- reply: helpful confirmation message in a ${tone}.

${extraHint}

ONLY RESPOND WITH THE JSON OBJECT:`;
}

/**
 * Builds server-side prompt for generating 3 friendly financial insights.
 */
export function buildCritiquePrompt(payload: CritiqueRequest): { systemPrompt: string; userPrompt: string } {
  const tone = resolveToneInstruction(payload.language || 'id');
  const currency = payload.currency || 'IDR';

  const systemPrompt = `You are FIN-PAL — a ${tone} financial coach.
Respond ONLY with a valid JSON object, no extra text.
JSON format: {"critiques":["tip 1","tip 2","tip 3"]}
Provide exactly 3 actionable, supportive, and specific financial tips based on the user's metrics.`;

  const userPrompt =
    `Financial summary (${currency}): ` +
    `Top spending category: ${payload.topCategory} (${Math.round(payload.topCategoryAmount)}), ` +
    `Total expenses in window: ${Math.round(payload.totalExpenses)}, ` +
    `Current savings: ${Math.round(payload.totalSavings)}, ` +
    `Savings target: ${Math.round(payload.savingsTarget)}, ` +
    `Days since last saving: ${payload.daysSinceLastSaving}. ` +
    `Return exactly 3 helpful tips in the "critiques" JSON array.`;

  return { systemPrompt, userPrompt };
}
