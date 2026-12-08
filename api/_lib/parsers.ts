import type {
  CritiqueRequest,
  ExtractedTransactionItem,
  TransactionExtractionResult,
} from './types.js';

export const VALID_CATEGORIES = [
  'Food',
  'Fashion',
  'Entertainment',
  'Transport',
  'Tech',
  'Shopping',
  'Income',
  'Health',
  'Savings',
  'Others',
] as const;

/**
 * Parses Rupiah or shorthand currency values into a clean non-negative number.
 * Handles Indonesian thousands separators ("Rp 75.000", "1.500.000", "75.000,50"),
 * US decimals ("75000.50"), and shorthand ("75k", "30rb", "1.5jt", "1,5 juta").
 */
export function parseRupiahAmount(raw: unknown): number {
  if (typeof raw === 'number') {
    if (!Number.isFinite(raw) || raw <= 0) return 0;
    return Math.round(raw * 100) / 100;
  }
  if (typeof raw !== 'string') return 0;

  let text = raw.trim().toLowerCase();
  if (!text) return 0;
  if (text.startsWith('-')) return 0;

  // Strip currency prefixes/words and spaces
  text = text.replace(/rp\.?|idr|\$/g, '').trim();

  // Detect shorthand multiplier
  let multiplier = 1;
  if (/(juta|jt)\b/.test(text)) {
    multiplier = 1_000_000;
    text = text.replace(/(juta|jt)/g, '').trim();
  } else if (/(ribu|rb|k)\b/.test(text)) {
    multiplier = 1_000;
    text = text.replace(/(ribu|rb|k)/g, '').trim();
  }

  // Keep only digits, dots, commas
  const cleaned = text.replace(/[^0-9.,]/g, '');
  if (!cleaned) return 0;

  let numericValue = 0;

  if (multiplier > 1) {
    // Shorthand like "1.5" or "1,5" -> decimal
    const normalized = cleaned.replace(/,/g, '.');
    numericValue = Number.parseFloat(normalized);
  } else if (/^\d{1,3}(\.\d{3})+(,\d{1,2})?$/.test(cleaned)) {
    // Indonesian formatted integer/decimal: "75.000", "1.500.000", "75.000,50"
    const normalized = cleaned.replace(/\./g, '').replace(',', '.');
    numericValue = Number.parseFloat(normalized);
  } else if (/^\d{1,3}(,\d{3})+(\.\d{1,2})?$/.test(cleaned)) {
    // US formatted: "75,000" or "75,000.50"
    const normalized = cleaned.replace(/,/g, '');
    numericValue = Number.parseFloat(normalized);
  } else if (cleaned.includes(',') && !cleaned.includes('.')) {
    // Single comma: "75000,50" or "1,5"
    const parts = cleaned.split(',');
    if (parts.length === 2 && parts[1].length === 3 && parts[0].length <= 3) {
      numericValue = Number.parseFloat(parts.join(''));
    } else {
      numericValue = Number.parseFloat(cleaned.replace(',', '.'));
    }
  } else if ((cleaned.match(/\./g) || []).length > 1) {
    // Multiple dots without comma -> thousands separators like "1.500.000"
    numericValue = Number.parseFloat(cleaned.replace(/\./g, ''));
  } else {
    // Plain number or single decimal like "25000.0" or "75.000"
    const parts = cleaned.split('.');
    if (parts.length === 2 && parts[1].length === 3 && parts[0].length >= 1 && parts[0].length <= 3) {
      // "75.000" -> thousands separator
      numericValue = Number.parseFloat(parts.join(''));
    } else {
      numericValue = Number.parseFloat(cleaned);
    }
  }

  if (!Number.isFinite(numericValue) || numericValue <= 0) return 0;
  return Math.round(numericValue * multiplier);
}

/**
 * Extracts the first valid JSON object from an LLM text output (handles code fences & noisy prose).
 */
export function extractJsonObject(rawText: string): Record<string, unknown> | null {
  if (!rawText || typeof rawText !== 'string') return null;

  const stripped = rawText
    .replace(/```json\s*/gi, '')
    .replace(/```\s*/g, '')
    .trim();

  const start = stripped.indexOf('{');
  const end = stripped.lastIndexOf('}');
  if (start === -1 || end === -1 || end <= start) return null;

  try {
    const parsed = JSON.parse(stripped.slice(start, end + 1));
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
      return parsed as Record<string, unknown>;
    }
    return null;
  } catch {
    return null;
  }
}

export function normalizeCategory(raw: unknown): string {
  if (typeof raw !== 'string') return 'Others';
  const trimmed = raw.trim().toLowerCase();
  const match = VALID_CATEGORIES.find((c) => c.toLowerCase() === trimmed);
  return match || 'Others';
}

function normalizeDate(raw: unknown, fallbackToday: string): string {
  if (typeof raw === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(raw.trim())) {
    return raw.trim();
  }
  return fallbackToday;
}

function normalizeTransactionItem(
  rawItem: Record<string, unknown>,
  fallbackToday: string,
  hasImage: boolean,
): ExtractedTransactionItem {
  const amount = parseRupiahAmount(rawItem.amount);
  const category = normalizeCategory(rawItem.category);
  const rawType = typeof rawItem.type === 'string' ? rawItem.type.trim().toLowerCase() : 'expense';
  const type: 'expense' | 'income' = rawType === 'income' || category === 'Income' ? 'income' : 'expense';
  const description =
    typeof rawItem.description === 'string' && rawItem.description.trim()
      ? rawItem.description.trim()
      : hasImage
        ? 'Scan Struk / Receipt'
        : amount > 0
          ? category
          : 'Chat';
  const slangExplanation = typeof rawItem.slangExplanation === 'string' ? rawItem.slangExplanation.trim() : '';

  return {
    date: normalizeDate(rawItem.date, fallbackToday),
    category,
    amount,
    description,
    type,
    slangExplanation,
  };
}

export function normalizeTransactionResponse(
  rawObj: Record<string, unknown>,
  fallbackToday: string,
  hasImage = false,
): TransactionExtractionResult {
  const items: ExtractedTransactionItem[] = [];

  if (Array.isArray(rawObj.transactions)) {
    for (const entry of rawObj.transactions) {
      if (entry && typeof entry === 'object' && !Array.isArray(entry)) {
        const normalized = normalizeTransactionItem(
          entry as Record<string, unknown>,
          fallbackToday,
          hasImage,
        );
        if (normalized.amount > 0) {
          items.push(normalized);
        }
      }
    }
  } else if (rawObj.amount !== undefined || rawObj.description !== undefined) {
    const single = normalizeTransactionItem(rawObj, fallbackToday, hasImage);
    if (single.amount > 0) {
      items.push(single);
    }
  }

  if (items.length === 0 && hasImage) {
    items.push({
      date: normalizeDate(rawObj.date, fallbackToday),
      category: normalizeCategory(rawObj.category),
      amount: 0,
      description:
        typeof rawObj.description === 'string' && rawObj.description.trim()
          ? rawObj.description.trim()
          : 'Scan Struk / Receipt',
      type: 'expense',
      slangExplanation:
        typeof rawObj.slangExplanation === 'string' ? rawObj.slangExplanation.trim() : '',
    });
  }

  const primary: ExtractedTransactionItem = items[0] ?? {
    date: normalizeDate(rawObj.date, fallbackToday),
    category: 'Others',
    amount: 0,
    description: 'Chat',
    type: 'expense',
    slangExplanation:
      typeof rawObj.slangExplanation === 'string' ? rawObj.slangExplanation.trim() : '',
  };

  let reply = typeof rawObj.reply === 'string' ? rawObj.reply.trim() : '';
  if (!reply) {
    if (items.length >= 2) {
      reply = `Sip! ${items.length} transaksi sekaligus udah siap dicatat! Cek & klik Confirm All di bawah ya ✨`;
    } else if (primary.amount > 0) {
      reply = `${primary.description} (${primary.category}) udah siap dicatat! Klik Confirm buat simpan ya ✨`;
    } else if (hasImage) {
      reply = 'Struknya udah masuk! Klik Edit untuk cek atau lengkapi nominalnya ya ✏💸';
    } else {
      reply = 'Halo bestie! Ada pengeluaran atau pemasukan yang mau dicatat hari ini? 💸';
    }
  }

  return {
    ...primary,
    transactions: items,
    reply,
  };
}

const INCOME_KEYWORDS = ['gaji', 'salary', 'bonus', 'thr', 'cuan', 'dapat', 'terima', 'pemasukan', 'income', 'freelance', 'refund', 'cashback', 'transfer masuk'];

const CATEGORY_KEYWORDS: Array<{ category: string; words: string[] }> = [
  { category: 'Income', words: INCOME_KEYWORDS },
  { category: 'Food', words: ['makan', 'jajan', 'kopi', 'coffee', 'boba', 'sate', 'bakso', 'nasi', 'mie', 'cafe', 'resto', 'gofood', 'grabfood', 'shopeefood', 'minum', 'snack', 'sarapan', 'lunch', 'dinner'] },
  { category: 'Transport', words: ['gojek', 'grab', 'ojek', 'ojol', 'bensin', 'bbm', 'pertalite', 'pertamax', 'parkir', 'tol', 'kereta', 'krl', 'mrt', 'transjakarta', 'bus', 'tiket', 'uber', 'taxi'] },
  { category: 'Shopping', words: ['belanja', 'indomaret', 'alfamart', 'supermarket', 'tokopedia', 'shopee', 'lazada', 'blibli', 'groceries', 'sabun', 'skincare'] },
  { category: 'Fashion', words: ['baju', 'kemeja', 'celana', 'sepatu', 'tas', 'jaket', 'hoodie', 'outfit', 'uniqlo', 'zara'] },
  { category: 'Tech', words: ['laptop', 'hp', 'iphone', 'charger', 'kabel', 'mouse', 'keyboard', 'ssd', 'pulsa', 'kuota', 'internet', 'wifi', 'hosting', 'software', 'app'] },
  { category: 'Entertainment', words: ['nonton', 'bioskop', 'netflix', 'spotify', 'youtube', 'game', 'steam', 'konser', 'karaoke', 'nongkrong'] },
  { category: 'Health', words: ['obat', 'apotek', 'dokter', 'klinik', 'rumah sakit', 'rs', 'vitamin', 'gym', 'olahraga'] },
  { category: 'Savings', words: ['nabung', 'tabungan', 'saving', 'savings', 'deposito', 'reksadana', 'emas'] },
];

function parseSingleClauseOffline(
  clause: string,
  today: string,
  isEn: boolean,
): ExtractedTransactionItem | null {
  const lower = clause.toLowerCase();
  const amountMatches = clause.match(/(?:rp\.?\s*)?\d+(?:[.,]\d+)*(?:\s*(?:k|rb|ribu|jt|juta))?/gi) || [];
  let amount = 0;
  for (const token of amountMatches) {
    const parsed = parseRupiahAmount(token);
    if (parsed > 0) {
      amount = parsed;
      break;
    }
  }
  if (amount <= 0) return null;

  let category = 'Others';
  for (const entry of CATEGORY_KEYWORDS) {
    if (entry.words.some((w) => lower.includes(w))) {
      category = entry.category;
      break;
    }
  }

  const isIncome = category === 'Income' || INCOME_KEYWORDS.some((w) => lower.includes(w));
  const type: 'expense' | 'income' = isIncome ? 'income' : 'expense';
  if (type === 'income' && category === 'Others') {
    category = 'Income';
  }

  const cleanDesc = clause
    .replace(/(?:rp\.?\s*)?\d+(?:[.,]\d+)*(?:\s*(?:k|rb|ribu|jt|juta))?/gi, '')
    .replace(/\s+/g, ' ')
    .trim();

  const description = cleanDesc ? cleanDesc.charAt(0).toUpperCase() + cleanDesc.slice(1) : category;

  return {
    date: today,
    category,
    amount,
    description,
    type,
    slangExplanation: isEn
      ? `Parsed offline (${category}) — quick & reliable!`
      : `Dicatat otomatis (${category}) lewat smart parser cadangan ⚡`,
  };
}

/**
 * Tier 4 deterministic offline/zero-quota parser supporting single and multi-clause text transactions.
 */
export function parseLocalChatFallback(
  message: string,
  today: string,
  language = 'id',
): TransactionExtractionResult {
  const isEn = language === 'en';
  const clauses = message
    .split(/\s*(?:,\s+|\s+(?:sama|dan|terus|lalu|trus|plus|and)\s+|\s*\+\s*|;\s*|\n+)/i)
    .map((c) => c.trim())
    .filter(Boolean);

  const items: ExtractedTransactionItem[] = [];
  for (const clause of clauses) {
    const parsed = parseSingleClauseOffline(clause, today, isEn);
    if (parsed) items.push(parsed);
  }

  if (items.length === 0) {
    const whole = parseSingleClauseOffline(message, today, isEn);
    if (whole) items.push(whole);
  }

  if (items.length === 0) {
    return {
      date: today,
      category: 'Others',
      amount: 0,
      description: 'Chat',
      type: 'expense',
      slangExplanation: isEn
        ? 'Offline smart helper active — ready whenever you log a transaction!'
        : 'Mode cadangan pintar aktif — siap catat transaksimu kapan aja!',
      transactions: [],
      reply: isEn
        ? 'Hey! Tell me your expense or income like "coffee 25k and gojek 18k" and I will log them right away! ✨'
        : 'Halo! Ketik pengeluaran atau pemasukan kayak "beli kopi 25k sama gojek 18k" biar langsung aku catat ya! ✨',
    };
  }

  if (items.length >= 2) {
    const primary = items[0];
    return {
      ...primary,
      transactions: items,
      reply: isEn
        ? `Got it! Found ${items.length} transactions in one go. Review and tap Confirm All below! ✅`
        : `Sip! Aku nemu ${items.length} transaksi sekaligus. Cek & klik Confirm All di bawah ya! ✅`,
    };
  }

  const single = items[0];
  return {
    ...single,
    transactions: [single],
    reply: isEn
      ? `Got it! "${single.description}" (${single.category}) is ready to save. Tap Confirm below! ✅`
      : `Sip! "${single.description}" (${single.category}) udah aku siapin. Klik Confirm di bawah ya! ✅`,
  };
}

export function buildLocalReceiptFallback(today: string, language = 'id'): TransactionExtractionResult {
  const isEn = language === 'en';
  const item: ExtractedTransactionItem = {
    date: today,
    category: 'Others',
    amount: 0,
    description: 'Scan Struk / Receipt',
    type: 'expense',
    slangExplanation: isEn
      ? 'AI vision quota busy — tap Edit to fill in the receipt total manually.'
      : 'AI vision sedang sibuk — klik Edit untuk isi nominal struk secara manual ya!',
  };
  return {
    ...item,
    transactions: [item],
    reply: isEn
      ? 'Receipt attached! Our AI vision quota is temporarily busy, so please tap Edit below to enter the total amount. ✏💸'
      : 'Struknya sudah terlampir! Layanan AI vision sedang padat, silakan klik Edit di bawah untuk mengisi nominalnya ya! ✏💸',
  };
}

export function buildLocalCritiqueFallback(payload: CritiqueRequest): string[] {
  const isEn = payload.language === 'en';
  const hasSavingsGap = payload.savingsTarget > 0 && payload.totalSavings < payload.savingsTarget;

  if (isEn) {
    return [
      payload.topCategory !== 'None'
        ? `Your top spending is ${payload.topCategory} — consider setting a weekly cap to stay on track! 💡`
        : 'Keep logging your daily transactions so your spending breakdown stays accurate! 📊',
      hasSavingsGap
        ? 'Every small deposit counts toward your savings goal — consistency beats perfection! 🎯'
        : 'Awesome job building your savings buffer! Keep that momentum going! 🚀',
      'Review recurring subscriptions once a month to catch unused charges early. ✨',
    ];
  }

  return [
    payload.topCategory !== 'None'
      ? `Pengeluaran terbesar saat ini di ${payload.topCategory} — coba pasang budget mingguan biar makin terkontrol! 💡`
      : 'Terus catat transaksi harianmu biar pola pengeluaran makin kelihatan jelas! 📊',
    hasSavingsGap
      ? 'Target tabungan masih berproses — sisihkan nominal kecil secara rutin jauh lebih efektif! 🎯'
      : 'Mantap! Progres tabunganmu sudah di jalur yang bagus, pertahankan konsistensinya! 🚀',
    'Sempatkan cek ulang pengeluaran kecil harian (kopi/ongkir) karena sering jadi kebocoran halus. ✨',
  ];
}
