/// Application-wide constants for FinPal Wallet.
class AppConstants {
  AppConstants._(); // prevent instantiation

  /// Backend API base URL.
  /// In production this is the same origin (Node.js serves Flutter).
  /// In development, Flutter runs on a separate port so we point to localhost:3000.
  static const String apiBaseUrl = '';

  /// Health, Config & 4-Tier Resilient AI Gateway endpoints
  static const String healthEndpoint = '/api/health';
  static const String configEndpoint = '/api/config';
  static const String aiChatEndpoint = '/api/ai/chat';
  static const String aiReceiptEndpoint = '/api/ai/receipt';
  static const String aiCritiqueEndpoint = '/api/ai/critique';

  /// SharedPreferences keys
  static const String keyTransactions = 'transactions_v2';
  static const String keyChatMessages = 'chat_messages_v2';
  static const String keyAccounts = 'accounts_v2';
  static const String keySavingsGoals = 'savings_goals_v2';
  static const String keyBudgets = 'budgets_v2';
  static const String keyUserCategories = 'user_categories_v2';
  static const String keyCurrency = 'app_currency';
  static const String keyThemeMode = 'theme_mode';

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
