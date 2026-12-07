import 'dart:convert';
import 'dart:math' as math;

import '../models/models.dart';
import 'storage_guard.dart';

enum VaultMergeStrategy {
  merge,
  useCloud,
  overwriteCloud,
}

/// Versioned snapshot of all user data for `.json` Backup/Restore and Supabase Cloud Sync.
class VaultSnapshot {
  static const int currentSchemaVersion = 2;

  final int schemaVersion;
  final String exportedAt;
  final String appVersion;
  final List<Transaction> transactions;
  final List<Budget> budgets;
  final List<FinAccount> userAccounts;
  final List<Map<String, dynamic>> userCategories;
  final List<SavingsGoal> savingsGoals;
  final List<Map<String, dynamic>> hutangPiutang;
  final List<RecurringRule> recurringRules;
  final GamificationState gamification;
  final List<ChatMessage> messages;
  final double currentSavings;
  final double dailyLimit;
  final double dailySpendingGoal;
  final double savingsTarget;
  final double monthlyBudgetLimit;
  final double cashBalance;
  final double bankBalance;
  final double eWalletBalance;
  final String appLanguage;
  final String appCurrency;
  final bool isDark;

  const VaultSnapshot({
    this.schemaVersion = currentSchemaVersion,
    required this.exportedAt,
    this.appVersion = '2.0.0',
    this.transactions = const [],
    this.budgets = const [],
    this.userAccounts = const [],
    this.userCategories = const [],
    this.savingsGoals = const [],
    this.hutangPiutang = const [],
    this.recurringRules = const [],
    this.gamification = GamificationState.empty,
    this.messages = const [],
    this.currentSavings = 0.0,
    this.dailyLimit = 0.0,
    this.dailySpendingGoal = 0.0,
    this.savingsTarget = 0.0,
    this.monthlyBudgetLimit = 0.0,
    this.cashBalance = 0.0,
    this.bankBalance = 0.0,
    this.eWalletBalance = 0.0,
    this.appLanguage = 'id',
    this.appCurrency = 'IDR',
    this.isDark = true,
  });

  bool get hasUserData =>
      transactions.isNotEmpty ||
      budgets.isNotEmpty ||
      savingsGoals.isNotEmpty ||
      hutangPiutang.isNotEmpty ||
      recurringRules.isNotEmpty ||
      gamification.hasData;

  Map<String, dynamic> toJson({bool sanitizeReceipts = true}) {
    final txMaps = sanitizeReceipts
        ? StorageGuard.prepareTransactionsForStorage(transactions)
        : transactions.map((t) => t.toJson()).toList();

    return {
      'schemaVersion': schemaVersion,
      'exportedAt': exportedAt,
      'appVersion': appVersion,
      'transactions': txMaps,
      'budgets': budgets.map((b) => b.toJson()).toList(),
      'userAccounts': userAccounts.map((a) => a.toJson()).toList(),
      'userCategories': userCategories,
      'savingsGoals': savingsGoals.map((g) => g.toJson()).toList(),
      'hutangPiutang': hutangPiutang,
      'recurringRules': recurringRules.map((r) => r.toJson()).toList(),
      'gamification': gamification.toJson(),
      'messages': messages.map((m) => m.toJson()).toList(),
      'currentSavings': currentSavings,
      'dailyLimit': dailyLimit,
      'dailySpendingGoal': dailySpendingGoal,
      'savingsTarget': savingsTarget,
      'monthlyBudgetLimit': monthlyBudgetLimit,
      'cash': cashBalance,
      'bank': bankBalance,
      'ewallet': eWalletBalance,
      'appLanguage': appLanguage,
      'appCurrency': appCurrency,
      'isDark': isDark,
    };
  }

  String toPrettyJson({bool sanitizeReceipts = true}) {
    return const JsonEncoder.withIndent('  ')
        .convert(toJson(sanitizeReceipts: sanitizeReceipts));
  }

  static double _readDouble(dynamic val, [double fallback = 0.0]) {
    if (val is num && val.isFinite) return val.toDouble();
    return fallback;
  }

  static List<Map<String, dynamic>> _readMapList(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// Parses either a v2 JSON object or a v1 legacy backup map safely.
  factory VaultSnapshot.fromJson(Map<String, dynamic> map) {
    final txs = (map['transactions'] is List)
        ? (map['transactions'] as List)
            .whereType<Map>()
            .map((e) => Transaction.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <Transaction>[];

    final bgs = (map['budgets'] is List)
        ? (map['budgets'] as List)
            .whereType<Map>()
            .map((e) => Budget.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <Budget>[];

    final accs = (map['userAccounts'] is List)
        ? (map['userAccounts'] as List)
            .whereType<Map>()
            .map((e) => FinAccount.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <FinAccount>[];

    final goals = (map['savingsGoals'] is List)
        ? (map['savingsGoals'] as List)
            .whereType<Map>()
            .map((e) => SavingsGoal.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <SavingsGoal>[];

    final recurring = (map['recurringRules'] is List)
        ? (map['recurringRules'] as List)
            .whereType<Map>()
            .map((e) => RecurringRule.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <RecurringRule>[];

    final GamificationState gamification = (map['gamification'] is Map)
        ? GamificationState.fromJson(
            Map<String, dynamic>.from(map['gamification'] as Map),
          )
        : GamificationState.empty;

    final msgs = (map['messages'] is List)
        ? (map['messages'] as List)
            .whereType<Map>()
            .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <ChatMessage>[];

    return VaultSnapshot(
      schemaVersion: (map['schemaVersion'] as num?)?.toInt() ?? 1,
      exportedAt: (map['exportedAt'] as String?) ??
          DateTime.now().toUtc().toIso8601String(),
      appVersion: (map['appVersion'] as String?) ?? '1.0.0',
      transactions: txs,
      budgets: bgs,
      userAccounts: accs,
      userCategories: _readMapList(map['userCategories']),
      savingsGoals: goals,
      hutangPiutang: _readMapList(map['hutangPiutang']),
      recurringRules: recurring,
      gamification: gamification,
      messages: msgs,
      currentSavings: _readDouble(map['currentSavings']),
      dailyLimit: _readDouble(map['dailyLimit']),
      dailySpendingGoal: _readDouble(map['dailySpendingGoal']),
      savingsTarget: _readDouble(map['savingsTarget']),
      monthlyBudgetLimit: _readDouble(map['monthlyBudgetLimit']),
      cashBalance: _readDouble(map['cash']),
      bankBalance: _readDouble(map['bank']),
      eWalletBalance: _readDouble(map['ewallet']),
      appLanguage: map['appLanguage'] == 'en' ? 'en' : 'id',
      appCurrency: map['appCurrency'] == 'USD' ? 'USD' : 'IDR',
      isDark: map['isDark'] is bool ? map['isDark'] as bool : true,
    );
  }

  /// Accepts either raw `.json` text or legacy Base64-encoded JSON strings.
  static VaultSnapshot parseBackupInput(String raw) {
    final cleaned = raw.replaceFirst('\uFEFF', '').trim();
    if (cleaned.isEmpty) {
      throw const FormatException('Backup input is empty.');
    }

    dynamic decoded;
    if (cleaned.startsWith('{')) {
      decoded = jsonDecode(cleaned);
    } else {
      try {
        final utf8Str = utf8.decode(base64Decode(cleaned));
        decoded = jsonDecode(utf8Str);
      } catch (_) {
        throw const FormatException(
          'Invalid backup format. Expected a .json file or Base64 backup code.',
        );
      }
    }

    if (decoded is! Map) {
      throw const FormatException('Backup root must be a JSON object.');
    }

    final map = Map<String, dynamic>.from(decoded);
    const recognizedKeys = [
      'schemaVersion',
      'transactions',
      'budgets',
      'userAccounts',
      'savingsGoals',
      'hutangPiutang',
      'recurringRules',
      'gamification',
      'userCategories',
    ];
    final hasKnownSection = recognizedKeys.any(map.containsKey);
    if (!hasKnownSection) {
      throw const FormatException(
        'JSON does not contain recognized FinPal Wallet backup data.',
      );
    }

    return VaultSnapshot.fromJson(map);
  }
}

/// Conflict-free deterministic union/merge between local Guest data and Cloud Vault.
class VaultMergeEngine {
  VaultMergeEngine._();

  static VaultSnapshot resolve({
    required VaultSnapshot local,
    required VaultSnapshot remote,
    required VaultMergeStrategy strategy,
  }) {
    switch (strategy) {
      case VaultMergeStrategy.useCloud:
        return remote;
      case VaultMergeStrategy.overwriteCloud:
        return local;
      case VaultMergeStrategy.merge:
        return _merge(local: local, remote: remote);
    }
  }

  static VaultSnapshot _merge({
    required VaultSnapshot local,
    required VaultSnapshot remote,
  }) {
    // 1. Transactions: dedup by id (local wins on conflict), sorted newest date desc
    final Map<String, Transaction> txMap = {};
    for (final tx in remote.transactions) {
      txMap[tx.id] = tx;
    }
    for (final tx in local.transactions) {
      txMap[tx.id] = tx;
    }
    final mergedTxs = txMap.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // 2. Budgets: dedup by id AND normalized (category, period) so no double budget per category/month
    final Map<String, Budget> budgetByKey = {};
    String budgetKey(Budget b) =>
        '${b.category.trim().toLowerCase()}::${b.period.trim().toLowerCase()}';
    for (final b in remote.budgets) {
      budgetByKey[budgetKey(b)] = b;
    }
    for (final b in local.budgets) {
      budgetByKey[budgetKey(b)] = b;
    }

    // 3. Accounts: dedup by id (local wins)
    final Map<String, FinAccount> accMap = {};
    for (final acc in remote.userAccounts) {
      accMap[acc.id] = acc;
    }
    for (final acc in local.userAccounts) {
      accMap[acc.id] = acc;
    }

    // 4. Savings Goals: dedup by id, union history logs deduped by log.id
    final Map<String, SavingsGoal> goalMap = {};
    for (final g in remote.savingsGoals) {
      goalMap[g.id] = g;
    }
    for (final g in local.savingsGoals) {
      final existing = goalMap[g.id];
      if (existing == null) {
        goalMap[g.id] = g;
      } else {
        final Map<String, SavingsHistoryLog> logMap = {};
        for (final l in existing.history) {
          logMap[l.id] = l;
        }
        for (final l in g.history) {
          logMap[l.id] = l;
        }
        final mergedLogs = logMap.values.toList()
          ..sort((a, b) => b.date.compareTo(a.date));
        goalMap[g.id] = SavingsGoal(
          id: g.id,
          name: g.name,
          targetAmount: math.max(g.targetAmount, existing.targetAmount),
          currentAmount: math.max(g.currentAmount, existing.currentAmount),
          targetDate: g.targetDate ?? existing.targetDate,
          iconCodePoint: g.iconCodePoint ?? existing.iconCodePoint,
          iconFontFamily: g.iconFontFamily ?? existing.iconFontFamily,
          emoji: g.emoji ?? existing.emoji,
          note: g.note ?? existing.note,
          history: mergedLogs,
        );
      }
    }

    // 5. Hutang Piutang: dedup by id
    final Map<String, Map<String, dynamic>> hpMap = {};
    for (final item in remote.hutangPiutang) {
      final id = (item['id'] ?? '').toString();
      if (id.isNotEmpty) hpMap[id] = Map<String, dynamic>.from(item);
    }
    for (final item in local.hutangPiutang) {
      final id = (item['id'] ?? '').toString();
      if (id.isNotEmpty) hpMap[id] = Map<String, dynamic>.from(item);
    }

    // 5b. Recurring Rules: dedup by id, keeping further-along nextDueDate (local wins ties)
    final Map<String, RecurringRule> recMap = {};
    for (final r in remote.recurringRules) {
      if (r.id.isNotEmpty) recMap[r.id] = r;
    }
    for (final r in local.recurringRules) {
      if (r.id.isEmpty) continue;
      final existing = recMap[r.id];
      if (existing == null || r.nextDueDate.compareTo(existing.nextDueDate) >= 0) {
        recMap[r.id] = r;
      }
    }

    // 6. User Categories: dedup by normalized key
    final Map<String, Map<String, dynamic>> catMap = {};
    for (final c in remote.userCategories) {
      final k = (c['key'] ?? c['name'] ?? '').toString().toLowerCase();
      if (k.isNotEmpty) catMap[k] = Map<String, dynamic>.from(c);
    }
    for (final c in local.userCategories) {
      final k = (c['key'] ?? c['name'] ?? '').toString().toLowerCase();
      if (k.isNotEmpty) catMap[k] = Map<String, dynamic>.from(c);
    }

    // 7. Chat messages: dedup by id
    final Map<String, ChatMessage> msgMap = {};
    for (final m in remote.messages) {
      msgMap[m.id] = m;
    }
    for (final m in local.messages) {
      msgMap[m.id] = m;
    }

    // 8. Gamification: union check-in dates, max streak/completed counts
    final Set<String> mergedCheckIns = {
      ...remote.gamification.checkInDates,
      ...local.gamification.checkInDates,
    };
    final sortedCheckIns = mergedCheckIns.toList()..sort();
    final mergedGamification = GamificationState(
      checkInDates: sortedCheckIns,
      activeChallenge:
          local.gamification.activeChallenge ?? remote.gamification.activeChallenge,
      completedChallengesCount: math.max(
        local.gamification.completedChallengesCount,
        remote.gamification.completedChallengesCount,
      ),
      longestStreakRecorded: math.max(
        local.gamification.longestStreakRecorded,
        remote.gamification.longestStreakRecorded,
      ),
    );

    double pickScalar(double a, double b) => a > 0 ? a : b;

    return VaultSnapshot(
      schemaVersion: VaultSnapshot.currentSchemaVersion,
      exportedAt: DateTime.now().toUtc().toIso8601String(),
      appVersion: local.appVersion,
      transactions: mergedTxs,
      budgets: budgetByKey.values.toList(),
      userAccounts: accMap.values.toList(),
      userCategories: catMap.values.toList(),
      savingsGoals: goalMap.values.toList(),
      hutangPiutang: hpMap.values.toList(),
      recurringRules: recMap.values.toList(),
      gamification: mergedGamification,
      messages: msgMap.values.toList(),
      currentSavings: math.max(local.currentSavings, remote.currentSavings),
      dailyLimit: pickScalar(local.dailyLimit, remote.dailyLimit),
      dailySpendingGoal:
          pickScalar(local.dailySpendingGoal, remote.dailySpendingGoal),
      savingsTarget: pickScalar(local.savingsTarget, remote.savingsTarget),
      monthlyBudgetLimit:
          pickScalar(local.monthlyBudgetLimit, remote.monthlyBudgetLimit),
      cashBalance: pickScalar(local.cashBalance, remote.cashBalance),
      bankBalance: pickScalar(local.bankBalance, remote.bankBalance),
      eWalletBalance: pickScalar(local.eWalletBalance, remote.eWalletBalance),
      appLanguage: local.appLanguage,
      appCurrency: local.appCurrency,
      isDark: local.isDark,
    );
  }
}
