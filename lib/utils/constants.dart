/// Application-wide constants for FinPal Wallet.
class AppConstants {
  AppConstants._(); // prevent instantiation

  /// Backend API base URL.
  /// In production this is the same origin (Node.js serves Flutter).
  /// In development, Flutter runs on a separate port so we point to localhost:3000.
  static const String apiBaseUrl = '';

  /// Gemini AI endpoints
  static const String geminiProcessEndpoint = '/api/gemini/process';
  static const String geminCritiqueEndpoint = '/api/gemini/critique';

  /// Llama Vision endpoint (proxied through Node.js)
  static const String llamaChatEndpoint = '/api/llama/chat';

  /// SharedPreferences keys
  static const String keyTransactions = 'transactions_v2';
  static const String keyChatMessages = 'chat_messages_v2';
  static const String keyAccounts = 'accounts_v2';
  static const String keySavingsGoals = 'savings_goals_v2';
  static const String keyBudgets = 'budgets_v2';
  static const String keyUserCategories = 'user_categories_v2';
  static const String keyCurrency = 'app_currency';
  static const String keyThemeMode = 'theme_mode';
  static const String keySlayMode = 'slay_mode';

  /// Default expense categories (built-in, cannot be deleted)
  static const List<String> defaultCategories = [
    'Food',
    'Fashion',
    'Entertainment',
    'Transport',
    'Tech',
    'Shopping',
    'Income',
    'Others',
  ];
}
