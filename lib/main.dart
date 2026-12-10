import 'dart:async';
import 'dart:convert';
import 'package:speech_to_text/speech_to_text.dart' as stt;
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'package:gen_z_personal_finance_tracker/js_stub.dart'
    if (dart.library.js) 'dart:js' as js;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, PointerDeviceKind;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/models.dart';
import 'screens/category_detail_screen.dart';
import 'screens/cloud_sync_screen.dart';
import 'screens/finpal_wrapped_screen.dart';
import 'screens/gamification_screen.dart';
import 'screens/hutang_piutang_screen.dart';
import 'screens/kelola_akun_screen.dart';
import 'screens/manajemen_kategori_screen.dart';
import 'screens/pin_lock_screen.dart';
import 'screens/recurring_bills_screen.dart';
import 'screens/split_bill_screen.dart';
import 'screens/tambah_transaksi_screen.dart';
import 'screens/target_tabungan_screen.dart';
import 'services/ai_service.dart';
import 'services/supabase_sync_service.dart';
import 'utils/amount_parser.dart';
import 'utils/api_config.dart';
import 'utils/finance_calculators.dart';
import 'utils/financial_health_calculator.dart';
import 'utils/formatters.dart';
import 'utils/gamification_engine.dart';
import 'utils/image_compressor.dart';
import 'utils/pin_security.dart';
import 'utils/recurring_scheduler.dart';
import 'utils/split_bill_calculator.dart';
import 'utils/storage_guard.dart';
import 'utils/theme.dart';
import 'utils/vault_snapshot.dart';
import 'utils/web_file_helper.dart';
import 'widgets/common_widgets.dart';
import 'widgets/finance_painters.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  runApp(const MyApp());
}

class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
      };
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FinPal Wallet',
      debugShowCheckedModeBanner: false,
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        focusColor: const Color(0xFF7C3AED).withValues(alpha: 0.18),
        hoverColor: const Color(0xFF7C3AED).withValues(alpha: 0.08),
        bottomSheetTheme: const BottomSheetThemeData(
          constraints: BoxConstraints(maxWidth: 480),
        ),
      ),
      home: const MainChassis(),
    );
  }
}

Widget _buildAccountIconHelper(FinAccount acc, {required NectarTheme colors, double size = 18}) =>
    buildAccountIcon(acc, accentColor: colors.accent, size: size);
// ==========================================
// MAIN CHASSIS
// ==========================================

class MainChassis extends StatefulWidget {
  const MainChassis({super.key});

  @override
  State<MainChassis> createState() => _MainChassisState();
}

class _MainChassisState extends State<MainChassis>
    with TickerProviderStateMixin {
  // Pending transactions from AI for validation card
  Map<String, Transaction> pendingTransactions = {};
  // Speech to text
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _speechEnabled = false;
  // Category states
  List<Map<String, dynamic>> _userCategories = [];

  // Persistence states
  bool isDark = true;
  List<Transaction> transactions = [];
  List<ChatMessage> messages = [];
  double dailyLimit = 0.0;
  double savingsTarget = 0.0;
  double currentSavings = 0.0;
  double dailySpendingGoal = 0.0;
  double warningThresholdPercent = 80;
  bool showWarningThreshold = true;
  double monthlyBudgetLimit = 0.0;
  String savingsNote = '';

  // Account balances
  double cashBalance = 0.0;
  double bankBalance = 0.0;
  double eWalletBalance = 0.0;

  // API & Cloud Sync config
  String baseServerUrl = 'http://10.0.2.2:3000';
  final AiService _aiService = AiService();
  final SupabaseSyncService _syncService = SupabaseSyncService();
  CloudConfig _cloudConfig = CloudConfig.disabled;
  CloudSession? _cloudSession;
  DateTime? _lastSyncedAt;
  bool _autoSyncEnabled = true;
  bool _isSyncingCloud = false;
  String? _syncStatusError;
  Timer? _syncDebounceTimer;

  // Temporary UI states
  bool isProcessingChat = false;
  bool isLoadingCritique = false;
  List<String> cachedCritiques = [];
  String? critiqueError;
  String? _lastCritiqueSignature;

  // Controllers
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  XFile? _selectedImage;
  String? _selectedImageBase64;
  String? _selectedImageMime;
  String? _selectedImageSizeLabel;

  // Navigation
  int _currentTab = 0;
  late PageController _pageController;

  // Notifications
  String? _mockNotificationMessage;
  bool _showNotificationBanner = false;

  // ── NEW: Balance visibility & App PIN Lock
  bool _isBalanceHidden = false;
  PinLockConfig _pinLockConfig = PinLockConfig.disabled;
  bool _isPinLocked = false;

  // ── NEW: Period management
  // 'daily' | 'weekly' | 'monthly' | '3months' | '6months' | 'custom'
  String _periodType = 'monthly';

  // ── NEW: Account management
  List<FinAccount> userAccounts = [];
  String _selectedAccountId = 'all'; // 'all' or a FinAccount.id

  // ── NEW: Home transaction type filter
  // 'all' | 'income' | 'expense' | 'category'
  String _homeTypeFilter = 'all';
  String? _homeCategoryFilter; // set when _homeTypeFilter == 'category'
  bool _isFabExpanded = false;
  late AnimationController _fabAnimCtrl;

  // ── NEW: Search
  bool _isSearchOpen = false;
  final TextEditingController _homeSearchController =
      TextEditingController();
  String _homeSearchQuery = '';

  // ── NEW: Theme transition animation
  late AnimationController _themeAnimCtrl;
  late Animation<double> _themeAnim;
  bool _isAnimatingTheme = false;
  bool _themeTargetIsDark = false;

  // ── Laporan States
  DateTime _laporanBaseDate = DateTime.now();
  String _laporanPeriodType = 'monthly';
  String _laporanActiveTab = 'ikhtisar';
  bool _transferDikecualikan = true;
  String _laporanChartToggle = 'expense'; // 'expense' or 'income'
  String _selectedLaporanAccountId = 'all'; // wallet filter for laporan
  int _laporanMetricPage = 0;
  late PageController _laporanMetricPageCtrl;

  DateTime? __budgetBaseDate;
  DateTime get _budgetBaseDate => __budgetBaseDate ??= DateTime(DateTime.now().year, DateTime.now().month, 1);
  set _budgetBaseDate(DateTime val) => __budgetBaseDate = val;
  List<Budget> budgets = [];
  bool _dailyReminder = true;
  String _appLanguage = 'id';
  String _appCurrency = 'IDR';

  // Math Game States
  int? _gameScore;
  int? _gameStreak;
  String? _gameQuestion;
  int? _gameCorrectAnswer;
  List<int> _gameOptions = [];
  bool _isGameAnswered = false;
  bool _wasGameAnswerCorrect = false;
  int? _selectedGameOption;

  // Hutang Piutang State (empty by default for fresh users)
  List<Map<String, dynamic>> _hutangPiutangList = [];

  // Recurring & Bills State
  List<RecurringRule> _recurringRules = [];

  // Gamification Retention State
  GamificationState _gamificationState = GamificationState.empty;

  // Chat Sheet Updates
  VoidCallback? _chatSheetStateSetter;

  void _updateChatState(VoidCallback fn) {
    setState(fn);
    _chatSheetStateSetter?.call();
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentTab);
    _laporanMetricPageCtrl = PageController();
    _initSpeech();

    _homeSearchController.addListener(() {
      setState(() => _homeSearchQuery = _homeSearchController.text);
    });
    // Theme transition animation
    _themeAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _themeAnim = CurvedAnimation(
      parent: _themeAnimCtrl,
      curve: Curves.easeInOut,
    );
    _fabAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    // Default accounts
    _setDefaultAccounts();
    _loadFromPreferences();
  }

  void _initSpeech() async {
    _speechEnabled = await _speech.initialize(
      onError: (val) => debugPrint('onSpeechError: $val'),
      onStatus: (val) => debugPrint('onSpeechStatus: $val'),
    );
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _syncDebounceTimer?.cancel();
    _pageController.dispose();
    _laporanMetricPageCtrl.dispose();

    _homeSearchController.dispose();
    _chatController.dispose();
    _chatScrollController.dispose();
    _themeAnimCtrl.dispose();
    _fabAnimCtrl.dispose();
    super.dispose();
  }

  void _toggleFabMenu(bool expand) {
    if (expand) {
      setState(() {
        _isFabExpanded = true;
      });
      _fabAnimCtrl.forward();
    } else {
      _fabAnimCtrl.reverse().then((_) {
        if (mounted) {
          setState(() {
            _isFabExpanded = false;
          });
        }
      });
    }
  }

  // ==========================================
  // NOTIFICATION
  // ==========================================

  void _triggerNotification(String message) {
    setState(() {
      _mockNotificationMessage = message;
      _showNotificationBanner = true;
    });
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) setState(() => _showNotificationBanner = false);
    });
  }

  // ==========================================
  // PERSISTENCE
  // ==========================================

  Future<void> _loadFromPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    // Clean up existing dummy data on first launch of this updated version
    final hasClearedDummy = prefs.getBool('finpal_has_cleared_dummy_v1') ?? false;
    if (!hasClearedDummy) {
      await prefs.remove('finpal_user_accounts');
      await prefs.remove('finpal_txs');
      await prefs.remove('finpal_budgets');
      await prefs.remove('finpal_current_savings');
      await prefs.remove('finpal_savings_target');
      await prefs.remove('finpal_savings_goals');
      await prefs.remove('finpal_cash_balance');
      await prefs.remove('finpal_bank_balance');
      await prefs.remove('finpal_ewallet_balance');
      await prefs.remove('finpal_monthly_budget');
      await prefs.remove('finpal_daily_limit');
      await prefs.remove('finpal_daily_spending_goal');
      await prefs.setBool('finpal_has_cleared_dummy_v1', true);
    }
    setState(() {
      isDark = prefs.getBool('finpal_theme_dark') ?? true;
      dailyLimit = prefs.getDouble('finpal_daily_limit') ?? 0.0;
      savingsTarget = prefs.getDouble('finpal_savings_target') ?? 0.0;
      currentSavings =
          prefs.getDouble('finpal_current_savings') ?? 0.0;
      dailySpendingGoal =
          prefs.getDouble('finpal_daily_spending_goal') ?? 0.0;
      warningThresholdPercent =
          prefs.getDouble('finpal_warning_threshold_percent') ?? 80;
      showWarningThreshold =
          prefs.getBool('finpal_show_warning_threshold') ?? true;
      monthlyBudgetLimit =
          prefs.getDouble('finpal_monthly_budget') ?? 0.0;
      savingsNote = prefs.getString('finpal_savings_note') ?? '';
      baseServerUrl =
          prefs.getString('finpal_server_url') ?? 'http://10.0.2.2:3000';
      cashBalance = prefs.getDouble('finpal_cash_balance') ?? 0.0;
      bankBalance = prefs.getDouble('finpal_bank_balance') ?? 0.0;
      eWalletBalance =
          prefs.getDouble('finpal_ewallet_balance') ?? 0.0;
      _dailyReminder = prefs.getBool('finpal_daily_reminder') ?? true;
      _appLanguage = prefs.getString('finpal_app_language') ?? 'id';
      _appCurrency = prefs.getString('finpal_app_currency') ?? 'IDR';
      globalAppCurrency = _appCurrency;

      final txString = prefs.getString('finpal_txs');
      if (txString != null) {
        try {
          final List<dynamic> decoded = jsonDecode(txString);
          transactions = decoded
              .map((e) =>
                  Transaction.fromJson(e as Map<String, dynamic>))
              .toList();
        } catch (_) {
          transactions = [];
        }
      } else {
        transactions = [];
      }

      final msgString = prefs.getString('finpal_msgs');
      if (msgString != null) {
        try {
          final List<dynamic> decoded = jsonDecode(msgString);
          messages = decoded
              .map((e) =>
                  ChatMessage.fromJson(e as Map<String, dynamic>))
              .toList();
        } catch (_) {
          _loadDemoMessages();
        }
      } else {
        _loadDemoMessages();
      }

      final budgetString = prefs.getString('finpal_budgets');
      if (budgetString != null) {
        try {
          final List<dynamic> decoded = jsonDecode(budgetString);
          budgets = decoded
              .map((e) => Budget.fromJson(e as Map<String, dynamic>))
              .toList();
        } catch (_) {
          budgets = [];
        }
      } else {
        budgets = [];
      }

      final critiqueString = prefs.getString('finpal_critique_cache');
      if (critiqueString != null) {
        try {
          cachedCritiques =
              List<String>.from(jsonDecode(critiqueString) as List);
        } catch (_) {}
      }

      final catString = prefs.getString('finpal_user_categories');
      if (catString != null) {
        try {
          final List<dynamic> decoded = jsonDecode(catString);
          _userCategories = List<Map<String, dynamic>>.from(
            decoded.map((e) => Map<String, dynamic>.from(e as Map)),
          );
        } catch (_) {
          _setDefaultCategories();
        }
      } else {
        _setDefaultCategories();
      }
      globalUserCategories = _userCategories;

      final accountsString = prefs.getString('finpal_user_accounts');
      if (accountsString != null) {
        try {
          final List<dynamic> decoded = jsonDecode(accountsString);
          userAccounts = decoded
              .map((e) => FinAccount.fromJson(e as Map<String, dynamic>))
              .toList();
        } catch (_) {
          _setDefaultAccounts();
        }
      } else {
        _setDefaultAccounts();
      }

      final hpString = prefs.getString('finpal_hutang_piutang');
      if (hpString != null) {
        try {
          final List<dynamic> decoded = jsonDecode(hpString);
          _hutangPiutangList = List<Map<String, dynamic>>.from(
            decoded.map((e) => Map<String, dynamic>.from(e as Map)),
          );
        } catch (_) {}
      }

      final recurringString = prefs.getString('finpal_recurring_rules');
      if (recurringString != null) {
        try {
          final List<dynamic> decoded = jsonDecode(recurringString);
          _recurringRules = decoded
              .whereType<Map>()
              .map((e) => RecurringRule.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        } catch (_) {}
      }

      final gamificationString = prefs.getString('finpal_gamification');
      if (gamificationString != null) {
        try {
          final dynamic decoded = jsonDecode(gamificationString);
          if (decoded is Map) {
            _gamificationState = GamificationState.fromJson(
              Map<String, dynamic>.from(decoded),
            );
          }
        } catch (_) {}
      }

      _isBalanceHidden = prefs.getBool('finpal_privacy_mode') ?? false;
      globalPrivacyMask = _isBalanceHidden;

      final pinLockString = prefs.getString('finpal_pin_lock_config');
      if (pinLockString != null) {
        try {
          final dynamic decoded = jsonDecode(pinLockString);
          if (decoded is Map) {
            _pinLockConfig = PinLockConfig.fromJson(
              Map<String, dynamic>.from(decoded),
            );
            _isPinLocked = _pinLockConfig.isEnabled;
          }
        } catch (_) {}
      }

      _autoSyncEnabled = prefs.getBool(SupabaseSyncService.autoSyncPrefsKey) ?? true;
      final lastSyncRaw = prefs.getString(SupabaseSyncService.lastSyncPrefsKey);
      if (lastSyncRaw != null && lastSyncRaw.isNotEmpty) {
        _lastSyncedAt = DateTime.tryParse(lastSyncRaw);
      }
    });

    await _processDueRecurringRules(notify: true);
    await _syncGamificationState(notify: false);
    await _initCloudSync();
  }

  Future<void> _initCloudSync() async {
    try {
      final savedSession = await _syncService.loadSavedSession();
      final config = await _syncService.fetchCloudConfig(_resolveApiBaseUrl());
      if (!mounted) return;
      setState(() {
        _cloudConfig = config;
        _cloudSession = savedSession;
      });
    } catch (_) {}
  }

  Future<VaultSnapshot> _buildCurrentVaultSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    final goalsStr = prefs.getString('finpal_savings_goals') ?? '[]';
    final List<SavingsGoal> goals = [];
    try {
      final decoded = jsonDecode(goalsStr) as List<dynamic>;
      for (final item in decoded) {
        if (item is Map) {
          goals.add(SavingsGoal.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    } catch (_) {}

    return VaultSnapshot(
      schemaVersion: VaultSnapshot.currentSchemaVersion,
      exportedAt: DateTime.now().toUtc().toIso8601String(),
      appVersion: '2.0.0',
      transactions: List<Transaction>.from(transactions),
      budgets: List<Budget>.from(budgets),
      userAccounts: List<FinAccount>.from(userAccounts),
      userCategories: List<Map<String, dynamic>>.from(_userCategories),
      savingsGoals: goals,
      hutangPiutang: List<Map<String, dynamic>>.from(_hutangPiutangList),
      recurringRules: List<RecurringRule>.from(_recurringRules),
      gamification: _gamificationState,
      messages: List<ChatMessage>.from(messages),
      currentSavings: currentSavings,
      dailyLimit: dailyLimit,
      dailySpendingGoal: dailySpendingGoal,
      savingsTarget: savingsTarget,
      monthlyBudgetLimit: monthlyBudgetLimit,
      cashBalance: cashBalance,
      bankBalance: bankBalance,
      eWalletBalance: eWalletBalance,
      appLanguage: _appLanguage,
      appCurrency: _appCurrency,
      isDark: isDark,
    );
  }

  Future<void> _applyVaultSnapshot(VaultSnapshot snap) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      transactions = List<Transaction>.from(snap.transactions);
      budgets = List<Budget>.from(snap.budgets);
      if (snap.userAccounts.isNotEmpty) {
        userAccounts = List<FinAccount>.from(snap.userAccounts);
      }
      if (snap.userCategories.isNotEmpty) {
        _userCategories = List<Map<String, dynamic>>.from(snap.userCategories);
        globalUserCategories = _userCategories;
      }
      _hutangPiutangList = List<Map<String, dynamic>>.from(snap.hutangPiutang);
      _recurringRules = List<RecurringRule>.from(snap.recurringRules);
      _gamificationState = snap.gamification;
      if (snap.messages.isNotEmpty) {
        messages = List<ChatMessage>.from(snap.messages);
      }
      currentSavings = snap.currentSavings;
      dailyLimit = snap.dailyLimit;
      dailySpendingGoal = snap.dailySpendingGoal;
      savingsTarget = snap.savingsTarget;
      monthlyBudgetLimit = snap.monthlyBudgetLimit;
      cashBalance = snap.cashBalance;
      bankBalance = snap.bankBalance;
      eWalletBalance = snap.eWalletBalance;
      _appLanguage = snap.appLanguage;
      _appCurrency = snap.appCurrency;
      globalAppCurrency = _appCurrency;
      isDark = snap.isDark;
    });

    await prefs.setString(
      'finpal_txs',
      jsonEncode(StorageGuard.prepareTransactionsForStorage(transactions)),
    );
    await prefs.setString('finpal_budgets', jsonEncode(budgets.map((b) => b.toJson()).toList()));
    await prefs.setString('finpal_user_accounts', jsonEncode(userAccounts.map((a) => a.toJson()).toList()));
    await prefs.setString('finpal_user_categories', jsonEncode(_userCategories));
    await prefs.setString('finpal_savings_goals', jsonEncode(snap.savingsGoals.map((g) => g.toJson()).toList()));
    await prefs.setString('finpal_hutang_piutang', jsonEncode(_hutangPiutangList));
    await prefs.setString(
      'finpal_recurring_rules',
      jsonEncode(_recurringRules.map((r) => r.toJson()).toList()),
    );
    await prefs.setString(
      'finpal_gamification',
      jsonEncode(_gamificationState.toJson()),
    );
    await prefs.setString('finpal_msgs', jsonEncode(messages.map((m) => m.toJson()).toList()));
    await prefs.setDouble('finpal_current_savings', currentSavings);
    await prefs.setDouble('finpal_daily_limit', dailyLimit);
    await prefs.setDouble('finpal_daily_spending_goal', dailySpendingGoal);
    await prefs.setDouble('finpal_savings_target', savingsTarget);
    await prefs.setDouble('finpal_monthly_budget', monthlyBudgetLimit);
    await prefs.setDouble('finpal_cash_balance', cashBalance);
    await prefs.setDouble('finpal_bank_balance', bankBalance);
    await prefs.setDouble('finpal_ewallet_balance', eWalletBalance);
    await prefs.setString('finpal_app_language', _appLanguage);
    await prefs.setString('finpal_app_currency', _appCurrency);
    await prefs.setBool('finpal_theme_dark', isDark);
    await _processDueRecurringRules(notify: false);
    await _syncGamificationState(notify: false);
  }

  Future<CloudSession> _ensureValidCloudSession(CloudSession session) async {
    if (!session.isExpiredOrExpiringSoon) return session;
    final refreshed = await _syncService.refreshSession(
      config: _cloudConfig,
      session: session,
    );
    if (mounted) {
      setState(() => _cloudSession = refreshed);
    }
    return refreshed;
  }

  void _scheduleCloudSync() {
    if (_cloudSession == null || !_autoSyncEnabled || !_cloudConfig.enabled) return;
    _syncDebounceTimer?.cancel();
    _syncDebounceTimer = Timer(const Duration(seconds: 3), () {
      _pushCurrentVaultSilently();
    });
  }

  Future<void> _pushCurrentVaultSilently() async {
    final session = _cloudSession;
    if (session == null || !_cloudConfig.enabled || _isSyncingCloud) return;
    try {
      if (mounted) setState(() => _isSyncingCloud = true);
      final validSession = await _ensureValidCloudSession(session);
      final snap = await _buildCurrentVaultSnapshot();
      final syncedAt = await _syncService.pushVault(
        config: _cloudConfig,
        session: validSession,
        snapshot: snap,
        deviceId: kIsWeb ? 'web' : 'mobile',
      );
      if (mounted) {
        setState(() {
          _lastSyncedAt = syncedAt;
          _syncStatusError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _syncStatusError = 'Sync tertunda: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isSyncingCloud = false);
    }
  }

  Future<VaultMergeStrategy> _promptMergeStrategyDialog() async {
    final isEn = _appLanguage == 'en';
    final colors = NectarTheme(isDark);
    final selected = await showDialog<VaultMergeStrategy>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isEn ? 'Sync Local & Cloud Data' : 'Gabungkan Data Lokal & Cloud',
          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: Text(
          isEn
              ? 'We found existing data both on this device (Guest Mode) and in your Cloud account. How would you like to sync?'
              : 'Ditemukan data di perangkat ini (Mode Tamu) dan di akun Cloud Anda. Pilih metode sinkronisasi:',
          style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, VaultMergeStrategy.useCloud),
            child: Text(
              isEn ? 'Use Cloud Data' : 'Pakai Data Cloud',
              style: GoogleFonts.outfit(color: colors.textSub),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, VaultMergeStrategy.overwriteCloud),
            child: Text(
              isEn ? 'Overwrite Cloud' : 'Timpa Cloud',
              style: GoogleFonts.outfit(color: colors.amber, fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: colors.accent, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, VaultMergeStrategy.merge),
            child: Text(
              isEn ? 'Merge Both (Recommended)' : 'Gabungkan (Disarankan)',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return selected ?? VaultMergeStrategy.merge;
  }

  Future<void> _reconcileOnLogin(CloudSession session) async {
    final remote = await _syncService.pullVault(config: _cloudConfig, session: session);
    final local = await _buildCurrentVaultSnapshot();

    if (remote != null) {
      VaultMergeStrategy strategy = VaultMergeStrategy.useCloud;
      if (local.hasUserData && mounted) {
        strategy = await _promptMergeStrategyDialog();
      }
      final resolved = VaultMergeEngine.resolve(
        local: local,
        remote: remote.snapshot,
        strategy: strategy,
      );
      await _applyVaultSnapshot(resolved);
      if (strategy != VaultMergeStrategy.useCloud) {
        final syncedAt = await _syncService.pushVault(
          config: _cloudConfig,
          session: session,
          snapshot: resolved,
          deviceId: kIsWeb ? 'web' : 'mobile',
        );
        if (mounted) setState(() => _lastSyncedAt = syncedAt);
      } else if (mounted) {
        setState(() => _lastSyncedAt = remote.updatedAt);
      }
    } else if (local.hasUserData) {
      final syncedAt = await _syncService.pushVault(
        config: _cloudConfig,
        session: session,
        snapshot: local,
        deviceId: kIsWeb ? 'web' : 'mobile',
      );
      if (mounted) setState(() => _lastSyncedAt = syncedAt);
    }
  }

  Future<void> _handleCloudSignIn(String email, String password) async {
    final session = await _syncService.signIn(
      config: _cloudConfig,
      email: email,
      password: password,
    );
    if (!mounted) return;
    setState(() {
      _cloudSession = session;
      _syncStatusError = null;
    });
    await _reconcileOnLogin(session);
  }

  Future<void> _handleCloudSignUp(String email, String password) async {
    final session = await _syncService.signUp(
      config: _cloudConfig,
      email: email,
      password: password,
    );
    if (!mounted) return;
    setState(() {
      _cloudSession = session;
      _syncStatusError = null;
    });
    await _reconcileOnLogin(session);
  }

  Future<void> _handleCloudSignOut() async {
    final session = _cloudSession;
    if (session != null) {
      await _syncService.signOut(config: _cloudConfig, session: session);
    }
    _syncDebounceTimer?.cancel();
    if (mounted) {
      setState(() {
        _cloudSession = null;
        _syncStatusError = null;
      });
    }
  }

  Future<void> _handleSyncNow() async {
    final session = _cloudSession;
    if (session == null) return;
    setState(() => _isSyncingCloud = true);
    try {
      final validSession = await _ensureValidCloudSession(session);
      final remote = await _syncService.pullVault(config: _cloudConfig, session: validSession);
      final local = await _buildCurrentVaultSnapshot();
      final resolved = remote != null
          ? VaultMergeEngine.resolve(
              local: local,
              remote: remote.snapshot,
              strategy: VaultMergeStrategy.merge,
            )
          : local;
      await _applyVaultSnapshot(resolved);
      final syncedAt = await _syncService.pushVault(
        config: _cloudConfig,
        session: validSession,
        snapshot: resolved,
        deviceId: kIsWeb ? 'web' : 'mobile',
      );
      if (mounted) {
        setState(() {
          _lastSyncedAt = syncedAt;
          _syncStatusError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _syncStatusError = e.toString());
      }
      rethrow;
    } finally {
      if (mounted) setState(() => _isSyncingCloud = false);
    }
  }

  void _setDefaultCategories() {
    _userCategories = [
      {
        'key': 'Food',
        'name': 'Makanan',
        'type': 'expense',
        'iconCodePoint': Icons.restaurant_rounded.codePoint,
        'iconFontFamily': Icons.restaurant_rounded.fontFamily,
        'emoji': '🍜',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Transport',
        'name': 'Transportasi',
        'type': 'expense',
        'iconCodePoint': Icons.directions_car_rounded.codePoint,
        'iconFontFamily': Icons.directions_car_rounded.fontFamily,
        'emoji': '🚌',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Shopping',
        'name': 'Belanja',
        'type': 'expense',
        'iconCodePoint': Icons.shopping_bag_rounded.codePoint,
        'iconFontFamily': Icons.shopping_bag_rounded.fontFamily,
        'emoji': '🛍️',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Tagihan',
        'name': 'Tagihan',
        'type': 'expense',
        'iconCodePoint': Icons.receipt_long_rounded.codePoint,
        'iconFontFamily': Icons.receipt_long_rounded.fontFamily,
        'emoji': '🧾',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Entertainment',
        'name': 'Hiburan',
        'type': 'expense',
        'iconCodePoint': Icons.sports_esports_rounded.codePoint,
        'iconFontFamily': Icons.sports_esports_rounded.fontFamily,
        'emoji': '🎮',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Health',
        'name': 'Kesehatan',
        'type': 'expense',
        'iconCodePoint': Icons.favorite_rounded.codePoint,
        'iconFontFamily': Icons.favorite_rounded.fontFamily,
        'emoji': '🏥',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Savings',
        'name': 'Target Tabungan',
        'type': 'expense',
        'iconCodePoint': Icons.savings_rounded.codePoint,
        'iconFontFamily': Icons.savings_rounded.fontFamily,
        'emoji': '🐖',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Kebutuhan Rumah',
        'name': 'Kebutuhan Rumah',
        'type': 'expense',
        'iconCodePoint': Icons.home_rounded.codePoint,
        'iconFontFamily': Icons.home_rounded.fontFamily,
        'emoji': '🏠',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Investasi',
        'name': 'Investasi',
        'type': 'expense',
        'iconCodePoint': Icons.trending_up_rounded.codePoint,
        'iconFontFamily': Icons.trending_up_rounded.fontFamily,
        'emoji': '📈',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Fashion',
        'name': 'Fashion',
        'type': 'expense',
        'iconCodePoint': Icons.checkroom_rounded.codePoint,
        'iconFontFamily': Icons.checkroom_rounded.fontFamily,
        'emoji': '👗',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Tech',
        'name': 'Teknologi',
        'type': 'expense',
        'iconCodePoint': Icons.computer_rounded.codePoint,
        'iconFontFamily': Icons.computer_rounded.fontFamily,
        'emoji': '💻',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Others',
        'name': 'Lainnya',
        'type': 'expense',
        'iconCodePoint': Icons.credit_card_rounded.codePoint,
        'iconFontFamily': Icons.credit_card_rounded.fontFamily,
        'emoji': '💳',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Gaji',
        'name': 'Gaji',
        'type': 'income',
        'iconCodePoint': Icons.monetization_on_rounded.codePoint,
        'iconFontFamily': Icons.monetization_on_rounded.fontFamily,
        'emoji': '💰',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Saldo Awal',
        'name': 'Saldo Awal',
        'type': 'income',
        'iconCodePoint': Icons.account_balance_wallet_rounded.codePoint,
        'iconFontFamily': Icons.account_balance_wallet_rounded.fontFamily,
        'emoji': '👛',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Transfer',
        'name': 'Transfer',
        'type': 'both',
        'iconCodePoint': Icons.swap_horiz_rounded.codePoint,
        'iconFontFamily': Icons.swap_horiz_rounded.fontFamily,
        'emoji': '💳',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Penyesuaian Saldo',
        'name': 'Penyesuaian Saldo',
        'type': 'both',
        'iconCodePoint': Icons.settings_rounded.codePoint,
        'iconFontFamily': Icons.settings_rounded.fontFamily,
        'emoji': '⚙️',
        'subcategories': <dynamic>[],
      },
      {
        'key': 'Hutang Piutang',
        'name': 'Hutang Piutang',
        'type': 'both',
        'iconCodePoint': Icons.assignment_rounded.codePoint,
        'iconFontFamily': Icons.assignment_rounded.fontFamily,
        'emoji': '🗒️',
        'subcategories': <dynamic>[],
      },
    ];
    globalUserCategories = _userCategories;
  }

  Future<void> _saveCategories() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('finpal_user_categories', jsonEncode(_userCategories));
    globalUserCategories = _userCategories;
    _scheduleCloudSync();
  }

  void _setDefaultAccounts() {
    userAccounts = [
      FinAccount(id: 'bank', name: 'Bank BCA / Dana', balance: 0.0, emoji: '🏦'),
      FinAccount(id: 'ewallet', name: 'Bank Jago', balance: 0.0, emoji: '📱'),
      FinAccount(id: 'cash', name: 'Cash', balance: 0.0, emoji: '💵'),
    ];
  }

  void _loadDemoMessages() {
    messages = [
      const ChatMessage(
        id: 'msg-init',
        sender: 'finpal',
        text:
            'Hey! I\'m FinPal, your AI finance companion 💼\n\nTell me what you spent — like "jajan sate 75k" or upload a receipt photo. I\'ll track it instantly.',
        timestamp: '15:54 PM',
      )
    ];
  }

  Future<void> _savePreference(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) { await prefs.setBool(key, value); }
    else if (value is double) { await prefs.setDouble(key, value); }
    else if (value is String) { await prefs.setString(key, value); }
  }

  Future<void> _saveTransactions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final safeList = StorageGuard.prepareTransactionsForStorage(transactions);
      await prefs.setString('finpal_txs', jsonEncode(safeList));
      _scheduleCloudSync();
    } catch (e) {
      debugPrint('Failed to save transactions safely: $e');
    }
  }

  Future<void> _saveMessages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('finpal_msgs',
        jsonEncode(messages.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveBudgets() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'finpal_budgets',
        jsonEncode(
            budgets.map((e) => e.toJson()).toList()));
    _scheduleCloudSync();
  }

  Future<void> _saveHutangPiutangList() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'finpal_hutang_piutang', jsonEncode(_hutangPiutangList));
    _scheduleCloudSync();
  }

  Future<void> _saveAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('finpal_user_accounts',
        jsonEncode(userAccounts.map((a) => a.toJson()).toList()));
    _scheduleCloudSync();
  }

  Future<void> _saveRecurringRules() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'finpal_recurring_rules',
      jsonEncode(_recurringRules.map((r) => r.toJson()).toList()),
    );
    _scheduleCloudSync();
  }

  Future<void> _saveGamificationState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'finpal_gamification',
      jsonEncode(_gamificationState.toJson()),
    );
    _scheduleCloudSync();
  }

  Future<void> _savePinLockConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'finpal_pin_lock_config',
      jsonEncode(_pinLockConfig.toJson()),
    );
  }

  Future<void> _setPrivacyMask(bool enabled) async {
    setState(() {
      _isBalanceHidden = enabled;
      globalPrivacyMask = enabled;
    });
    await _savePreference('finpal_privacy_mode', enabled);
  }

  Future<void> _syncGamificationState({bool notify = true}) async {
    final res = GamificationEngine.syncState(
      state: _gamificationState,
      transactions: transactions,
    );
    final eval = res.challengeEvaluation;
    final bool stateChanged =
        res.updatedState.longestStreakRecorded !=
                _gamificationState.longestStreakRecorded ||
            res.updatedState.completedChallengesCount !=
                _gamificationState.completedChallengesCount ||
            (eval != null && (eval.newlyCompleted || eval.newlyFailed));

    if (!stateChanged) return;

    if (mounted) {
      setState(() {
        _gamificationState = res.updatedState;
      });
    } else {
      _gamificationState = res.updatedState;
    }
    await _saveGamificationState();

    if (notify && mounted && eval != null) {
      final isEn = _appLanguage == 'en';
      if (eval.newlyCompleted) {
        _triggerNotification(
          isEn
              ? '🏆 No-Spend Challenge completed! Amazing discipline!'
              : '🏆 Tantangan No-Spend berhasil diselesaikan!',
        );
      }
    }
  }

  Future<void> _processDueRecurringRules({bool notify = true}) async {
    if (_recurringRules.isEmpty) return;
    final defaultAccId = userAccounts.isNotEmpty ? userAccounts.first.id : 'bank';
    final runResult = RecurringScheduler.processDueRules(
      rules: _recurringRules,
      existingTransactions: transactions,
      defaultAccountId: defaultAccId,
      appLanguage: _appLanguage,
    );

    final bool rulesChanged = runResult.generatedTransactions.isNotEmpty ||
        runResult.updatedRules.length != _recurringRules.length ||
        List.generate(
          runResult.updatedRules.length,
          (i) =>
              runResult.updatedRules[i].nextDueDate !=
              _recurringRules[i].nextDueDate,
        ).any((changed) => changed);

    if (!rulesChanged && runResult.generatedTransactions.isEmpty) return;

    if (mounted) {
      setState(() {
        _recurringRules = runResult.updatedRules;
        for (final tx in runResult.generatedTransactions.reversed) {
          if (!transactions.any((existing) => existing.id == tx.id)) {
            transactions.insert(0, tx);
            if (SavingsSyncCalculator.contributesToSavings(tx)) {
              currentSavings = SavingsSyncCalculator.onAdd(currentSavings, tx);
            }
          }
        }
      });
    }

    await _saveRecurringRules();
    if (runResult.generatedTransactions.isNotEmpty) {
      await _saveTransactions();
      await _savePreference('finpal_current_savings', currentSavings);
      _triggerCritiqueRefresh();
      if (notify && mounted) {
        final count = runResult.generatedTransactions.length;
        final isEn = _appLanguage == 'en';
        _triggerNotification(
          isEn
              ? '$count recurring transaction${count == 1 ? '' : 's'} recorded automatically!'
              : '$count transaksi berulang dicatat otomatis!',
        );
      }
    }
  }

  // ==========================================
  // LOGIC HANDLERS
  // ==========================================

  void _toggleTheme() {
    if (_themeAnimCtrl.isAnimating) return;
    final targetIsDark = !isDark;
    setState(() {
      _isAnimatingTheme = true;
      _themeTargetIsDark = targetIsDark;
    });

    _themeAnimCtrl.forward(from: 0.0).then((_) {
      if (mounted) {
        setState(() {
          isDark = targetIsDark;
          _isAnimatingTheme = false;
        });
        _savePreference('finpal_theme_dark', isDark);
        _themeAnimCtrl.reset();
      }
    });
  }

  // ignore: unused_element
  void _addSavings(double amount) { // retained for AI chatbot savings-boost integration
    _updateChatState(() {
      currentSavings += amount;
      final newTx = Transaction(
        id: 'tx-boost-${DateTime.now().millisecondsSinceEpoch}',
        date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
        category: 'Savings',
        amount: amount,
        description: 'Savings Deposit 🐖',
        type: 'income',
        accountId: _selectedAccountId == 'all'
            ? (userAccounts.isNotEmpty ? userAccounts.first.id : 'bank')
            : _selectedAccountId,
      );
      transactions.insert(0, newTx);
      final timeStr = DateFormat('hh:mm a').format(DateTime.now());
      messages.add(ChatMessage(
        id: 'system-feed-${DateTime.now().millisecondsSinceEpoch}',
        sender: 'finpal',
        text:
            'Savings boosted by +${formatFullRupiah(amount)}! You\'re building real wealth 💎',
        timestamp: timeStr,
      ));
    });
    _savePreference('finpal_current_savings', currentSavings);
    _saveTransactions();
    _saveMessages();
    _triggerCritiqueRefresh();
  }

  void _deleteTransaction(String id) {
    _updateChatState(() {
      final idx = transactions.indexWhere((t) => t.id == id);
      if (idx == -1) return;
      final tx = transactions[idx];
      if (SavingsSyncCalculator.contributesToSavings(tx)) {
        currentSavings = SavingsSyncCalculator.onDelete(currentSavings, tx);
        _savePreference('finpal_current_savings', currentSavings);
      }
      transactions.removeAt(idx);
    });
    _saveTransactions();
    _syncGamificationState();
    _triggerCritiqueRefresh();
  }

  // ── Update existing transaction (for edit feature)
  void _updateTransaction(Transaction updated) {
    _updateChatState(() {
      final idx = transactions.indexWhere((t) => t.id == updated.id);
      if (idx != -1) {
        final oldTx = transactions[idx];
        final synced = SavingsSyncCalculator.onUpdate(currentSavings, oldTx, updated);
        if (synced != currentSavings) {
          currentSavings = synced;
          _savePreference('finpal_current_savings', currentSavings);
        }
        transactions[idx] = updated;
      }
    });
    _saveTransactions();
    _syncGamificationState();
    _triggerCritiqueRefresh();
  }

  // ── Open TambahTransaksiScreen pre-filled with existing transaction for editing
  void _openEditTransaksiScreen(Transaction tx) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TambahTransaksiScreen(
          isDark: isDark,
          appLanguage: _appLanguage,
          userAccounts: userAccounts,
          userCategories: _userCategories,
          initialType: tx.type,
          activeAccountId: tx.accountId,
          initialTransaction: tx, // pre-fill form with existing data
          onSave: (updatedTx) {
            _updateTransaction(updatedTx);
          },
        ),
      ),
    );
  }

  void _confirmDeleteTransaction(Transaction tx, NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.85, end: 1.0),
        duration: const Duration(milliseconds: 300),
        curve: Curves.elasticOut,
        builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
        child: Dialog(
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [colors.red.withOpacity(0.18), colors.red.withOpacity(0.05)],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.red.withOpacity(0.2), width: 1.5),
                  ),
                  child: Icon(Icons.delete_rounded, color: colors.red, size: 34),
                ),
                const SizedBox(height: 20),
                Text(
                  isEn ? 'Delete Transaction?' : 'Hapus Transaksi?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w700, fontSize: 18),
                ),
                const SizedBox(height: 10),
                Text(
                  isEn
                      ? 'This action cannot be undone.'
                      : 'Tindakan ini tidak dapat dibatalkan.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: colors.border, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(isEn ? 'Cancel' : 'Batal',
                            style: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.w600, fontSize: 14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.red,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _deleteTransaction(tx.id);
                          },
                          child: Text(isEn ? 'Delete' : 'Hapus',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _checkSpendingAndAlert(double newExpenseAmount) {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final double todayExpenses = transactions
        .where((t) => t.date == todayStr && t.type == 'expense')
        .fold(0, (sum, item) => sum + item.amount);
    final alertMsg = SpendingAlertEvaluator.evaluate(
      todayExpenses: todayExpenses,
      dailyLimit: dailyLimit,
      dailySpendingGoal: dailySpendingGoal,
      showWarningThreshold: showWarningThreshold,
      warningThresholdPercent: warningThresholdPercent,
      formatAmount: formatRupiah,
    );
    if (alertMsg != null) {
      _triggerNotification(alertMsg);
    }
  }

  void _applyManualTransaction(Transaction tx) {
    _updateChatState(() {
      if (transactions.any((t) => t.id == tx.id)) return;
      transactions.insert(0, tx);
      if (SavingsSyncCalculator.contributesToSavings(tx)) {
        currentSavings = SavingsSyncCalculator.onAdd(currentSavings, tx);
        _savePreference('finpal_current_savings', currentSavings);
      } else if (tx.type == 'expense' && tx.date == DateFormat('yyyy-MM-dd').format(DateTime.now())) {
        _checkSpendingAndAlert(tx.amount);
      }
    });
    _saveTransactions();
    _syncGamificationState();
    _triggerCritiqueRefresh();
  }

  void _clearChat() {
    _updateChatState(() => _loadDemoMessages());
    _saveMessages();
  }

  // ==========================================
  // IMAGE ATTACHMENT
  // ==========================================

  Future<void> _pickImage() async {
    final colors = NectarTheme(isDark);
    final picker = ImagePicker();
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _appLanguage == 'en' ? 'Attach Receipt' : 'Lampirkan Nota',
          style: GoogleFonts.outfit(
            color: colors.text,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        content: Text(
          _appLanguage == 'en'
              ? 'Take a photo or pick from gallery to scan your receipt.'
              : 'Ambil foto atau pilih dari galeri untuk memindai nota Anda.',
          style: GoogleFonts.outfit(
            color: colors.textSub,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
            child: Text(
              _appLanguage == 'en' ? 'Gallery' : 'Galeri',
              style: GoogleFonts.outfit(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ImageSource.camera),
            child: Text(
              _appLanguage == 'en' ? 'Camera' : 'Kamera',
              style: GoogleFonts.outfit(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    if (source == null) return;
    try {
      if (source == ImageSource.camera && kIsWeb) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: colors.accent,
            content: Text(
              _appLanguage == 'en'
                  ? 'Note: Desktop browsers will open file upload instead of camera.'
                  : 'Catatan: Browser desktop akan membuka unggah berkas sebagai ganti kamera.',
              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 75,
      );
      if (pickedFile == null) return;
      final bytes = await pickedFile.readAsBytes();
      final ext = pickedFile.path.split('.').last.toLowerCase();
      String mime = 'image/jpeg';
      if (ext == 'png') mime = 'image/png';
      if (ext == 'webp') mime = 'image/webp';
      if (ext == 'gif') mime = 'image/gif';

      final compressed = await compressReceiptImage(
        bytes: bytes,
        originalMime: mime,
      );

      _updateChatState(() {
        _selectedImage = pickedFile;
        _selectedImageBase64 = compressed.base64Data;
        _selectedImageMime = compressed.mimeType;
        _selectedImageSizeLabel = compressed.sizeSummaryLabel;
      });
    } catch (e) {
      debugPrint("Error picking image: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: colors.red,
            content: Text(
              _appLanguage == 'en'
                  ? 'Failed to open camera/gallery: $e'
                  : 'Gagal membuka kamera/galeri: $e',
              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
    }
  }

  void _removeImage() {
    _updateChatState(() {
      _selectedImage = null;
      _selectedImageBase64 = null;
      _selectedImageMime = null;
      _selectedImageSizeLabel = null;
    });
  }

  // ==========================================
  // API SERVICE CALLS
  // ==========================================

  void _toggleListening() async {
    if (!_speechEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Voice input is not available or permission denied.'), backgroundColor: Colors.red),
        );
      }
      return;
    }
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      _chatSheetStateSetter?.call();
    } else {
      setState(() => _isListening = true);
      _chatSheetStateSetter?.call();
      await _speech.listen(
        localeId: 'id_ID',
        onResult: (result) {
          setState(() {
            _chatController.text = result.recognizedWords;
            if (result.finalResult) {
              _isListening = false;
            }
          });
          _chatSheetStateSetter?.call();
        },
      );
    }
  }
  Future<void> _sendMessage() async {
    final text = _chatController.text.trim();
    if (text.isEmpty && _selectedImageBase64 == null) return;

    final userMsgId =
        'user-msg-${DateTime.now().millisecondsSinceEpoch}';
    final timeStr = DateFormat('hh:mm a').format(DateTime.now());
    String displayedText = text;
    if (displayedText.isEmpty && _selectedImage != null) {
      displayedText = 'Processed receipt: ${_selectedImage!.name}';
    }

    final userMsg = ChatMessage(
      id: userMsgId,
      sender: 'user',
      text: displayedText,
      timestamp: timeStr,
      imageUrl: _selectedImageBase64 != null
          ? 'data:$_selectedImageMime;base64,$_selectedImageBase64'
          : null,
    );

    _updateChatState(() {
      messages.add(userMsg);
      isProcessingChat = true;
      _chatController.clear();
    });
    _removeImage();
    _saveMessages();
    _scrollToBottom();

    try {
      final responseBody =
          await _callProcessEndpoint(displayedText, userMsg.imageUrl);
      final bool hasImage = userMsg.imageUrl != null;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final defaultAccountId = _selectedAccountId == 'all'
          ? (userAccounts.isNotEmpty ? userAccounts.first.id : 'bank')
          : _selectedAccountId;
      final todayFallback = DateFormat('yyyy-MM-dd').format(DateTime.now());

      final List<Transaction> extractedList = [];
      final rawItems = responseBody['transactions'];
      if (rawItems is List) {
        for (int i = 0; i < rawItems.length; i++) {
          final raw = rawItems[i];
          if (raw is Map) {
            final item = Map<String, dynamic>.from(raw);
            final double amt = (item['amount'] as num?)?.toDouble() ?? 0.0;
            if (amt > 0 || (hasImage && i == 0)) {
              final desc = item['description'] != null &&
                      item['description'].toString().trim().isNotEmpty
                  ? item['description'].toString().trim()
                  : (hasImage ? 'Scan Struk / Receipt' : 'Transaction');
              extractedList.add(
                Transaction(
                  id: 'tx-$nowMs-$i',
                  date: (item['date'] as String?) ?? todayFallback,
                  category: (item['category'] as String?) ?? 'Others',
                  amount: amt,
                  description: desc,
                  type: (item['type'] as String?) ?? 'expense',
                  accountId: defaultAccountId,
                  slangComment: (item['slangExplanation'] as String?) ??
                      (hasImage && amt == 0
                          ? 'Silakan klik Edit untuk memeriksa atau mengisi nominal struk.'
                          : ''),
                  receiptUrl: hasImage && i == 0 ? userMsg.imageUrl : null,
                ),
              );
            }
          }
        }
      }

      if (extractedList.isEmpty) {
        final double amount = (responseBody['amount'] as num?)?.toDouble() ?? 0.0;
        if (amount > 0 || hasImage) {
          extractedList.add(
            Transaction(
              id: 'tx-$nowMs',
              date: responseBody['date'] ?? todayFallback,
              category: responseBody['category'] ?? 'Others',
              amount: amount,
              description: responseBody['description'] != null &&
                      responseBody['description'].toString().trim().isNotEmpty
                  ? responseBody['description']
                  : (hasImage ? 'Scan Struk / Receipt' : 'Transaction'),
              type: responseBody['type'] ?? 'expense',
              accountId: defaultAccountId,
              slangComment: responseBody['slangExplanation'] ??
                  (hasImage && amount == 0
                      ? 'Silakan klik Edit untuk memeriksa atau mengisi nominal struk.'
                      : ''),
              receiptUrl: userMsg.imageUrl,
            ),
          );
        }
      }

      final finpalMsg = ChatMessage(
        id: 'finpal-msg-$nowMs',
        sender: 'finpal',
        text: responseBody['reply'] ?? 'Got it!',
        timestamp: DateFormat('hh:mm a').format(DateTime.now()),
        extractedTransaction: extractedList.isNotEmpty ? extractedList.first : null,
        extractedTransactions: extractedList.isNotEmpty ? extractedList : null,
        aiProviderLabel: responseBody['providerBadge'] as String?,
      );
      _updateChatState(() {
        messages.add(finpalMsg);
        for (final tx in extractedList) {
          pendingTransactions[tx.id] = tx;
        }
      });
      _saveMessages();
      _triggerCritiqueRefresh();
    } catch (e) {
      final errTime = DateFormat('hh:mm a').format(DateTime.now());
      _updateChatState(() {
        messages.add(ChatMessage(
          id: 'finpal-err-${DateTime.now().millisecondsSinceEpoch}',
          sender: 'finpal',
          text: 'Connection error: ${e.toString()}',
          timestamp: errTime,
        ));
      });
      _saveMessages();
    } finally {
      _updateChatState(() => isProcessingChat = false);
      _scrollToBottom();
    }
  }

  Future<Map<String, dynamic>> _callProcessEndpoint(
      String prompt, String? fullDataUri) async {
    return await _queryAiBackend(prompt, imageUrl: fullDataUri);
  }

  String _resolveApiBaseUrl() {
    return ApiConfig.resolveBaseUrl(
      isWeb: kIsWeb,
      currentOrigin: Uri.base.origin,
      configuredServerUrl: baseServerUrl,
    );
  }

  Future<List<SavingsGoal>> _loadSavingsGoalsForMetrics() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final goalsStr = prefs.getString('finpal_savings_goals');
      if (goalsStr == null || goalsStr.isEmpty) return [];
      final List<dynamic> decoded = jsonDecode(goalsStr);
      return decoded
          .map((e) => SavingsGoal.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _fetchAICritique({bool force = false}) async {
    final goals = await _loadSavingsGoalsForMetrics();
    final metrics = CritiqueMetricsCalculator.compute(
      transactions: transactions,
      savingsGoals: goals,
    );
    final signature =
        '${metrics.topCategory}:${metrics.topCategoryAmount.round()}:${metrics.totalMonthlyExpenses.round()}:${currentSavings.round()}:${savingsTarget.round()}:${metrics.daysSinceLastSaving}:$_appLanguage:$_appCurrency';

    if (!force && signature == _lastCritiqueSignature && cachedCritiques.isNotEmpty) {
      return;
    }

    if (!mounted) return;
    setState(() {
      isLoadingCritique = true;
      critiqueError = null;
    });

    try {
      final responseBody = await _callCritiqueEndpoint(metrics);
      final List<dynamic>? critiquesJson =
          responseBody['critiques'] as List<dynamic>?;
      if (critiquesJson != null && critiquesJson.isNotEmpty) {
        _lastCritiqueSignature = signature;
        setState(() => cachedCritiques =
            critiquesJson.map((e) => e.toString()).toList());
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            'finpal_critique_cache', jsonEncode(cachedCritiques));
      } else {
        throw Exception('Invalid critiques array');
      }
    } catch (e) {
      setState(() =>
          critiqueError = 'AI critique unavailable: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => isLoadingCritique = false);
      }
    }
  }

  Future<Map<String, dynamic>> _callCritiqueEndpoint(CritiqueMetrics metrics) async {
    return await _queryAiCritiqueBackend(metrics);
  }

  // ==========================================
  // 4-TIER RESILIENT AI BACKEND GATEWAY
  // (Server-side prompts & multi-provider fallback)
  // ==========================================
  Future<Map<String, dynamic>> _queryAiBackend(String userText, {String? imageUrl}) async {
    final baseUrl = _resolveApiBaseUrl();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final bool hasImage = imageUrl != null && imageUrl.isNotEmpty;

    if (hasImage) {
      return await _aiService.scanReceipt(
        baseUrl: baseUrl,
        imageDataUrl: imageUrl,
        message: userText,
        today: today,
        language: _appLanguage,
        currency: _appCurrency,
      );
    }

    final recentMessages = messages.reversed.take(6).toList().reversed;
    final history = recentMessages
        .map((m) => {
              'role': m.sender == 'user' ? 'user' : 'assistant',
              'content': m.text,
            })
        .toList();

    return await _aiService.sendChat(
      baseUrl: baseUrl,
      message: userText,
      history: history,
      today: today,
      language: _appLanguage,
      currency: _appCurrency,
    );
  }

  Future<Map<String, dynamic>> _queryAiCritiqueBackend(CritiqueMetrics metrics) async {
    return await _aiService.fetchCritique(
      baseUrl: _resolveApiBaseUrl(),
      metrics: metrics,
      totalSavings: currentSavings,
      savingsTarget: savingsTarget,
      language: _appLanguage,
      currency: _appCurrency,
    );
  }

  void _triggerCritiqueRefresh() {
    if (transactions.isNotEmpty) _fetchAICritique();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ==========================================
  // MAIN BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _themeAnim,
      builder: (ctx, _) {
        final colors = NectarTheme(
          isDark,
          animValue: _isAnimatingTheme ? _themeAnim.value : null,
          targetIsDark: _isAnimatingTheme ? _themeTargetIsDark : null,
        );

        Widget mainContent;
        if (_isSearchOpen && _currentTab == 0) {
          mainContent = _buildSearchScreen(colors);
        } else {
          mainContent = Stack(
            children: [
              Scaffold(
                backgroundColor: colors.bg,
                body: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      _buildTopBar(colors),
                      _buildNotificationBanner(colors),
                      Expanded(
                        child: PageView(
                          controller: _pageController,
                          physics: const NeverScrollableScrollPhysics(),
                          onPageChanged: (index) =>
                              setState(() => _currentTab = index),
                          children: [
                            _buildHomeRoom(colors),
                            _buildLaporanRoom(colors),
                            _buildAnggaranRoom(colors),
                            _buildSettingsRoom(colors),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                floatingActionButton: FloatingActionButton(
                  backgroundColor: _isFabExpanded ? const Color(0xFF1E293B) : colors.accent,
                  elevation: 8,
                  shape: const CircleBorder(),
                  onPressed: () => _toggleFabMenu(!_isFabExpanded),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      _isFabExpanded ? Icons.close_rounded : Icons.add,
                      key: ValueKey(_isFabExpanded),
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                floatingActionButtonLocation:
                    FloatingActionButtonLocation.centerDocked,
                bottomNavigationBar: _buildBottomAppBar(colors),
              ),
              if (_isFabExpanded) _buildFabMenuOverlay(colors),
            ],
          );
        }

        return Container(
          color: colors.bg,
          child: Center(
            child: ClipRect(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Stack(
                  children: [
                    mainContent,
                    if (_isPinLocked && _pinLockConfig.isEnabled)
                      Positioned.fill(
                        child: PinLockOverlay(
                          isDark: isDark,
                          appLanguage: _appLanguage,
                          config: _pinLockConfig,
                          onConfigUpdated: (updatedCfg) {
                            setState(() => _pinLockConfig = updatedCfg);
                            _savePinLockConfig();
                          },
                          onUnlocked: () {
                            setState(() => _isPinLocked = false);
                          },
                          onResetPinLock: () {
                            setState(() {
                              _pinLockConfig = PinLockConfig.disabled;
                              _isPinLocked = false;
                            });
                            _savePinLockConfig();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // TOP BAR
  // ==========================================

  Widget _buildTopBar(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    final tabTitles = isEn
        ? ['Home', 'Report', 'Budget', 'Settings']
        : ['Home', 'Laporan', 'Anggaran', 'Pengaturan'];
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
      color: colors.bg,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: _currentTab == 0
                ? GestureDetector(
                    onTap: () => _showAccountSelectorSheet(colors),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_selectedAccountId != 'all') ...[
                              _buildAccountIconHelper(
                                userAccounts.firstWhere((a) => a.id == _selectedAccountId, orElse: () => userAccounts.first),
                                colors: colors,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                            ] else ...[
                              const Text('💼 ', style: TextStyle(fontSize: 18)),
                            ],
                            Flexible(
                              child: Text(
                                _selectedAccountId == 'all'
                                    ? (isEn ? 'All Accounts' : 'Semua Akun')
                                    : userAccounts.firstWhere((a) => a.id == _selectedAccountId, orElse: () => userAccounts.first).name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  color: colors.text,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: colors.textSub,
                              size: 18,
                            ),
                          ],
                        ),
                        Text(
                          DateFormat('MMMM dd, yyyy', isEn ? 'en_US' : 'id_ID').format(DateTime.now()),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                              color: colors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                : _currentTab == 1
                    ? GestureDetector(
                        onTap: () => _showLaporanAccountSelector(colors),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_selectedLaporanAccountId != 'all') ...[
                                  _buildAccountIconHelper(
                                    userAccounts.firstWhere((a) => a.id == _selectedLaporanAccountId, orElse: () => userAccounts.first),
                                    colors: colors,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                ] else ...[
                                  const Text('💼 ', style: TextStyle(fontSize: 18)),
                                ],
                                Flexible(
                                  child: Text(
                                    _selectedLaporanAccountId == 'all'
                                        ? (isEn ? 'All Accounts' : 'Semua Akun')
                                        : userAccounts.firstWhere((a) => a.id == _selectedLaporanAccountId, orElse: () => userAccounts.first).name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: colors.text,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: colors.textSub,
                                  size: 18,
                                ),
                              ],
                            ),
                            Text(
                              isEn ? 'Report' : 'Laporan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                  color: colors.textMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tabTitles[_currentTab],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              color: colors.text,
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
          ),
          const SizedBox(width: 8),
          Row(
            children: [
              GestureDetector(
                onTap: () => _showChatSheet(colors),
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.accent.withValues(alpha: 0.25)),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: colors.accent,
                    size: 17,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              if (_currentTab == 0) ...[
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isSearchOpen = true;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.border),
                    ),
                    child: Icon(
                      Icons.search,
                      color: colors.textSub,
                      size: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ] else if (_currentTab == 1) ...[
                GestureDetector(
                  onTap: () => _showExportFormatSelector(colors),
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.border),
                    ),
                    child: Icon(
                      Icons.ios_share_rounded,
                      color: colors.textSub,
                      size: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ] else if (_currentTab == 2) ...[
                GestureDetector(
                  onTap: () => _copyPreviousMonthBudgets(colors),
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.border),
                    ),
                    child: Icon(
                      Icons.copy_all_rounded,
                      color: colors.textSub,
                      size: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              GestureDetector(
                onTap: _toggleTheme,
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.border),
                  ),
                  child: SizedBox(
                    width: 17,
                    height: 17,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, animation) {
                        return RotationTransition(
                          turns: Tween<double>(begin: 0.75, end: 1.0).animate(
                            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
                          ),
                          child: ScaleTransition(
                            scale: animation,
                            child: FadeTransition(
                              opacity: animation,
                              child: child,
                            ),
                          ),
                        );
                      },
                      child: Icon(
                        isDark ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined,
                        key: ValueKey<bool>(isDark),
                        color: colors.textSub,
                        size: 17,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      colors: [colors.accent, colors.accentLight]),
                ),
                child: const CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.transparent,
                  child: Text('FP',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // BOTTOM APP BAR
  // ==========================================

  Widget _buildBottomAppBar(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    return BottomAppBar(
      color: colors.card,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      padding: EdgeInsets.zero,
      height: 64,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(colors, 0, Icons.home_outlined,
              Icons.home_rounded, 'Home'),
          _buildNavItem(colors, 1, Icons.insert_chart_outlined,
              Icons.insert_chart_rounded, isEn ? 'Report' : 'Laporan'),
          const SizedBox(width: 56), // FAB space
          _buildNavItem(colors, 2, Icons.wallet_outlined,
              Icons.wallet_rounded, isEn ? 'Budget' : 'Anggaran'),
          _buildNavItem(colors, 3, Icons.settings_outlined,
              Icons.settings_rounded, isEn ? 'Settings' : 'Pengaturan'),
        ],
      ),
    );
  }

  Widget _buildNavItem(NectarTheme colors, int index, IconData icon,
      IconData activeIcon, String label) {
    final isSelected = _currentTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _currentTab = index);
          _pageController.animateToPage(index,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeInOut);
        },
        child: Container(
          color: Colors.transparent,
          padding:
              const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  isSelected ? activeIcon : icon,
                  key: ValueKey(isSelected),
                  color:
                      isSelected ? colors.accent : colors.textMuted,
                  size: 22,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  color:
                      isSelected ? colors.accent : colors.textMuted,
                  fontSize: 10,
                  fontWeight: isSelected
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // NOTIFICATION BANNER
  // ==========================================

  Widget _buildNotificationBanner(NectarTheme colors) {
    return AnimatedCrossFade(
      firstChild: Container(
        width: double.infinity,
        margin:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: colors.amber.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: colors.amber.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(Icons.notifications_active_outlined,
                color: colors.amber, size: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _mockNotificationMessage ?? '',
                style: GoogleFonts.outfit(
                    color: colors.text, fontSize: 12),
              ),
            ),
            GestureDetector(
              onTap: () =>
                  setState(() => _showNotificationBanner = false),
              child: Icon(Icons.close, color: colors.textMuted, size: 15),
            ),
          ],
        ),
      ),
      secondChild: const SizedBox.shrink(),
      crossFadeState: _showNotificationBanner
          ? CrossFadeState.showFirst
          : CrossFadeState.showSecond,
      duration: const Duration(milliseconds: 300),
    );
  }

  // ==========================================
  // ROOM 1: HOME
  // ==========================================

  // Helper to filter transactions based on account, period, type filter, and search query
  List<Transaction> _getFilteredTransactions() {
    List<Transaction> result = transactions;

    // 1. Filter by Account
    if (_selectedAccountId != 'all') {
      result = result.where((t) =>
          _getTxAccountId(t) == _selectedAccountId ||
          (t.type == 'transfer' && t.transferToAccountId == _selectedAccountId)).toList();
    }

    // 2. Filter by Period (Reference date: DateTime.now())
    final baseDate = DateTime.now();
    result = result.where((t) {
      try {
        final txDate = DateTime.parse(t.date);
        switch (_periodType) {
          case 'daily':
            return txDate.year == baseDate.year &&
                txDate.month == baseDate.month &&
                txDate.day == baseDate.day;
          case 'weekly':
            final diff = baseDate.difference(txDate).inDays;
            return diff >= 0 && diff < 7;
          case 'monthly':
            return txDate.year == baseDate.year && txDate.month == baseDate.month;
          case '3months':
            final monthDiff = (baseDate.year - txDate.year) * 12 + (baseDate.month - txDate.month);
            return monthDiff >= 0 && monthDiff < 3;
          case '6months':
            final monthDiff = (baseDate.year - txDate.year) * 12 + (baseDate.month - txDate.month);
            return monthDiff >= 0 && monthDiff < 6;
          case 'custom':
          default:
            return true;
        }
      } catch (_) {
        return true;
      }
    }).toList();

    // 3. Filter by Home Filter type (Semua, Kategori, Pemasukan, Pengeluaran)
    if (_homeTypeFilter == 'income') {
      result = result.where((t) => t.type == 'income').toList();
    } else if (_homeTypeFilter == 'expense') {
      result = result.where((t) => t.type == 'expense').toList();
    } else if (_homeTypeFilter == 'category' && _homeCategoryFilter != null) {
      final filterCat = _homeCategoryFilter!.toLowerCase();
      result = result.where((t) {
        final txCat = t.category.toLowerCase();
        if (txCat == filterCat) return true;
        for (var c in _userCategories) {
          final key = c['key'].toString().toLowerCase();
          final name = c['name'].toString().toLowerCase();
          if (name == filterCat || key == filterCat) {
            if (txCat == key || txCat == name) {
              return true;
            }
          }
        }
        return false;
      }).toList();
    }

    // 4. Filter by search query
    if (_homeSearchQuery.isNotEmpty) {
      final query = _homeSearchQuery.toLowerCase();
      result = result.where((t) =>
          t.description.toLowerCase().contains(query) ||
          t.category.toLowerCase().contains(query) ||
          _getCategoryLabel(t.category).toLowerCase().contains(query)).toList();
    }

    return result;
  }

  String _getTxAccountId(Transaction tx) {
    if (tx.accountId != null) {
      if (userAccounts.any((a) => a.id == tx.accountId)) {
        return tx.accountId!;
      }
    }
    return userAccounts.isNotEmpty ? userAccounts.first.id : 'bank';
  }

  // Helper to compute account balances dynamically
  double _getAccountBalance(String accountId) {
    if (accountId == 'all') {
      double total = 0;
      for (var acc in userAccounts) {
        total += _getAccountBalance(acc.id);
      }
      return total;
    }

    final account = userAccounts.firstWhere(
      (a) => a.id == accountId,
      orElse: () => FinAccount(id: 'temp', name: 'temp', balance: 0, emoji: ''),
    );
    double baseBalance = account.balance;

    double txDiff = 0;
    for (var tx in transactions) {
      if (tx.type == 'transfer') {
        if (tx.accountId == accountId) {
          txDiff -= tx.amount;
        } else if (tx.transferToAccountId == accountId) {
          txDiff += tx.amount;
        }
      } else {
        final txAccId = _getTxAccountId(tx);
        if (txAccId == accountId) {
          if (tx.type == 'income') {
            txDiff += tx.amount;
          } else {
            txDiff -= tx.amount;
          }
        }
      }
    }
    return baseBalance + txDiff;
  }

  // Helper to calculate card metrics (Kas Masuk, Kas Keluar, Kas Bersih)
  Map<String, double> _getCardMetrics(List<Transaction> filteredTxs) {
    double income = 0;
    double expense = 0;
    for (var tx in filteredTxs) {
      if (tx.type == 'income') {
        income += tx.amount;
      } else {
        expense += tx.amount;
      }
    }
    return {
      'income': income,
      'expense': expense,
      'net': income - expense,
    };
  }

  Widget _buildHomeRoom(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    final filtered = _getFilteredTransactions();
    final totalBalance = _getAccountBalance(_selectedAccountId);
    final metrics = _getCardMetrics(filtered);
    final upcomingBills = RecurringScheduler.getUpcomingReminders(rules: _recurringRules);
    final streakInfo = GamificationEngine.computeStreak(
      transactions: transactions,
      checkInDates: _gamificationState.checkInDates,
      longestStreakRecorded: _gamificationState.longestStreakRecorded,
    );
    final activeChallenge = _gamificationState.activeChallenge;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPremiumWalletCard(
          colors,
          totalBalance,
          metrics['income']!,
          metrics['expense']!,
          metrics['net']!,
        ),
        if (streakInfo.currentStreak > 0 || activeChallenge != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _showGamificationSheet(colors),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: colors.accent.withOpacity(isDark ? 0.14 : 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.accent.withOpacity(0.32)),
                ),
                child: Row(
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 15)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        activeChallenge != null &&
                                activeChallenge.status == NoSpendChallengeStatus.active
                            ? (isEn
                                ? '${streakInfo.currentStreak}d Streak • ${activeChallenge.title} active'
                                : 'Streak ${streakInfo.currentStreak} Hari • ${activeChallenge.title} aktif')
                            : (isEn
                                ? '${streakInfo.currentStreak}-day tracking streak! Keep it going'
                                : 'Streak ${streakInfo.currentStreak} hari mencatat! Pertahankan'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: colors.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isEn ? 'View →' : 'Lihat →',
                      style: GoogleFonts.outfit(
                        color: colors.accentLight,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (upcomingBills.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _showRecurringBillsSheet(colors),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: colors.amber.withOpacity(isDark ? 0.14 : 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.amber.withOpacity(0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.notifications_active_rounded, color: colors.amber, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isEn
                            ? '${upcomingBills.length} upcoming/overdue bill${upcomingBills.length == 1 ? '' : 's'} (${upcomingBills.first.rule.title})'
                            : '${upcomingBills.length} tagihan segera/jatuh tempo (${upcomingBills.first.rule.title})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: colors.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isEn ? 'Manage →' : 'Kelola →',
                      style: GoogleFonts.outfit(
                        color: colors.amber,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isEn ? 'Transaction History' : 'Riwayat Transaksi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: colors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isEn
                    ? '${filtered.length} transaction${filtered.length == 1 ? "" : "s"}'
                    : '${filtered.length} transaksi',
                style: GoogleFonts.outfit(
                  color: colors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        _buildHomeFilterCapsules(colors),
        const SizedBox(height: 10),
        Expanded(
          child: _buildHomeTransactionSection(colors, filtered),
        ),
      ],
    );
  }

  Widget _buildPremiumWalletCard(
      NectarTheme colors, double balance, double income, double expense, double net) {
    final isEn = _appLanguage == 'en';
    String periodLabel = isEn ? 'Monthly' : 'Bulanan';
    if (_periodType == 'daily') periodLabel = isEn ? 'Today' : 'Hari Ini';
    if (_periodType == 'weekly') periodLabel = isEn ? 'Weekly' : 'Minggu Ini';
    if (_periodType == 'monthly') periodLabel = isEn ? 'Monthly' : 'Bulan Ini';
    if (_periodType == '3months') periodLabel = isEn ? '3 Months' : '3 Bulan';
    if (_periodType == '6months') periodLabel = isEn ? '6 Months' : '6 Bulan';
    if (_periodType == 'custom') periodLabel = isEn ? 'All' : 'Semua';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.lerpColor(const Color(0xFF1C1F2E), const Color(0xFFE2E8F0)),
            colors.lerpColor(const Color(0xFF12141A), const Color(0xFFF1F5F9)),
            colors.lerpColor(colors.accent.withValues(alpha: 0.18), colors.accent.withValues(alpha: 0.12)),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: colors.accent.withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              top: -30,
              right: -20,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.accent.withValues(alpha: 0.07),
                ),
              ),
            ),
            Positioned(
              bottom: -40,
              left: -10,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.green.withValues(alpha: 0.06),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                isEn ? 'Total Balance' : 'Total Saldo',
                                style: GoogleFonts.outfit(
                                  color: colors.textSub,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Semantics(
                                button: true,
                                label: _isBalanceHidden
                                    ? (isEn ? 'Show balance' : 'Tampilkan saldo')
                                    : (isEn ? 'Hide balance' : 'Sembunyikan saldo'),
                                child: Tooltip(
                                  message: _isBalanceHidden
                                      ? (isEn ? 'Show balance' : 'Tampilkan saldo')
                                      : (isEn ? 'Hide balance' : 'Sembunyikan saldo'),
                                  child: MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    child: GestureDetector(
                                      onTap: () => _setPrivacyMask(!_isBalanceHidden),
                                      child: Icon(
                                        _isBalanceHidden
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        color: colors.textMuted,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _isBalanceHidden ? 'Rp ••••••' : formatFullRupiah(balance),
                            style: GoogleFonts.outfit(
                              color: colors.text,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1,
                              fontFeatures: colors.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          GestureDetector(
                            onTap: () => _showPeriodSelectorSheet(colors),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: colors.lerpColor(
                                    Colors.white.withValues(alpha: 0.08),
                                    Colors.black.withValues(alpha: 0.05)),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: colors.lerpColor(
                                        Colors.white.withValues(alpha: 0.12),
                                        Colors.black.withValues(alpha: 0.08))),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.calendar_today_rounded,
                                      color: colors.textSub, size: 10),
                                  const SizedBox(width: 4),
                                  Text(
                                    periodLabel,
                                    style: GoogleFonts.outfit(
                                      color: colors.textSub,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(Icons.keyboard_arrow_down_rounded,
                                      color: colors.textSub, size: 12),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    height: 1,
                    color: colors.divider,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: _buildWalletMetric(
                          colors,
                           isEn ? 'Cash In' : 'Kas Masuk',
                          _isBalanceHidden ? null : income,
                          colors.green,
                          Icons.arrow_downward_rounded,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: colors.divider,
                      ),
                      Expanded(
                        child: _buildWalletMetric(
                          colors,
                           isEn ? 'Cash Out' : 'Kas Keluar',
                          _isBalanceHidden ? null : expense,
                          colors.red,
                          Icons.arrow_upward_rounded,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: colors.divider,
                      ),
                      Expanded(
                        child: _buildWalletMetric(
                          colors,
                          'Kas Bersih',
                          _isBalanceHidden ? null : net,
                          net >= 0 ? colors.green : colors.red,
                          net >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWalletMetric(NectarTheme colors, String label,
      double? amount, Color color, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icon, color: color, size: 10),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.outfit(
                    color: colors.textSub, fontSize: 10, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            amount == null ? '••••' : formatFullRupiah(amount),
            style: GoogleFonts.outfit(
              color: amount == null ? colors.text : color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              fontFeatures: colors.tabularFigures,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildHomeFilterCapsules(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    final filters = [
      {'key': 'all', 'label': isEn ? 'All' : 'Semua'},
      {
        'key': 'category',
        'label': _homeTypeFilter == 'category' && _homeCategoryFilter != null
            ? '📁 $_homeCategoryFilter'
            : (isEn ? '📁 Category' : '📁 Kategori')
      },
      {'key': 'income', 'label': isEn ? 'Income' : 'Pemasukan'},
      {'key': 'expense', 'label': isEn ? 'Expense' : 'Pengeluaran'},
    ];

    return SizedBox(
      height: 36,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filters.length,
        itemBuilder: (ctx, i) {
          final filter = filters[i];
          final isSelected = _homeTypeFilter == filter['key'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                if (filter['key'] == 'category') {
                  _showCategoryPickerSheet(colors);
                } else {
                  setState(() {
                    _homeTypeFilter = filter['key']!;
                    _homeCategoryFilter = null;
                  });
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected ? colors.accent : colors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? colors.accent : colors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      filter['label']!,
                      style: GoogleFonts.outfit(
                        color: isSelected ? Colors.white : colors.textSub,
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                    if (filter['key'] == 'category' && _homeTypeFilter == 'category') ...[
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _homeTypeFilter = 'all';
                            _homeCategoryFilter = null;
                          });
                        },
                        child: Icon(
                          Icons.close_rounded,
                          color: isSelected ? Colors.white : colors.textSub,
                          size: 14,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showPeriodSelectorSheet(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    final periods = [
      {'key': 'daily', 'label': isEn ? 'Daily' : 'Harian', 'desc': isEn ? 'Today' : 'Hari Ini'},
      {'key': 'weekly', 'label': isEn ? 'Weekly' : 'Mingguan', 'desc': isEn ? 'Last 7 Days' : '7 Hari Terakhir'},
      {'key': 'monthly', 'label': isEn ? 'Monthly' : 'Bulanan', 'desc': isEn ? 'This Month' : 'Bulan Ini'},
      {'key': '3months', 'label': isEn ? '3 Months' : '3 Bulan', 'desc': isEn ? 'Last 3 Months' : '3 Bulan Terakhir'},
      {'key': '6months', 'label': isEn ? '6 Months' : '6 Bulan', 'desc': isEn ? 'Last 6 Months' : '6 Bulan Terakhir'},
      {'key': 'custom', 'label': isEn ? 'Custom' : 'Kustom', 'desc': isEn ? 'Show All' : 'Tampilkan Semua'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isEn ? 'Select Period' : 'Pilih Periode',
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: periods.length,
                  itemBuilder: (context, index) {
                    final p = periods[index];
                    final isSelected = _periodType == p['key'];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        p['label']!,
                        style: GoogleFonts.outfit(
                          color: isSelected ? colors.accent : colors.text,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        p['desc']!,
                        style: GoogleFonts.outfit(
                          color: colors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(Icons.check_circle_rounded, color: colors.accent)
                          : null,
                      onTap: () {
                        setState(() {
                          _periodType = p['key']!;
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAccountSelectorSheet(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isEn ? 'Select Account' : 'Pilih Rekening',
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: colors.elevatedCard,
                        child: const Text('💼', style: TextStyle(fontSize: 18)),
                      ),
                      title: Text(
                        isEn ? 'All Accounts' : 'Semua Akun',
                        style: GoogleFonts.outfit(
                          color: _selectedAccountId == 'all' ? colors.accent : colors.text,
                          fontWeight: _selectedAccountId == 'all' ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        formatFullRupiah(_getAccountBalance('all')),
                        style: GoogleFonts.outfit(
                          color: _selectedAccountId == 'all' ? colors.accent.withValues(alpha: 0.8) : colors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      trailing: _selectedAccountId == 'all'
                          ? Icon(Icons.check_circle_rounded, color: colors.accent)
                          : null,
                      onTap: () {
                        setState(() {
                          _selectedAccountId = 'all';
                        });
                        Navigator.pop(ctx);
                      },
                    ),
                    const Divider(),
                    ...userAccounts.map((acc) {
                      final isSelected = _selectedAccountId == acc.id;
                      final bal = _getAccountBalance(acc.id);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: colors.elevatedCard,
                          child: _buildAccountIconHelper(acc, colors: colors, size: 18),
                        ),
                        title: Text(
                          acc.name,
                          style: GoogleFonts.outfit(
                            color: isSelected ? colors.accent : colors.text,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          formatFullRupiah(bal),
                          style: GoogleFonts.outfit(
                            color: isSelected ? colors.accent.withValues(alpha: 0.8) : colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(Icons.check_circle_rounded, color: colors.accent)
                            : null,
                        onTap: () {
                          setState(() {
                            _selectedAccountId = acc.id;
                          });
                          Navigator.pop(ctx);
                        },
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCategoryPickerSheet(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    final categories = _userCategories.map((c) => c['name'] as String).toList();
    String catSearch = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredCats = categories
                .where((c) => c.toLowerCase().contains(catSearch.toLowerCase()))
                .toList();

            return Padding(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Container(
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isEn ? 'Select Category' : 'Pilih Kategori',
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      style: GoogleFonts.outfit(color: colors.text, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: isEn ? 'Search category...' : 'Cari kategori...',
                        hintStyle: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),
                        prefixIcon: Icon(Icons.search, color: colors.textMuted, size: 18),
                        filled: true,
                        fillColor: colors.elevatedCard,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colors.accent),
                        ),
                      ),
                      onChanged: (val) {
                        setModalState(() {
                          catSearch = val;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.3,
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: filteredCats.length,
                        itemBuilder: (context, index) {
                          final cat = filteredCats[index];
                          final isSelected = _homeTypeFilter == 'category' && _homeCategoryFilter == cat;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: SizedBox(
                              width: 24,
                              height: 24,
                              child: Center(
                                child: CategoryIconWidget(
                                  categoryName: cat,
                                  size: 22,
                                  color: isSelected ? colors.accent : null,
                                ),
                              ),
                            ),
                            title: Text(
                              cat,
                              style: GoogleFonts.outfit(
                                color: isSelected ? colors.accent : colors.text,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                            trailing: isSelected
                                ? Icon(Icons.check_circle_rounded, color: colors.accent)
                                : null,
                            onTap: () {
                              setState(() {
                                _homeTypeFilter = 'category';
                                _homeCategoryFilter = cat;
                              });
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchScreen(NectarTheme colors) {
    final List<Transaction> searchResults = transactions.where((t) {
      final q = _homeSearchQuery.toLowerCase();
      if (q.isEmpty) return false;
      return t.description.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q) ||
          _getCategoryLabel(t.category).toLowerCase().contains(q) ||
          t.amount.toString().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: colors.bg,
      appBar: AppBar(
        backgroundColor: colors.bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.text),
          tooltip: 'Tutup Pencarian',
          onPressed: () {
            setState(() {
              _isSearchOpen = false;
              _homeSearchQuery = '';
              _homeSearchController.clear();
            });
          },
        ),
        title: TextField(
          controller: _homeSearchController,
          autofocus: true,
          style: GoogleFonts.outfit(color: colors.text, fontSize: 16),
          decoration: InputDecoration(
            hintText: 'Cari transaksi...',
            hintStyle: GoogleFonts.outfit(color: colors.textMuted, fontSize: 14),
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (_homeSearchQuery.isNotEmpty)
            IconButton(
              icon: Icon(Icons.clear_rounded, color: colors.text),
              tooltip: 'Hapus Pencarian',
              onPressed: () {
                setState(() {
                  _homeSearchQuery = '';
                  _homeSearchController.clear();
                });
              },
            ),
        ],
      ),
      body: searchResults.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off_rounded, size: 48, color: colors.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    _homeSearchQuery.isEmpty ? 'Ketik untuk mencari' : 'Tidak ada hasil ditemukan',
                    style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 14),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: searchResults.length,
              itemBuilder: (context, index) {
                return _buildTxListItem(colors, searchResults[index]);
              },
            ),
    );
  }

  Widget _buildHomeTransactionSection(NectarTheme colors, List<Transaction> txList) {
    final isEn = _appLanguage == 'en';
    if (txList.isEmpty) {
      return _buildEmptyState(colors);
    }

    final Map<String, List<Transaction>> grouped = {};
    for (var tx in txList) {
      final dateStr = tx.date;
      if (!grouped.containsKey(dateStr)) {
        grouped[dateStr] = [];
      }
      grouped[dateStr]!.add(tx);
    }

    final sortedDates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      itemCount: sortedDates.length,
      itemBuilder: (context, dateIdx) {
        final date = sortedDates[dateIdx];
        final txs = grouped[date]!;

        double dailyTotal = 0;
        for (var tx in txs) {
          if (tx.type == 'expense') {
            dailyTotal -= tx.amount;
          } else {
            dailyTotal += tx.amount;
          }
        }

        String headerText = date;
        try {
          final parsed = DateTime.parse(date);
          final today = DateTime.now();
          if (parsed.year == today.year && parsed.month == today.month && parsed.day == today.day) {
            headerText = isEn ? 'Today' : 'Hari Ini';
          } else if (parsed.year == today.year && parsed.month == today.month && parsed.day == today.subtract(const Duration(days: 1)).day) {
            headerText = isEn ? 'Yesterday' : 'Kemarin';
          } else {
            headerText = DateFormat('dd MMMM yyyy', isEn ? 'en_US' : 'id_ID').format(parsed);
          }
        } catch (_) {
          try {
            final parsed = DateTime.parse(date);
            headerText = DateFormat('dd MMMM yyyy').format(parsed);
          } catch (_) {}
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    headerText,
                    style: GoogleFonts.outfit(
                      color: colors.textSub,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    dailyTotal == 0
                        ? 'Rp0'
                        : '${dailyTotal > 0 ? "+" : "−"} ${formatFullRupiah(dailyTotal.abs())}',
                    style: GoogleFonts.outfit(
                      color: dailyTotal > 0 ? colors.green : (dailyTotal < 0 ? colors.red : colors.textMuted),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            ...txs.map((tx) => _buildTxListItem(colors, tx)),
          ],
        );
      },
    );
  }

  String _getTransactionTime(Transaction tx) {
    if (tx.time != null && tx.time!.isNotEmpty) {
      return tx.time!;
    }
    final cleanId = tx.id.replaceAll(RegExp(r'[^\d]'), '');
    if (cleanId.length >= 10) {
      final ms = int.tryParse(cleanId);
      if (ms != null) {
        try {
          final dt = DateTime.fromMillisecondsSinceEpoch(ms);
          return DateFormat('HH:mm').format(dt);
        } catch (_) {}
      }
    }
    return '';
  }

  // ─── Premium Transaction Detail Bottom Sheet ───────────────────────────────
  void _showTransactionDetail(Transaction tx, NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    final isTransfer = tx.type == 'transfer';
    final isExp = tx.type == 'expense';
    Color accentColor;
    String prefix;
    if (isTransfer) {
      accentColor = Colors.blue;
      prefix = '';
    } else if (isExp) {
      accentColor = colors.red;
      prefix = '− ';
    } else {
      accentColor = colors.green;
      prefix = '+ ';
    }
    final String timeStr = _getTransactionTime(tx);
    final String accName = _getAccountName(tx.accountId);
    final String toAccName = _getAccountName(tx.transferToAccountId);
    String formattedDate = tx.date;
    try {
      final dt = DateTime.parse(tx.date);
      final localeStr = isEn ? 'en_US' : 'id_ID';
      formattedDate = DateFormat('EEEE, d MMMM yyyy', localeStr).format(dt);
    } catch (_) {}
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      enableDrag: true,
      builder: (ctx) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        builder: (context, val, child) => Opacity(opacity: val, child: child),
        child: DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          builder: (_, scrollCtrl) => Container(
            decoration: BoxDecoration(
              color: colors.bg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 30, offset: const Offset(0, -4)),
              ],
            ),
            child: Column(
              children: [
                // ── drag handle
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // ── scrollable content
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      // ── HEADER ROW (title + close)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isEn ? 'Transaction Detail' : 'Detail Transaksi',
                              style: GoogleFonts.outfit(
                                color: colors.text,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(ctx),
                            child: Container(
                              width: 34, height: 34,
                              decoration: BoxDecoration(
                                color: colors.elevatedCard,
                                shape: BoxShape.circle,
                                border: Border.all(color: colors.border),
                              ),
                              child: Icon(Icons.close_rounded, color: colors.textSub, size: 18),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      // ── HERO AMOUNT CARD
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              accentColor,
                              accentColor.withOpacity(0.75),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withOpacity(0.35),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // icon + type label
                            Row(
                              children: [
                                Container(
                                  width: 38, height: 38,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Center(
                                    child: CategoryIconWidget(
                                      categoryName: isTransfer ? 'Transfer' : tx.category,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  isTransfer
                                    ? (isEn ? 'Transfer' : 'Transfer')
                                    : (isExp ? (isEn ? 'Expense' : 'Pengeluaran') : (isEn ? 'Income' : 'Pemasukan')),
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            // description
                            Text(
                              isTransfer
                                ? '${_getAccountName(tx.accountId)} ➔ ${_getAccountName(tx.transferToAccountId)}'
                                : (tx.description.isNotEmpty ? tx.description : tx.category),
                              style: GoogleFonts.outfit(
                                color: Colors.white.withOpacity(0.85),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            // big amount
                            Text(
                              '$prefix${formatFullRupiah(tx.amount)}',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      // ── DETAILS CARD
                      Container(
                        decoration: BoxDecoration(
                          color: colors.card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: colors.border.withOpacity(0.6)),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 3)),
                          ],
                        ),
                        child: Column(
                          children: [
                            _txDetailRow(
                              icon: Icons.category_rounded,
                              iconColor: accentColor,
                              label: isEn ? 'Category' : 'Kategori',
                              value: isTransfer ? (isEn ? 'Transfer' : 'Transfer') : tx.category,
                              colors: colors,
                              isFirst: true,
                            ),
                            _txDetailRow(
                              icon: Icons.account_balance_wallet_rounded,
                              iconColor: colors.accent,
                              label: isEn ? 'Account' : 'Akun',
                              value: accName,
                              colors: colors,
                            ),
                            if (isTransfer)
                              _txDetailRow(
                                icon: Icons.arrow_forward_rounded,
                                iconColor: colors.accent,
                                label: isEn ? 'To Account' : 'Ke Akun',
                                value: toAccName,
                                colors: colors,
                              ),
                            _txDetailRow(
                              icon: Icons.calendar_today_rounded,
                              iconColor: colors.amber,
                              label: isEn ? 'Date' : 'Tanggal',
                              value: timeStr.isNotEmpty
                                ? '$formattedDate  •  $timeStr'
                                : formattedDate,
                              colors: colors,
                            ),
                            if (tx.description.isNotEmpty && !isTransfer)
                              _txDetailRow(
                                icon: Icons.notes_rounded,
                                iconColor: colors.textSub,
                                label: isEn ? 'Note' : 'Catatan',
                                value: tx.description,
                                colors: colors,
                              ),
                            if (tx.excludeFromReports)
                              _txDetailRow(
                                icon: Icons.visibility_off_rounded,
                                iconColor: colors.textMuted,
                                label: isEn ? 'Reports' : 'Laporan',
                                value: isEn ? 'Excluded from reports' : 'Dikecualikan dari laporan',
                                colors: colors,
                                isLast: true,
                              ),
                          ],
                        ),
                      ),
                      // ── AI SLANG COMMENT
                      if (tx.slangComment != null && tx.slangComment!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                          decoration: BoxDecoration(
                            color: colors.accent.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: colors.accent.withOpacity(0.2)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('✨', style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  tx.slangComment!,
                                  style: GoogleFonts.outfit(
                                    color: colors.accent,
                                    fontSize: 12.5,
                                    fontStyle: FontStyle.italic,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // ── RECEIPT IMAGE
                      if (tx.receiptUrl != null && tx.receiptUrl!.startsWith('data:')) ...[
                        const SizedBox(height: 14),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: colors.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                                child: Text(
                                  isEn ? 'Receipt' : 'Bukti Transaksi',
                                  style: GoogleFonts.outfit(
                                    color: colors.textSub,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                                child: Image.memory(
                                  base64Decode(tx.receiptUrl!.split(',').last),
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      // ── EDIT + DELETE BUTTONS
                      Row(
                        children: [
                          // Edit button
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: AnimatedPressButton(
                                onTap: () {
                                  Navigator.pop(ctx);
                                  Future.delayed(const Duration(milliseconds: 200), () {
                                    if (mounted) _openEditTransaksiScreen(tx);
                                  });
                                },
                                color: colors.accent,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      isEn ? 'Edit' : 'Edit',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Delete button
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: AnimatedPressButton(
                                onTap: () {
                                  Navigator.pop(ctx);
                                  Future.delayed(const Duration(milliseconds: 200), () {
                                    if (mounted) _confirmDeleteTransaction(tx, colors);
                                  });
                                },
                                color: colors.red,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      isEn ? 'Delete' : 'Hapus',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  // ── single detail row helper
  Widget _txDetailRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required NectarTheme colors,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 19),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.outfit(
                        color: colors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(height: 1, thickness: 1, color: colors.divider, indent: 16, endIndent: 16),
      ],
    );
  }
  // Shared transaction list item used in Home & Ledger
  Widget _buildTxListItem(NectarTheme colors, Transaction tx) {
    final isTransfer = tx.type == 'transfer';
    final isExp = tx.type == 'expense';
    Color color;
    String prefix = '';
    if (isTransfer) {
      if (_selectedAccountId == tx.accountId) {
        color = colors.red;
        prefix = '− ';
      } else if (_selectedAccountId == tx.transferToAccountId) {
        color = colors.green;
        prefix = '+ ';
      } else {
        color = Colors.blue;
        prefix = '';
      }
    } else {
      color = isExp ? colors.red : colors.green;
      prefix = isExp ? '− ' : '+ ';
    }
    final String titleText = isTransfer
        ? '${_getAccountName(tx.accountId)} ➔ ${_getAccountName(tx.transferToAccountId)}'
        : tx.description;
    final String timeStr = _getTransactionTime(tx);
    final String timePart = timeStr.isNotEmpty ? '  •  $timeStr' : '';
    final String accName = _getAccountName(tx.accountId);
    final String accPart = (accName.isNotEmpty && accName != 'Unknown') ? '  •  $accName' : '';
    final String subtitleText = isTransfer
        ? '${tx.date}$timePart  •  ${tx.description.isNotEmpty ? tx.description : "Transfer"}$accPart'
        : '${tx.date}$timePart  •  ${tx.category}$accPart';
    return AnimatedPressCard(
      onTap: () => _showTransactionDetail(tx, colors),
      colors: colors,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: CategoryIconWidget(
                categoryName: isTransfer ? 'Transfer' : tx.category,
                size: 20,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    style: GoogleFonts.outfit(
                      color: colors.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitleText,
                    style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$prefix${formatFullRupiah(tx.amount)}',
                  style: GoogleFonts.outfit(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Icon(Icons.chevron_right_rounded, color: colors.textMuted, size: 16),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(NectarTheme colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.card,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.receipt_long_outlined,
                color: colors.textMuted, size: 36),
          ),
          const SizedBox(height: 14),
          Text('No transactions found',
              style: GoogleFonts.outfit(
                  color: colors.textSub, fontSize: 15)),
          const SizedBox(height: 6),
          Text('Tap + to record one',
              style: GoogleFonts.outfit(
                  color: colors.textMuted, fontSize: 12)),
        ],
      ),
    );
  }

  // ==========================================
  // AI INSIGHTS MODAL SHEET
  // ==========================================

  void _showAIInsightsSheet(NectarTheme colors) {
    final Map<String, double> breakdown = {
      'Food': 0,
      'Fashion': 0,
      'Entertainment': 0,
      'Transport': 0,
      'Tech': 0,
      'Shopping': 0,
      'Others': 0,
    };
    double totalExp = 0;
    for (var t in transactions.where((t) => t.type == 'expense')) {
      totalExp += t.amount;
      if (breakdown.containsKey(t.category)) {
        breakdown[t.category] =
            breakdown[t.category]! + t.amount;
      } else {
        breakdown['Others'] = breakdown['Others']! + t.amount;
      }
    }

    final savingsPct =
        math.min((currentSavings / savingsTarget) * 100, 100.0);

    final dates = List.generate(5, (index) {
      final d = DateTime.now().subtract(Duration(days: 4 - index));
      return DateFormat('yyyy-MM-dd').format(d);
    });
    final dayLabels = List.generate(5, (index) {
      final d = DateTime.now().subtract(Duration(days: 4 - index));
      return DateFormat('E').format(d);
    });
    final List<double> dailySpends = dates.map((d) {
      return transactions
          .where((t) => t.date == d && t.type == 'expense')
          .fold(0.0, (s, t) => s + t.amount);
    }).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(builder: (context, setSheetState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.82,
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(2)),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AI Insights',
                                style: GoogleFonts.outfit(
                                  color: colors.text,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Spending analysis & coach',
                                style: GoogleFonts.outfit(
                                    color: colors.textMuted,
                                    fontSize: 13),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(ctx),
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: colors.elevatedCard,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.close,
                                  color: colors.textMuted,
                                  size: 16),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // Savings progress
                      _buildInsightSectionHeader(
                          colors, 'Savings Progress', Icons.savings_outlined),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.elevatedCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  formatFullRupiah(currentSavings),
                                  style: GoogleFonts.outfit(
                                    color: colors.accent,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${savingsPct.toInt()}% of ${formatFullRupiah(savingsTarget)}',
                                  style: GoogleFonts.outfit(
                                      color: colors.textMuted,
                                      fontSize: 11),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: savingsPct / 100,
                                backgroundColor:
                                    colors.border,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(
                                        colors.accent),
                                minHeight: 8,
                              ),
                            ),
                            if (savingsNote.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                '✨ "$savingsNote"',
                                style: GoogleFonts.outfit(
                                  color: colors.textSub,
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Spending breakdown
                      if (totalExp > 0) ...[
                        _buildInsightSectionHeader(colors,
                            'Spending Breakdown', Icons.donut_large_outlined),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colors.elevatedCard,
                            borderRadius:
                                BorderRadius.circular(16),
                            border:
                                Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 100,
                                height: 100,
                                child: CustomPaint(
                                  painter: DonutChartPainter(
                                    data: breakdown,
                                    total: totalExp,
                                    colors: colors,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  children: breakdown.entries
                                      .where((e) => e.value > 0)
                                      .map((e) {
                                    final pct =
                                        (e.value / totalExp) *
                                            100;
                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(
                                              bottom: 6),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment
                                                .spaceBetween,
                                        children: [
                                          Row(children: [
                                            SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: Center(
                                                child: CategoryIconWidget(
                                                  categoryName: e.key,
                                                  size: 12,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(
                                                width: 5),
                                            Text(
                                              e.key,
                                              style: GoogleFonts
                                                  .outfit(
                                                color: colors
                                                    .textSub,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ]),
                                          Text(
                                            '${pct.toStringAsFixed(0)}%',
                                            style:
                                                GoogleFonts.outfit(
                                              color: colors
                                                  .textMuted,
                                              fontSize: 11,
                                              fontWeight:
                                                  FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // 5-Day trend
                        _buildInsightSectionHeader(colors,
                            '5-Day Spending Trend', Icons.trending_up_rounded),
                        const SizedBox(height: 10),
                        Container(
                          height: 160,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.elevatedCard,
                            borderRadius:
                                BorderRadius.circular(16),
                            border:
                                Border.all(color: colors.border),
                          ),
                          child: CustomPaint(
                            size: const Size(double.infinity,
                                136),
                            painter: SpendingTrendPainter(
                              dailySpends: dailySpends,
                              dailyLimit: dailyLimit,
                              dayLabels: dayLabels,
                              colors: colors,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                      ],

                      // AI Critique
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          _buildInsightSectionHeader(colors,
                              'AI Coach', Icons.psychology_outlined),
                          GestureDetector(
                            onTap: () {
                              _fetchAICritique(force: true);
                              setSheetState(() {});
                            },
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5),
                              decoration: BoxDecoration(
                                color: colors.accent
                                    .withValues(alpha: 0.1),
                                borderRadius:
                                    BorderRadius.circular(10),
                              ),
                              child: Row(children: [
                                Icon(Icons.refresh_rounded,
                                    color: colors.accent,
                                    size: 13),
                                const SizedBox(width: 4),
                                Text('Refresh',
                                    style: GoogleFonts.outfit(
                                        color: colors.accent,
                                        fontSize: 11)),
                              ]),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (isLoadingCritique)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: CircularProgressIndicator(
                                color: colors.accent,
                                strokeWidth: 2),
                          ),
                        )
                      else if (critiqueError != null)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colors.red.withValues(alpha: 0.07),
                            borderRadius:
                                BorderRadius.circular(12),
                            border: Border.all(
                                color:
                                    colors.red.withValues(alpha: 0.2)),
                          ),
                          child: Text(critiqueError!,
                              style: GoogleFonts.outfit(
                                  color: colors.red,
                                  fontSize: 12)),
                        )
                      else if (cachedCritiques.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: colors.elevatedCard,
                            borderRadius:
                                BorderRadius.circular(14),
                            border:
                                Border.all(color: colors.border),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.psychology_outlined,
                                  color: colors.textMuted,
                                  size: 36),
                              const SizedBox(height: 10),
                              Text('No insights yet',
                                  style: GoogleFonts.outfit(
                                      color: colors.textSub,
                                      fontSize: 14)),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: colors.accent,
                                  foregroundColor: Colors.white,
                                  shape:
                                      RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(
                                            10),
                                  ),
                                ),
                                onPressed: () {
                                  _fetchAICritique(force: true);
                                  setSheetState(() {});
                                },
                                child: Text('Generate Insights',
                                    style: GoogleFonts.outfit(
                                        fontWeight:
                                            FontWeight.w600)),
                              ),
                            ],
                          ),
                        )
                      else
                        ...cachedCritiques
                            .asMap()
                            .entries
                            .map((entry) {
                          return Container(
                            margin:
                                const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.elevatedCard,
                              borderRadius:
                                  BorderRadius.circular(14),
                              border: Border.all(
                                  color: colors.border),
                            ),
                            child: Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: colors.accent
                                        .withValues(alpha: 0.15),
                                    borderRadius:
                                        BorderRadius.circular(7),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${entry.key + 1}',
                                    style: GoogleFonts.outfit(
                                      color: colors.accent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    entry.value,
                                    style: GoogleFonts.outfit(
                                      color: colors.textSub,
                                      fontSize: 13,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Widget _buildInsightSectionHeader(
      NectarTheme colors, String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: colors.accent, size: 16),
        const SizedBox(width: 7),
        Text(
          title,
          style: GoogleFonts.outfit(
            color: colors.textSub,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  void _showChatSheet(NectarTheme colors) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) {
          return StatefulBuilder(
            builder: (context, setSheetState) {
              _chatSheetStateSetter = () {
                if (ctx.mounted) {
                  setSheetState(() {});
                }
              };
              return Scaffold(
                backgroundColor: colors.bg,
                appBar: AppBar(
                  backgroundColor: colors.card.withValues(alpha: 0.85),
                  flexibleSpace: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(color: Colors.transparent),
                    ),
                  ),
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'FIN-PAL AI',
                          style: GoogleFonts.outfit(
                            color: colors.accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'AI Finance Companion',
                        style: GoogleFonts.outfit(
                          color: colors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  leading: IconButton(
                    icon: Icon(Icons.arrow_back, color: colors.textSub),
                    tooltip: 'Kembali',
                    onPressed: () => Navigator.pop(ctx),
                  ),
                  elevation: 0,
                  actions: [
                    IconButton(
                      icon: Icon(Icons.delete_sweep_outlined, color: colors.textSub, size: 20),
                      tooltip: 'Clear Chat',
                      onPressed: () {
                        _clearChat();
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
                body: SafeArea(child: _buildChatRoom(colors)),
              );
            },
          );
        },
      ),
    ).then((_) {
      _chatSheetStateSetter = null;
    });
  }

  // ==========================================
  // ROOM 2: LAPORAN (REPORTS)
  // ==========================================

  String _formatLaporanPeriodLabel() {
    switch (_laporanPeriodType) {
      case 'daily':
        return DateFormat('d MMMM yyyy', 'id_ID').format(_laporanBaseDate);
      case 'weekly':
        final start = _laporanBaseDate.subtract(const Duration(days: 6));
        return '${DateFormat('d MMM', 'id_ID').format(start)} - ${DateFormat('d MMM yyyy', 'id_ID').format(_laporanBaseDate)}';
      case 'monthly':
        return DateFormat('MMMM yyyy', 'id_ID').format(_laporanBaseDate);
      case '3months':
        final start = DateTime(_laporanBaseDate.year, _laporanBaseDate.month - 2, 1);
        return '${DateFormat('MMM', 'id_ID').format(start)} - ${DateFormat('MMM yyyy', 'id_ID').format(_laporanBaseDate)}';
      case '6months':
        final start = DateTime(_laporanBaseDate.year, _laporanBaseDate.month - 5, 1);
        return '${DateFormat('MMM', 'id_ID').format(start)} - ${DateFormat('MMM yyyy', 'id_ID').format(_laporanBaseDate)}';
      case 'custom':
      default:
        return 'Semua Periode';
    }
  }

  void _navigateLaporanPeriod(int direction) {
    setState(() {
      switch (_laporanPeriodType) {
        case 'daily':
          _laporanBaseDate = _laporanBaseDate.add(Duration(days: direction));
          break;
        case 'weekly':
          _laporanBaseDate = _laporanBaseDate.add(Duration(days: direction * 7));
          break;
        case 'monthly':
          _laporanBaseDate = DateTime(_laporanBaseDate.year, _laporanBaseDate.month + direction, 15);
          break;
        case '3months':
          _laporanBaseDate = DateTime(_laporanBaseDate.year, _laporanBaseDate.month + (direction * 3), 15);
          break;
        case '6months':
          _laporanBaseDate = DateTime(_laporanBaseDate.year, _laporanBaseDate.month + (direction * 6), 15);
          break;
        case 'custom':
        default:
          break;
      }
    });
  }

  double _getPreviousPeriodTotal(String type) {
    DateTime prevBaseDate = _laporanBaseDate;
    switch (_laporanPeriodType) {
      case 'daily':
        prevBaseDate = _laporanBaseDate.subtract(const Duration(days: 1));
        break;
      case 'weekly':
        prevBaseDate = _laporanBaseDate.subtract(const Duration(days: 7));
        break;
      case 'monthly':
        prevBaseDate = DateTime(_laporanBaseDate.year, _laporanBaseDate.month - 1, 15);
        break;
      case '3months':
        prevBaseDate = DateTime(_laporanBaseDate.year, _laporanBaseDate.month - 3, 15);
        break;
      case '6months':
        prevBaseDate = DateTime(_laporanBaseDate.year, _laporanBaseDate.month - 6, 15);
        break;
      case 'custom':
      default:
        return 0.0;
    }

    final prevTxs = transactions.where((t) {
      if (t.type != type) return false;
      if (_selectedLaporanAccountId != 'all' &&
          _getTxAccountId(t) != _selectedLaporanAccountId &&
          !(t.type == 'transfer' && t.transferToAccountId == _selectedLaporanAccountId)) {
        return false;
      }
      if (_transferDikecualikan && t.category.toLowerCase() == 'transfer') {
        return false;
      }
      try {
        final txDate = DateTime.parse(t.date);
        switch (_laporanPeriodType) {
          case 'daily':
            return txDate.year == prevBaseDate.year &&
                txDate.month == prevBaseDate.month &&
                txDate.day == prevBaseDate.day;
          case 'weekly':
            final diff = prevBaseDate.difference(txDate).inDays;
            return diff >= 0 && diff < 7;
          case 'monthly':
            return txDate.year == prevBaseDate.year && txDate.month == prevBaseDate.month;
          case '3months':
            final monthDiff = (prevBaseDate.year - txDate.year) * 12 + (prevBaseDate.month - txDate.month);
            return monthDiff >= 0 && monthDiff < 3;
          case '6months':
            final monthDiff = (prevBaseDate.year - txDate.year) * 12 + (prevBaseDate.month - txDate.month);
            return monthDiff >= 0 && monthDiff < 6;
          default:
            return true;
        }
      } catch (_) {
        return false;
      }
    }).toList();

    return prevTxs.fold(0.0, (sum, t) => sum + t.amount);
  }

  List<double> _getWeeklyValues(String type) {
    final List<double> weeklyTotals = [0.0, 0.0, 0.0, 0.0, 0.0];

    // Filter transactions by type, account, and transfer toggle
    List<Transaction> txs = transactions.where((t) => t.type == type).toList();
    if (_selectedLaporanAccountId != 'all') {
      txs = txs.where((t) =>
          _getTxAccountId(t) == _selectedLaporanAccountId ||
          (t.type == 'transfer' && t.transferToAccountId == _selectedLaporanAccountId)).toList();
    }
    if (_transferDikecualikan) {
      txs = txs.where((t) => t.category.toLowerCase() != 'transfer').toList();
    }

    if (_laporanPeriodType == 'daily' || _laporanPeriodType == 'weekly') {
      // Show last 5 days ending on _laporanBaseDate
      for (var i = 0; i < 5; i++) {
        final targetDate = _laporanBaseDate.subtract(Duration(days: 4 - i));
        final targetStr = DateFormat('yyyy-MM-dd').format(targetDate);
        double sum = 0.0;
        for (var tx in txs) {
          if (tx.date.startsWith(targetStr)) {
            sum += tx.amount;
          }
        }
        weeklyTotals[i] = sum;
      }
    } else if (_laporanPeriodType == 'monthly') {
      final yearStr = _laporanBaseDate.year.toString();
      final monthStr = _laporanBaseDate.month.toString().padLeft(2, '0');
      final prefix = '$yearStr-$monthStr';

      for (var tx in txs) {
        if (!tx.date.startsWith(prefix)) continue;
        try {
          final dateObj = DateTime.parse(tx.date);
          final day = dateObj.day;
          if (day >= 1 && day <= 7) {
            weeklyTotals[0] += tx.amount;
          } else if (day >= 8 && day <= 14) {
            weeklyTotals[1] += tx.amount;
          } else if (day >= 15 && day <= 21) {
            weeklyTotals[2] += tx.amount;
          } else if (day >= 22 && day <= 28) {
            weeklyTotals[3] += tx.amount;
          } else {
            weeklyTotals[4] += tx.amount;
          }
        } catch (_) {}
      }
    } else if (_laporanPeriodType == '3months' || _laporanPeriodType == '6months') {
      final totalMonths = _laporanPeriodType == '3months' ? 3 : 6;
      final start = DateTime(_laporanBaseDate.year, _laporanBaseDate.month - totalMonths + 1, 1);
      final end = DateTime(_laporanBaseDate.year, _laporanBaseDate.month + 1, 0, 23, 59, 59);
      final startMs = start.millisecondsSinceEpoch;
      final endMs = end.millisecondsSinceEpoch;
      final range = endMs - startMs;

      for (var tx in txs) {
        try {
          final dateObj = DateTime.parse(tx.date);
          final txMs = dateObj.millisecondsSinceEpoch;
          if (txMs >= startMs && txMs <= endMs) {
            int bucket = (((txMs - startMs) / range) * 5).floor().clamp(0, 4);
            weeklyTotals[bucket] += tx.amount;
          }
        } catch (_) {}
      }
    } else {
      final start = _laporanBaseDate.subtract(const Duration(days: 29));
      final end = _laporanBaseDate;
      final startMs = start.millisecondsSinceEpoch;
      final endMs = end.millisecondsSinceEpoch;
      final range = endMs - startMs;

      for (var tx in txs) {
        try {
          final dateObj = DateTime.parse(tx.date);
          final txMs = dateObj.millisecondsSinceEpoch;
          if (txMs >= startMs && txMs <= endMs) {
            int bucket = (((txMs - startMs) / range) * 5).floor().clamp(0, 4);
            weeklyTotals[bucket] += tx.amount;
          }
        } catch (_) {}
      }
    }

    return weeklyTotals;
  }

  Widget _buildLaporanTabButton(NectarTheme colors, String tab, String label, IconData icon) {
    final isSelected = _laporanActiveTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _laporanActiveTab = tab;
            if (tab == 'pengeluaran') {
              _laporanChartToggle = 'expense';
            } else if (tab == 'pemasukan') {
              _laporanChartToggle = 'income';
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? colors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : colors.textMuted,
                size: 13,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.outfit(
                  color: isSelected ? Colors.white : colors.textSub,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Show month year picker for Laporan
  void _showLaporanPeriodSelector(NectarTheme colors) {
    final periods = [
      {'key': 'daily', 'label': 'Harian', 'desc': 'Hari ini / pilih tanggal'},
      {'key': 'weekly', 'label': 'Mingguan', 'desc': '7 hari terakhir'},
      {'key': 'monthly', 'label': 'Bulanan', 'desc': 'Bulan terpilih'},
      {'key': '3months', 'label': '3 Bulan', 'desc': '3 bulan terakhir'},
      {'key': '6months', 'label': '6 Bulan', 'desc': '6 bulan terakhir'},
      {'key': 'custom', 'label': 'Kustom', 'desc': 'Tampilkan semua'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Pilih Periode Laporan',
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: periods.length,
                  itemBuilder: (context, index) {
                    final p = periods[index];
                    final isSelected = _laporanPeriodType == p['key'];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        p['label']!,
                        style: GoogleFonts.outfit(
                          color: isSelected ? colors.accent : colors.text,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        p['desc']!,
                        style: GoogleFonts.outfit(
                          color: colors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(Icons.check_circle_rounded, color: colors.accent)
                          : null,
                      onTap: () {
                        setState(() {
                          _laporanPeriodType = p['key']!;
                          _laporanBaseDate = DateTime(2026, 5, 21);
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Show export format selector
  void _showExportFormatSelector(NectarTheme colors) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Ekspor Laporan',
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Pilih format file laporan untuk diunduh',
                style: GoogleFonts.outfit(
                  color: colors.textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.picture_as_pdf_rounded, color: colors.red, size: 22),
                ),
                title: Text(
                  'Ekspor PDF',
                  style: GoogleFonts.outfit(
                    color: colors.text,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  'Simpan laporan dalam format dokumen PDF',
                  style: GoogleFonts.outfit(
                    color: colors.textMuted,
                    fontSize: 11,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _exportLaporanPdf(colors);
                },
              ),
              const Divider(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.table_chart_rounded, color: colors.green, size: 22),
                ),
                title: Text(
                  'Ekspor CSV',
                  style: GoogleFonts.outfit(
                    color: colors.text,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  'Simpan laporan dalam format data spreadsheet CSV',
                  style: GoogleFonts.outfit(
                    color: colors.textMuted,
                    fontSize: 11,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _exportLaporanCsv(colors);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  // ── Show account selector for Laporan
  void _showLaporanAccountSelector(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isEn ? 'Filter Report by Account' : 'Filter Laporan per Rekening',
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _buildLaporanAccItem(ctx, colors, 'all', const Text('💼', style: TextStyle(fontSize: 18)), 'Semua Akun'),
                    const Divider(),
                    ...userAccounts.map((acc) =>
                      _buildLaporanAccItem(ctx, colors, acc.id, _buildAccountIconHelper(acc, colors: colors, size: 18), acc.name)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLaporanAccItem(BuildContext ctx, NectarTheme colors, String id, Widget leadingIcon, String name) {
    final isSelected = _selectedLaporanAccountId == id;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: isSelected ? colors.accent.withValues(alpha: 0.15) : colors.elevatedCard,
        child: leadingIcon,
      ),
      title: Text(
        name,
        style: GoogleFonts.outfit(
          color: isSelected ? colors.accent : colors.text,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
        ),
      ),
      trailing: isSelected ? Icon(Icons.check_circle_rounded, color: colors.accent) : null,
      onTap: () {
        setState(() => _selectedLaporanAccountId = id);
        Navigator.pop(ctx);
      },
    );
  }

  List<Transaction> _getFilteredLaporanTransactions() {
    return transactions.where((t) {
      if (_selectedLaporanAccountId != 'all' &&
          _getTxAccountId(t) != _selectedLaporanAccountId &&
          !(t.type == 'transfer' && t.transferToAccountId == _selectedLaporanAccountId)) {
        return false;
      }
      if (_transferDikecualikan && t.category.toLowerCase() == 'transfer') {
        return false;
      }
      try {
        final txDate = DateTime.parse(t.date);
        switch (_laporanPeriodType) {
          case 'daily':
            return txDate.year == _laporanBaseDate.year &&
                txDate.month == _laporanBaseDate.month &&
                txDate.day == _laporanBaseDate.day;
          case 'weekly':
            final diff = _laporanBaseDate.difference(txDate).inDays;
            return diff >= 0 && diff < 7;
          case 'monthly':
            return txDate.year == _laporanBaseDate.year && txDate.month == _laporanBaseDate.month;
          case '3months':
            final monthDiff = (_laporanBaseDate.year - txDate.year) * 12 + (_laporanBaseDate.month - txDate.month);
            return monthDiff >= 0 && monthDiff < 3;
          case '6months':
            final monthDiff = (_laporanBaseDate.year - txDate.year) * 12 + (_laporanBaseDate.month - txDate.month);
            return monthDiff >= 0 && monthDiff < 6;
          case 'custom':
          default:
            return true;
        }
      } catch (_) {
        return true;
      }
    }).toList();
  }

  String _formatPeriodFileName() {
    return _formatLaporanPeriodLabel().replaceAll(' ', '_').replaceAll(',', '').toLowerCase();
  }

  String _getAccountName(String? accountId) {
    if (accountId == null) return 'Dana Pribadi';
    try {
      final acc = userAccounts.firstWhere((a) => a.id == accountId);
      return acc.name;
    } catch (_) {
      return 'Dana Pribadi';
    }
  }

  void _exportLaporanPdf(NectarTheme colors) {
    final txs = _getFilteredLaporanTransactions();
    if (txs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          '❌ Tidak ada data untuk diekspor!',
          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ));
      return;
    }

    final double totalIncome = txs
        .where((t) => t.type == 'income')
        .fold(0.0, (sum, t) => sum + t.amount);

    final double totalExpense = txs
        .where((t) => t.type == 'expense')
        .fold(0.0, (sum, t) => sum + t.amount);

    final double netFlow = totalIncome - totalExpense;

    final htmlBuffer = StringBuffer();
    htmlBuffer.write("""

<!DOCTYPE html>

<html>

<head>

  <meta charset="utf-8">

  <title>Laporan Keuangan FinPal</title>

  <style>

    body {

      font-family: 'Helvetica Neue', Helvetica, Arial, sans-serif;

      color: #333;

      margin: 40px;

      padding: 0;

    }

    .header {

      text-align: center;

      margin-bottom: 30px;

    }

    .header h1 {

      margin: 0;

      color: #6C63FF;

      font-size: 28px;

      font-weight: 700;

    }

    .header p {

      margin: 5px 0 0 0;

      color: #666;

      font-size: 14px;

    }

    .summary-box {

      display: flex;

      justify-content: space-between;

      margin-bottom: 30px;

      gap: 15px;

    }

    .summary-card {

      flex: 1;

      background: #F8FAFC;

      border: 1px solid #E2E8F0;

      border-radius: 12px;

      padding: 15px;

      text-align: center;

    }

    .summary-card.income {

      border-left: 5px solid #00D68F;

    }

    .summary-card.expense {

      border-left: 5px solid #FF4757;

    }

    .summary-card.net {

      border-left: 5px solid #6C63FF;

    }

    .summary-card .title {

      font-size: 11px;

      color: #64748B;

      text-transform: uppercase;

      margin-bottom: 5px;

      font-weight: bold;

    }

    .summary-card .value {

      font-size: 18px;

      font-weight: 800;

      color: #1E293B;

    }

    table {

      width: 100%;

      border-collapse: collapse;

      margin-top: 20px;

    }

    th, td {

      padding: 12px 15px;

      text-align: left;

      border-bottom: 1px solid #E2E8F0;

    }

    th {

      background-color: #F1F5F9;

      color: #475569;

      font-size: 12px;

      text-transform: uppercase;

    }

    td {

      font-size: 13px;

    }

    .type-income {

      color: #00D68F;

      font-weight: bold;

    }

    .type-expense {

      color: #FF4757;

      font-weight: bold;

    }

    @media print {

      body {

        margin: 20px;

      }

      .summary-card {

        background: #fff !important;

        print-color-adjust: exact;

      }

    }

  </style>

</head>

<body>

  <div class="header">

    <h1>FinPal Wallet Statement</h1>

    <p>Periode Laporan: ${_formatLaporanPeriodLabel()}</p>

  </div>

  

  <div class="summary-box">

    <div class="summary-card income">

      <div class="title">Total Pemasukan</div>

      <div class="value">${formatFullRupiah(totalIncome)}</div>

    </div>

    <div class="summary-card expense">

      <div class="title">Total Pengeluaran</div>

      <div class="value">${formatFullRupiah(totalExpense)}</div>

    </div>

    <div class="summary-card net">

      <div class="title">Arus Kas Bersih</div>

      <div class="value" style="color: ${netFlow >= 0 ? '#00D68F' : '#FF4757'}">${formatFullRupiah(netFlow)}</div>

    </div>

  </div>



  <table>

    <thead>

      <tr>

        <th>Tanggal</th>

        <th>Kategori</th>

        <th>Tipe</th>

        <th>Deskripsi</th>

        <th>Sumber Dana</th>

        <th>Jumlah</th>

      </tr>

    </thead>

    <tbody>

""");

    for (final tx in txs) {
      final accName = _getAccountName(tx.accountId);
      final formattedAmount = formatFullRupiah(tx.amount);
      final isExpense = tx.type == 'expense';
      final typeText = isExpense ? 'Pengeluaran' : 'Pemasukan';
      final typeClass = isExpense ? 'type-expense' : 'type-income';

      htmlBuffer.write("""

      <tr>

        <td>${tx.date}</td>

        <td>${getCategoryEmoji(tx.category)} ${tx.category}</td>

        <td class="$typeClass">$typeText</td>

        <td>${tx.description.isEmpty ? '-' : tx.description}</td>

        <td>$accName</td>

        <td class="$typeClass">${isExpense ? '-' : '+'}$formattedAmount</td>

      </tr>

""");
    }

    htmlBuffer.write("""

    </tbody>

  </table>

</body>

</html>

""");

    if (kIsWeb) {
      try {
        final content = htmlBuffer.toString();
        final base64Content = base64Encode(utf8.encode(content));

        js.context.callMethod('eval', ["""

          (function() {

            var html = decodeURIComponent(escape(atob('$base64Content')));

            var win = window.open('', '_blank');

            win.document.write(html);

            win.document.close();

            win.focus();

            setTimeout(function() {

              win.print();

            }, 500);

          })();

        """]);

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: colors.accent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            '📄 Window cetak PDF terbuka! Pilih "Simpan sebagai PDF".',
            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            '❌ Gagal mencetak PDF: $e',
            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: colors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          '📱 Ekspor PDF hanya didukung di versi Web.',
          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ));
    }
  }

  void _exportLaporanCsv(NectarTheme colors) {
    final txs = _getFilteredLaporanTransactions();
    if (txs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          '❌ Tidak ada data untuk diekspor!',
          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ));
      return;
    }

    final csvBuffer = StringBuffer();
    csvBuffer.writeln('Tanggal,Kategori,Tipe,Jumlah,Deskripsi,Sumber Dana');

    for (final tx in txs) {
      final accName = _getAccountName(tx.accountId);
      final formattedAmount = tx.amount.toStringAsFixed(0);
      final formattedDate = tx.date;
      final typeLabel = tx.type == 'income' ? 'Pemasukan' : 'Pengeluaran';

      var desc = tx.description;
      if (desc.contains(',') || desc.contains('"') || desc.contains('\n')) {
        desc = '"${desc.replaceAll('"', '""')}"';
      }

      csvBuffer.writeln('$formattedDate,${tx.category},$typeLabel,$formattedAmount,$desc,$accName');
    }

    if (kIsWeb) {
      try {
        final content = csvBuffer.toString();
        final base64Content = base64Encode(utf8.encode(content));
        final fileName = 'laporan_transaksi_${_formatPeriodFileName()}.csv';

        js.context.callMethod('eval', ["""

          (function() {

            var base64 = '$base64Content';

            var bin = atob(base64);

            var bytes = new Uint8Array(bin.length);

            for (var i = 0; i < bin.length; i++) {

              bytes[i] = bin.charCodeAt(i);

            }

            var blob = new Blob([bytes], {type: 'text/csv;charset=utf-8;'});

            var url = window.URL.createObjectURL(blob);

            var a = document.createElement('a');

            a.href = url;

            a.download = '$fileName';

            document.body.appendChild(a);

            a.click();

            document.body.removeChild(a);

            window.URL.revokeObjectURL(url);

          })();

        """]);

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            '📊 Ekspor CSV berhasil! File terunduh.',
            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            '❌ Gagal mengekspor CSV: $e',
            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: colors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          '📱 Ekspor CSV hanya didukung di versi Web.',
          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ));
    }
  }

  Widget _buildLaporanRoom(NectarTheme colors) {
    // Filter transactions by selected account and period
    final filteredTxs = _getFilteredLaporanTransactions();

    final monthlyIncome = filteredTxs
        .where((t) => t.type == 'income')
        .fold(0.0, (sum, t) => sum + t.amount);

    final monthlyExpense = filteredTxs
        .where((t) => t.type == 'expense')
        .fold(0.0, (sum, t) => sum + t.amount);

    final double netCashFlow = monthlyIncome - monthlyExpense;
    final double savingsRatio = monthlyIncome > 0 ? netCashFlow / monthlyIncome : 0.0;
    final double ratioPct = savingsRatio * 100;

    int daysCount = 30;
    if (_laporanPeriodType == 'daily') {
      daysCount = 1;
    } else if (_laporanPeriodType == 'weekly') {
      daysCount = 7;
    } else if (_laporanPeriodType == 'monthly') {
      daysCount = DateTime(_laporanBaseDate.year, _laporanBaseDate.month + 1, 0).day;
    } else if (_laporanPeriodType == '3months') {
      daysCount = 90;
    } else if (_laporanPeriodType == '6months') {
      daysCount = 180;
    } else {
      daysCount = 30;
    }
    final dailyAvgExpense = monthlyExpense / daysCount;

    final expenseTxs = filteredTxs.where((t) => t.type == 'expense').toList();
    final Map<String, double> catSumExpense = {};
    for (var tx in expenseTxs) {
      catSumExpense[tx.category] = (catSumExpense[tx.category] ?? 0.0) + tx.amount;
    }
    final sortedExpenseCats = catSumExpense.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final topCategory = sortedExpenseCats.isNotEmpty ? sortedExpenseCats.first : null;

    final healthReport = FinancialHealthCalculator.computeHealthScore(
      transactions: filteredTxs,
      budgets: budgets,
      hutangPiutang: _hutangPiutangList,
      totalAssets: _getAccountBalance('all'),
      currentSavings: currentSavings,
    );

    final isEn = _appLanguage == 'en';
    String healthStatus = isEn ? healthReport.statusEn : healthReport.statusId;
    String healthEmoji = healthReport.emoji;
    String healthAdvice = isEn ? healthReport.adviceEn : healthReport.adviceId;
    Color healthColorA = const Color(0xFFFF8C00);
    Color healthColorB = const Color(0xFFFF4757);

    if (!healthReport.hasActivity) {
      healthColorA = colors.accent;
      healthColorB = colors.accentLight;
    } else if (healthReport.score >= 65) {
      healthColorA = const Color(0xFF00C9A7);
      healthColorB = const Color(0xFF00D68F);
    } else if (healthReport.score >= 45) {
      healthColorA = const Color(0xFFF97316);
      healthColorB = const Color(0xFFFBBF24);
    } else {
      healthColorA = const Color(0xFFFF4757);
      healthColorB = const Color(0xFFFF6B81);
    }

    final weeklyExpense = _getWeeklyValues('expense');
    final weeklyIncome = _getWeeklyValues('income');
    final weeklyValues = _laporanChartToggle == 'expense' ? weeklyExpense : weeklyIncome;

    final tabType = _laporanActiveTab == 'pemasukan' ? 'income' : 'expense';
    final tabTxs = filteredTxs.where((t) => t.type == tabType).toList();
    final double tabTotal = tabTxs.fold(0.0, (s, t) => s + t.amount);
    final Map<String, double> tabCatSum = {};
    for (var tx in tabTxs) {
      tabCatSum[tx.category] = (tabCatSum[tx.category] ?? 0.0) + tx.amount;
    }
    final sortedCats = tabCatSum.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final catColors = [
      colors.accent,
      colors.green,
      colors.amber,
      colors.red,
      colors.orange,
      colors.accentLight,
    ];

    List<String> xLabels = ['W1', 'W2', 'W3', 'W4', 'W5'];
    if (_laporanPeriodType == 'daily' || _laporanPeriodType == 'weekly') {
      xLabels = List.generate(5, (i) {
        final d = _laporanBaseDate.subtract(Duration(days: 4 - i));
        return DateFormat('d/M').format(d);
      });
    } else if (_laporanPeriodType == 'monthly') {
      xLabels = ['W1', 'W2', 'W3', 'W4', 'W5'];
    } else if (_laporanPeriodType == '3months' || _laporanPeriodType == '6months') {
      xLabels = ['P1', 'P2', 'P3', 'P4', 'P5'];
    } else {
      xLabels = ['P1', 'P2', 'P3', 'P4', 'P5'];
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => _navigateLaporanPeriod(-1),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.border),
                  ),
                  child: Icon(Icons.chevron_left_rounded, color: colors.textSub, size: 20),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => _showLaporanPeriodSelector(colors),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.accent.withValues(alpha: 0.08), colors.accentLight.withValues(alpha: 0.04)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.accent.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.calendar_month_rounded, color: colors.accent, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          _formatLaporanPeriodLabel(),
                          style: GoogleFonts.outfit(
                            color: colors.accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.keyboard_arrow_down_rounded, color: colors.accent, size: 14),
                      ],
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _navigateLaporanPeriod(1),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.border),
                  ),
                  child: Icon(Icons.chevron_right_rounded, color: colors.textSub, size: 20),
                ),
              ),
            ],
          ),
        ),

        // ── TRANSFER TOGGLE
        Center(
          child: GestureDetector(
            onTap: () => setState(() => _transferDikecualikan = !_transferDikecualikan),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(top: 2, bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: _transferDikecualikan ? colors.accent.withValues(alpha: 0.1) : colors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _transferDikecualikan ? colors.accent.withValues(alpha: 0.3) : colors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swap_horiz_rounded, color: _transferDikecualikan ? colors.accent : colors.textMuted, size: 13),
                  const SizedBox(width: 6),
                  Text(
                    'Transfer dikecualikan',
                    style: GoogleFonts.outfit(
                      color: _transferDikecualikan ? colors.accent : colors.textSub,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 14, height: 14,
                    decoration: BoxDecoration(
                      color: _transferDikecualikan ? colors.accent : colors.border,
                      shape: BoxShape.circle,
                    ),
                    child: _transferDikecualikan
                        ? const Icon(Icons.check, color: Colors.white, size: 10)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),

        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              _buildLaporanTabButton(colors, 'ikhtisar', 'Ikhtisar', Icons.analytics_outlined),
              _buildLaporanTabButton(colors, 'pengeluaran', 'Pengeluaran', Icons.arrow_upward_rounded),
              _buildLaporanTabButton(colors, 'pemasukan', 'Pemasukan', Icons.arrow_downward_rounded),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_laporanActiveTab == 'ikhtisar') ...[
          SizedBox(
            height: 120,
            child: PageView(
              controller: _laporanMetricPageCtrl,
              onPageChanged: (i) => setState(() => _laporanMetricPage = i),
              children: [
                // Card 0: Kesehatan Finansial
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colors.lerpColor(healthColorA.withValues(alpha: 0.15), healthColorA.withValues(alpha: 0.08)),
                        colors.lerpColor(healthColorB.withValues(alpha: 0.08), healthColorB.withValues(alpha: 0.04)),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: colors.lerpColor(healthColorA.withValues(alpha: 0.25), healthColorA.withValues(alpha: 0.12)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [healthColorA.withValues(alpha: 0.18), healthColorB.withValues(alpha: 0.18)],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Text(healthEmoji, style: const TextStyle(fontSize: 22)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    isEn ? 'Financial Health' : 'Kesehatan Finansial',
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 10, fontWeight: FontWeight.w500),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: healthColorA.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${healthReport.score}/100',
                                    style: GoogleFonts.outfit(
                                      color: healthColorA,
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  Text(
                                    healthStatus,
                                    style: GoogleFonts.outfit(
                                        color: healthColorA,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.4),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () => _showAIInsightsSheet(colors),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: colors.accent.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: colors.accent.withValues(alpha: 0.25)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.auto_awesome_rounded, color: colors.accent, size: 9),
                                          const SizedBox(width: 3),
                                          Text(
                                            'AI Insights',
                                            style: GoogleFonts.outfit(
                                              color: colors.accent,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () => _showFinPalWrappedSheet(
                                      colors,
                                      initialMonth: _laporanBaseDate,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF10B981).withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                                      ),
                                      child: Text(
                                        'Wrapped ✨',
                                        style: GoogleFonts.outfit(
                                          color: const Color(0xFF10B981),
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              healthAdvice,
                              style: GoogleFonts.outfit(color: colors.textSub, fontSize: 9.5),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      // Slide page indicator
                      GestureDetector(
                        onTap: () {
                          _laporanMetricPageCtrl.animateToPage(
                            1,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                          color: Colors.transparent,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '1/4',
                                style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 9),
                              ),
                              Icon(Icons.chevron_right_rounded, color: colors.textMuted, size: 16),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Card 1
                _buildMetricCard(
                  colors,
                  icon: Icons.account_balance_wallet_rounded,
                  iconColor: netCashFlow >= 0 ? colors.green : colors.red,
                  title: 'Arus Kas Bersih',
                  value: formatFullRupiah(netCashFlow),
                  subtitle: netCashFlow >= 0 ? 'Surplus, mantap! 📈' : 'Defisit, hemat yuk! 📉',
                  valueColor: netCashFlow >= 0 ? colors.green : colors.red,
                  index: 1,
                ),
                // Card 2
                _buildMetricCard(
                  colors,
                  icon: Icons.calendar_today_rounded,
                  iconColor: colors.amber,
                  title: 'Rata-rata Harian',
                  value: formatFullRupiah(dailyAvgExpense),
                  subtitle: 'Pengeluaran harian rata-rata',
                  valueColor: colors.text,
                  index: 2,
                ),
                // Card 3
                _buildMetricCard(
                  colors,
                  icon: Icons.star_rounded,
                  iconColor: colors.accent,
                  title: 'Kategori Teratas',
                  value: topCategory != null ? topCategory.key : 'Belum Ada',
                  subtitle: topCategory != null
                      ? 'Total: ${formatFullRupiah(topCategory.value)}'
                      : 'Belum ada transaksi',
                  valueColor: colors.accent,
                  index: 3,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (i) {
              return GestureDetector(
                onTap: () {
                  _laporanMetricPageCtrl.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                  color: Colors.transparent,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: _laporanMetricPage == i ? 14 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _laporanMetricPage == i ? colors.accent : colors.border,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),

          // ── CHART CARD
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Grafik Tren',
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      height: 28,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: colors.elevatedCard,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => setState(() => _laporanChartToggle = 'expense'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _laporanChartToggle == 'expense' ? colors.card : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Pengeluaran',
                                style: GoogleFonts.outfit(
                                  color: _laporanChartToggle == 'expense' ? colors.red : colors.textSub,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _laporanChartToggle = 'income'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _laporanChartToggle == 'income' ? colors.card : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Pemasukan',
                                style: GoogleFonts.outfit(
                                  color: _laporanChartToggle == 'income' ? colors.green : colors.textSub,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 180,
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: LaporanLineChartPainter(
                      weeklyValues: weeklyValues,
                      colors: colors,
                      isExpense: _laporanChartToggle == 'expense',
                      xLabels: xLabels,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // ── RINGKASAN CARD (2x2 Grid)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Text(
              'Ringkasan',
              style: GoogleFonts.outfit(
                color: colors.text,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildRingkasanItem(
                        colors,
                        title: 'Pemasukan',
                        value: formatFullRupiah(monthlyIncome),
                        color: colors.green,
                        icon: Icons.arrow_downward_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildRingkasanItem(
                        colors,
                        title: 'Pengeluaran',
                        value: formatFullRupiah(monthlyExpense),
                        color: colors.red,
                        icon: Icons.arrow_upward_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildRingkasanItem(
                        colors,
                        title: 'Transaksi',
                        value: '${filteredTxs.length}',
                        color: colors.accent,
                        icon: Icons.swap_horiz_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildRingkasanItem(
                        colors,
                        title: 'Rasio Tabungan',
                        value: '${ratioPct.toStringAsFixed(1)}%',
                        color: colors.amber,
                        icon: Icons.percent_rounded,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── RINCIAN KATEGORI
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: Text(
              'Rincian Kategori',
              style: GoogleFonts.outfit(
                color: colors.text,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (sortedExpenseCats.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Belum ada transaksi di periode ini, bestie!',
                  style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: List.generate(sortedExpenseCats.length, (index) {
                  final e = sortedExpenseCats[index];
                  final pct = monthlyExpense > 0 ? e.value / monthlyExpense : 0.0;
                  final catColor = catColors[index % catColors.length];
                  return GestureDetector(
                    onTap: () {
                      final catTxs = transactions
                          .where((t) => t.type == 'expense')
                          .where((t) => t.category.toLowerCase() == e.key.toLowerCase())
                          .where((t) {
                            if (_selectedLaporanAccountId != 'all' &&
                                _getTxAccountId(t) != _selectedLaporanAccountId &&
                                !(t.type == 'transfer' && t.transferToAccountId == _selectedLaporanAccountId)) { return false; }
                            if (_transferDikecualikan && t.category.toLowerCase() == 'transfer') { return false; }
                            try {
                              final txDate = DateTime.parse(t.date);
                              switch (_laporanPeriodType) {
                                case 'daily':
                                  return txDate.year == _laporanBaseDate.year && txDate.month == _laporanBaseDate.month && txDate.day == _laporanBaseDate.day;
                                case 'weekly':
                                  final diff = _laporanBaseDate.difference(txDate).inDays;
                                  return diff >= 0 && diff < 7;
                                case 'monthly':
                                  return txDate.year == _laporanBaseDate.year && txDate.month == _laporanBaseDate.month;
                                case '3months':
                                  final monthDiff = (_laporanBaseDate.year - txDate.year) * 12 + (_laporanBaseDate.month - txDate.month);
                                  return monthDiff >= 0 && monthDiff < 3;
                                case '6months':
                                  final monthDiff = (_laporanBaseDate.year - txDate.year) * 12 + (_laporanBaseDate.month - txDate.month);
                                  return monthDiff >= 0 && monthDiff < 6;
                                default:
                                  return true;
                              }
                            } catch (_) {
                              return false;
                            }
                          })
                          .toList();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CategoryDetailScreen(
                            category: e.key,
                            type: 'expense',
                            transactions: catTxs,
                            periodLabel: _formatLaporanPeriodLabel(),
                            userAccounts: userAccounts,
                            colors: colors,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                  radius: 16,
                                  backgroundColor: catColor.withValues(alpha: 0.15),
                                  child: CategoryIconWidget(
                                    categoryName: e.key,
                                    size: 16,
                                    color: catColor,
                                  ),
                                ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      e.key,
                                      style: GoogleFonts.outfit(
                                        color: colors.text,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      '${(pct * 100).toStringAsFixed(1)}% dari total',
                                      style: GoogleFonts.outfit(
                                        color: colors.textMuted,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                formatFullRupiah(e.value),
                                style: GoogleFonts.outfit(
                                  color: catColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct.clamp(0.0, 1.0),
                              backgroundColor: colors.elevatedCard,
                              valueColor: AlwaysStoppedAnimation<Color>(catColor),
                              minHeight: 5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
        ] else ...[
          if (tabTxs.isNotEmpty) ...[
            _buildTotalCard(colors, tabType),
            const SizedBox(height: 4),
            _buildDonutChartCard(colors, tabType, tabTotal, sortedCats, tabTxs),
            const SizedBox(height: 16),
            _buildFilteredRincianKategori(colors, tabType, tabTotal, sortedCats, tabTxs),
          ] else ...[
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Column(
                  children: [
                    const Text('🌚', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 8),
                    Text(
                      'Belum ada transaksi di periode ini, bestie!',
                      style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildRingkasanItem(
    NectarTheme colors, {
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.elevatedCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.outfit(
                    color: colors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: colors.text,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ── Sliding metric card helper
  Widget _buildMetricCard(
    NectarTheme colors, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitle,
    required Color valueColor,
    required int index,
  }) {
    List<Color> gradientColors;
    Color borderColor;

    if (index == 1) {
      final isSurplus = iconColor == colors.green;
      final mainColor = isSurplus ? colors.green : colors.red;
      final subColor = isSurplus ? const Color(0xFF00C9A7) : const Color(0xFFFF6B81);

      gradientColors = [
        colors.lerpColor(mainColor.withValues(alpha: 0.12), mainColor.withValues(alpha: 0.07)),
        colors.lerpColor(subColor.withValues(alpha: 0.05), subColor.withValues(alpha: 0.03)),
      ];
      borderColor = colors.lerpColor(mainColor.withValues(alpha: 0.25), mainColor.withValues(alpha: 0.12));
    } else if (index == 2) {
      final mainColor = colors.amber;
      const subColor = Color(0xFFFF9F43);
      gradientColors = [
        colors.lerpColor(mainColor.withValues(alpha: 0.12), mainColor.withValues(alpha: 0.07)),
        colors.lerpColor(subColor.withValues(alpha: 0.05), subColor.withValues(alpha: 0.03)),
      ];
      borderColor = colors.lerpColor(mainColor.withValues(alpha: 0.25), mainColor.withValues(alpha: 0.12));
    } else {
      final mainColor = colors.accent;
      final subColor = colors.accentLight;
      gradientColors = [
        colors.lerpColor(mainColor.withValues(alpha: 0.12), mainColor.withValues(alpha: 0.07)),
        colors.lerpColor(subColor.withValues(alpha: 0.05), subColor.withValues(alpha: 0.03)),
      ];
      borderColor = colors.lerpColor(mainColor.withValues(alpha: 0.25), mainColor.withValues(alpha: 0.12));
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 10, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    color: valueColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.outfit(color: colors.textSub, fontSize: 10),
                ),
              ],
            ),
          ),
          // Page indicator arrow
          GestureDetector(
            onTap: () {
              final nextIndex = (index + 1) % 4;
              _laporanMetricPageCtrl.animateToPage(
                nextIndex,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              color: Colors.transparent,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${index + 1}/4',
                    style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 9),
                  ),
                  Icon(Icons.chevron_right_rounded, color: colors.textMuted, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalCard(NectarTheme colors, String tabType) {
    final isExpense = tabType == 'expense';

    // Filter current period total
    final double currentTotal = transactions
        .where((t) => t.type == tabType)
        .where((t) {
          if (_selectedLaporanAccountId != 'all' &&
              _getTxAccountId(t) != _selectedLaporanAccountId &&
              !(t.type == 'transfer' && t.transferToAccountId == _selectedLaporanAccountId)) { return false; }
          if (_transferDikecualikan && t.category.toLowerCase() == 'transfer') { return false; }
          try {
            final txDate = DateTime.parse(t.date);
            switch (_laporanPeriodType) {
              case 'daily':
                return txDate.year == _laporanBaseDate.year && txDate.month == _laporanBaseDate.month && txDate.day == _laporanBaseDate.day;
              case 'weekly':
                final diff = _laporanBaseDate.difference(txDate).inDays;
                return diff >= 0 && diff < 7;
              case 'monthly':
                return txDate.year == _laporanBaseDate.year && txDate.month == _laporanBaseDate.month;
              case '3months':
                final monthDiff = (_laporanBaseDate.year - txDate.year) * 12 + (_laporanBaseDate.month - txDate.month);
                return monthDiff >= 0 && monthDiff < 3;
              case '6months':
                final monthDiff = (_laporanBaseDate.year - txDate.year) * 12 + (_laporanBaseDate.month - txDate.month);
                return monthDiff >= 0 && monthDiff < 6;
              default:
                return true;
            }
          } catch (_) {
            return false;
          }
        })
        .fold(0.0, (sum, t) => sum + t.amount);

    final double previousTotal = _getPreviousPeriodTotal(tabType);

    double pctChange = 0.0;
    if (previousTotal > 0) {
      pctChange = ((currentTotal - previousTotal) / previousTotal) * 100;
    }

    String comparisonText = 'Sama dengan periode lalu';
    if (pctChange > 0) {
      comparisonText = '▲ ${pctChange.toStringAsFixed(1)}% naik dari periode lalu';
    } else if (pctChange < 0) {
      comparisonText = '▼ ${pctChange.abs().toStringAsFixed(1)}% turun dari periode lalu';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isExpense
              ? [colors.red.withValues(alpha: 0.85), colors.red]
              : [colors.green.withValues(alpha: 0.85), colors.green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: (isExpense ? colors.red : colors.green).withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isExpense ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                color: Colors.white.withValues(alpha: 0.9),
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                isExpense ? 'Total Pengeluaran' : 'Total Pemasukan',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            formatFullRupiah(currentTotal),
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            comparisonText,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDonutChartCard(
    NectarTheme colors,
    String tabType,
    double tabTotal,
    List<MapEntry<String, double>> sortedCats,
    List<Transaction> tabTxs,
  ) {
    final catColors = [
      colors.accent,
      colors.green,
      colors.amber,
      colors.red,
      colors.orange,
      colors.accentLight,
    ];

    final double chartTotal = tabTotal;

    return Column(
      children: [
        Center(
          child: Text(
            'Ketuk untuk melihat detail',
            style: GoogleFonts.outfit(
              color: colors.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () {
                  // Show detail of ALL categories combined
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CategoryDetailScreen(
                        category: tabType == 'income' ? 'Semua Pemasukan' : 'Semua Pengeluaran',
                        type: tabType,
                        transactions: tabTxs,
                        periodLabel: _formatLaporanPeriodLabel(),
                        userAccounts: userAccounts,
                        colors: colors,
                      ),
                    ),
                  );
                },
                child: SizedBox(
                  width: 120,
                  height: 120,
                  child: CustomPaint(
                    painter: LaporanDonutChartPainter(
                      values: sortedCats.map((e) => e.value).toList(),
                      colors: catColors,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: sortedCats.isEmpty
                    ? Center(
                        child: Text(
                          'Belum ada data',
                          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(math.min(sortedCats.length, 5), (index) {
                          final e = sortedCats[index];
                          final pct = chartTotal > 0 ? e.value / chartTotal : 0.0;
                          final color = catColors[index % catColors.length];
                          return GestureDetector(
                            onTap: () {
                              final catTxs = tabTxs
                                  .where((t) => t.category.toLowerCase() == e.key.toLowerCase())
                                  .toList();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CategoryDetailScreen(
                                    category: e.key,
                                    type: tabType,
                                    transactions: catTxs,
                                    periodLabel: _formatLaporanPeriodLabel(),
                                    userAccounts: userAccounts,
                                    colors: colors,
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      e.key,
                                      style: GoogleFonts.outfit(
                                        color: colors.text,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${(pct * 100).toStringAsFixed(0)}%',
                                    style: GoogleFonts.outfit(
                                      color: color,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilteredRincianKategori(
    NectarTheme colors,
    String tabType,
    double tabTotal,
    List<MapEntry<String, double>> sortedCats,
    List<Transaction> tabTxs,
  ) {
    final catColors = [
      colors.accent,
      colors.green,
      colors.amber,
      colors.red,
      colors.orange,
      colors.accentLight,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Text(
            'Rincian per Kategori',
            style: GoogleFonts.outfit(
              color: colors.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (sortedCats.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Text(
                'Belum ada transaksi di periode ini, bestie!',
                style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: List.generate(sortedCats.length, (index) {
                final e = sortedCats[index];
                final pct = tabTotal > 0 ? e.value / tabTotal : 0.0;
                final catColor = catColors[index % catColors.length];
                return GestureDetector(
                  onTap: () {
                    final catTxs = tabTxs
                        .where((t) => t.category.toLowerCase() == e.key.toLowerCase())
                        .toList();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CategoryDetailScreen(
                          category: e.key,
                          type: tabType,
                          transactions: catTxs,
                          periodLabel: _formatLaporanPeriodLabel(),
                          userAccounts: userAccounts,
                          colors: colors,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: catColor.withValues(alpha: 0.15),
                              child: CategoryIconWidget(
                                categoryName: e.key,
                                size: 16,
                                color: catColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.key,
                                    style: GoogleFonts.outfit(
                                      color: colors.text,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    '${(pct * 100).toStringAsFixed(1)}% dari total',
                                    style: GoogleFonts.outfit(
                                      color: colors.textMuted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              formatFullRupiah(e.value),
                              style: GoogleFonts.outfit(
                                color: catColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct.clamp(0.0, 1.0),
                            backgroundColor: colors.elevatedCard,
                            valueColor: AlwaysStoppedAnimation<Color>(catColor),
                            minHeight: 5,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  // ==========================================
  // ROOM 2: CHAT
  // ==========================================

  Widget _buildChatRoom(NectarTheme colors) {
    return Column(
      children: [
        // Messages list

        // Messages list
        Expanded(
          child: ListView.builder(
            controller: _chatScrollController,
            padding:
                const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount:
                messages.length + (isProcessingChat ? 1 : 0),
            itemBuilder: (ctx, idx) {
              if (idx == messages.length) {
                return _buildLoadingBubble(colors);
              }
              return _buildMessageBubble(colors, messages[idx],
                  messages[idx].sender == 'user');
            },
          ),
        ),

        // Image preview
        if (_selectedImage != null)
          _buildSelectedImageThumbnail(colors),

        // Quick pills
        Padding(
          padding:
              const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: _buildQuickDemoPills(colors),
        ),

        // Input area
        Container(
          padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              MediaQuery.of(context).viewInsets.bottom + 86),
          decoration: BoxDecoration(
            color: colors.bg,
            border:
                Border(top: BorderSide(color: colors.divider)),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.border),
                  ),
                  child: Icon(Icons.image_outlined,
                      color: colors.textMuted, size: 18),
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: _toggleListening,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _isListening ? colors.red.withValues(alpha: 0.1) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    _isListening ? Icons.mic : Icons.mic_none_outlined,
                    color: _isListening ? colors.red : colors.textMuted,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _chatController,
                  onSubmitted: (_) => _sendMessage(),
                  style: GoogleFonts.outfit(
                      color: colors.text, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: _selectedImage != null
                        ? 'Describe this receipt...'
                        : 'Type like "jajan sate 75k"...',
                    hintStyle: GoogleFonts.outfit(
                        color: colors.textMuted, fontSize: 13),
                    filled: true,
                    fillColor: colors.card,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide:
                          BorderSide(color: colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide:
                          BorderSide(color: colors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide:
                          BorderSide(color: colors.accent),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _sendMessage,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.accent, colors.accentLight],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.send_rounded,
                      color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingBubble(NectarTheme colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [colors.accent, colors.accentLight]),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text('F',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: colors.accent),
                ),
                const SizedBox(width: 10),
                Text('Analyzing...',
                    style: GoogleFonts.outfit(
                        color: colors.textMuted, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(
      NectarTheme colors, ChatMessage msg, bool isUser) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [colors.accent, colors.accentLight]),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Text('F',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 11),
                  constraints: BoxConstraints(
                    maxWidth:
                        MediaQuery.of(context).size.width * 0.72,
                  ),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? LinearGradient(
                            colors: [colors.accent, colors.accentLight],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isUser ? null : colors.card,
                    boxShadow: isUser
                        ? null
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: isUser ? const Radius.circular(20) : const Radius.circular(4),
                      bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(20),
                    ),
                    border: Border.all(
                      color: isUser ? Colors.transparent : colors.border.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.text,
                        style: GoogleFonts.outfit(
                            color: isUser ? Colors.white : colors.text,
                            fontSize: 13,
                            height: 1.5),
                      ),
                      if (msg.imageUrl != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(8),
                          child: Image.memory(
                            base64Decode(
                                msg.imageUrl!.split(',')[1]),
                            height: 120,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                      if (!isUser &&
                          msg.aiProviderLabel != null &&
                          msg.aiProviderLabel!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: colors.elevatedCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: colors.border),
                          ),
                          child: Text(
                            msg.aiProviderLabel!,
                            style: GoogleFonts.outfit(
                              color: colors.textSub,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      if (msg.allExtractedTransactions.isNotEmpty) ...[
                        Builder(builder: (_) {
                          final extractedTxs = msg.allExtractedTransactions;
                          final pendingIds = extractedTxs
                              .where((t) => pendingTransactions.containsKey(t.id))
                              .map((t) => t.id)
                              .toList();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (pendingIds.length >= 2) ...[
                                const SizedBox(height: 10),
                                ElevatedButton.icon(
                                  onPressed: () => _confirmAllPendingTransactions(pendingIds),
                                  icon: const Icon(Icons.done_all_rounded, size: 15),
                                  label: Text(
                                    _appLanguage == 'en'
                                        ? 'Confirm All (${pendingIds.length})'
                                        : 'Simpan Semua (${pendingIds.length})',
                                    style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colors.accent,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ],
                              for (final extTx in extractedTxs)
                                _buildTransactionValidationCard(colors, extTx),
                            ],
                          );
                        }),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${isUser ? "You" : "FinPal"}  •  ${msg.timestamp}',
                  style: GoogleFonts.outfit(
                      color: colors.textMuted, fontSize: 10),
                ),
              ],
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 10),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colors.elevatedCard,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.person,
                  color: colors.textMuted, size: 16),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransactionValidationCard(NectarTheme colors, Transaction baseTx) {
    final isPending = pendingTransactions.containsKey(baseTx.id);
    final tx = isPending ? pendingTransactions[baseTx.id]! : baseTx;
    final isExpense = tx.type == 'expense';
    final color = isExpense ? colors.red : colors.green;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isPending ? Icons.pending_actions_rounded : Icons.check_circle_rounded,
                color: color,
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                isPending ? 'Review Transaction' : (isExpense ? 'Expense Logged' : 'Income Logged'),
                style: GoogleFonts.outfit(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Details
          _buildValidationRow('Nama', tx.description, colors),
          _buildValidationRow('Kategori', tx.category, colors),
          _buildValidationRow('Nominal', '${isExpense ? "−" : "+"} ${formatFullRupiah(tx.amount)}', colors, isBold: true, valColor: color),
          _buildValidationRow('Tipe', isExpense ? 'Expense' : 'Income', colors),
          _buildValidationRow('Tanggal', tx.date, colors),
          if (isPending) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _confirmPendingTransaction(tx.id),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text('✅ Confirm', style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _editPendingTransaction(tx.id, colors),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.text,
                      side: BorderSide(color: colors.border),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text('✏ Edit', style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => _dismissPendingTransaction(tx.id),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Abaikan Transaksi',
                  color: colors.textSub,
                  iconSize: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            )
          ]
        ],
      ),
    );
  }
  Widget _buildValidationRow(String label, String value, NectarTheme colors, {bool isBold = false, Color? valColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 60,
            child: Text(
              label,
              style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.outfit(
                color: valColor ?? colors.text, 
                fontSize: 11, 
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500
              ),
            ),
          ),
        ],
      ),
    );
  }
  void _confirmPendingTransaction(String txId) {
    if (!pendingTransactions.containsKey(txId)) return;
    final tx = pendingTransactions[txId]!;
    setState(() {
      transactions.insert(0, tx);
      if (SavingsSyncCalculator.contributesToSavings(tx)) {
        currentSavings = SavingsSyncCalculator.onAdd(currentSavings, tx);
        _savePreference('finpal_current_savings', currentSavings);
      } else if (tx.type == 'expense' &&
          tx.date == DateFormat('yyyy-MM-dd').format(DateTime.now())) {
        _checkSpendingAndAlert(tx.amount);
      }
      pendingTransactions.remove(txId);
    });
    _saveTransactions();
    _syncGamificationState();
    _triggerCritiqueRefresh();
    _updateChatState(() {});
  }

  void _confirmAllPendingTransactions(List<String> txIds) {
    bool changed = false;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    bool hadTodayExpense = false;
    setState(() {
      for (final txId in txIds) {
        final tx = pendingTransactions.remove(txId);
        if (tx == null) continue;
        changed = true;
        transactions.insert(0, tx);
        if (SavingsSyncCalculator.contributesToSavings(tx)) {
          currentSavings = SavingsSyncCalculator.onAdd(currentSavings, tx);
        } else if (tx.type == 'expense' && tx.date == todayStr) {
          hadTodayExpense = true;
        }
      }
    });
    if (!changed) return;
    _savePreference('finpal_current_savings', currentSavings);
    if (hadTodayExpense) {
      _checkSpendingAndAlert(0);
    }
    _saveTransactions();
    _syncGamificationState();
    _triggerCritiqueRefresh();
    _updateChatState(() {});
  }

  void _dismissPendingTransaction(String txId) {
    setState(() {
      pendingTransactions.remove(txId);
    });
    _updateChatState(() {});
  }

  void _editPendingTransaction(String txId, NectarTheme colors) {
    if (!pendingTransactions.containsKey(txId)) return;
    final tx = pendingTransactions[txId]!;
    _showEditTransactionDialog(txId, tx, colors);
  }

  void _showEditTransactionDialog(String txId, Transaction tx, NectarTheme colors) {
    final descCtrl = TextEditingController(text: tx.description);
    final amountCtrl = TextEditingController(text: tx.amount.toStringAsFixed(0));
    String type = tx.type;
    String category = tx.category;
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: colors.bg,
              title: Text('Edit Transaction', style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: descCtrl,
                      style: TextStyle(color: colors.text),
                      decoration: InputDecoration(labelText: 'Description', labelStyle: TextStyle(color: colors.textSub)),
                    ),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: colors.text),
                      decoration: InputDecoration(labelText: 'Amount (Rp)', labelStyle: TextStyle(color: colors.textSub)),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: ['expense', 'income'].contains(type) ? type : 'expense',
                      dropdownColor: colors.card,
                      items: ['expense', 'income'].map((t) => DropdownMenuItem(value: t, child: Text(t, style: TextStyle(color: colors.text)))).toList(),
                      onChanged: (v) => setDialogState(() => type = v!),
                      decoration: InputDecoration(labelText: 'Type', labelStyle: TextStyle(color: colors.textSub)),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: category,
                      dropdownColor: colors.card,
                      items: ['Food', 'Fashion', 'Entertainment', 'Transport', 'Tech', 'Shopping', 'Income', 'Others']
                          .map((c) => DropdownMenuItem(value: c, child: Text(c, style: TextStyle(color: colors.text)))).toList(),
                      onChanged: (v) => setDialogState(() => category = v!),
                      decoration: InputDecoration(labelText: 'Category', labelStyle: TextStyle(color: colors.textSub)),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final newTx = Transaction(
                      id: tx.id,
                      date: tx.date,
                      category: category,
                      amount: parseRupiahAmount(amountCtrl.text),
                      description: descCtrl.text,
                      type: type,
                      accountId: tx.accountId,
                      slangComment: tx.slangComment,
                      receiptUrl: tx.receiptUrl,
                    );
                    setState(() {
                      pendingTransactions[txId] = newTx;
                      for (int i = 0; i < messages.length; i++) {
                        final m = messages[i];
                        if (m.extractedTransaction?.id == txId ||
                            (m.extractedTransactions?.any((t) => t.id == txId) ?? false)) {
                          final updatedList = m.allExtractedTransactions
                              .map((t) => t.id == txId ? newTx : t)
                              .toList();
                          messages[i] = m.copyWith(
                            extractedTransaction:
                                m.extractedTransaction?.id == txId ? newTx : m.extractedTransaction,
                            extractedTransactions:
                                m.extractedTransactions != null ? updatedList : null,
                          );
                        }
                      }
                    });
                    _saveMessages();
                    _updateChatState(() {});
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  Widget _buildSelectedImageThumbnail(NectarTheme colors) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              base64Decode(_selectedImageBase64!),
              width: 36,
              height: 36,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _selectedImage!.name,
                  style: GoogleFonts.outfit(
                      color: colors.text, fontSize: 11),
                  overflow: TextOverflow.ellipsis,
                ),
                if (_selectedImageSizeLabel != null)
                  Text(
                    _selectedImageSizeLabel!,
                    style: GoogleFonts.outfit(
                      color: colors.green,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _removeImage,
            child: Icon(Icons.close_rounded,
                color: colors.textMuted, size: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickDemoPills(NectarTheme colors) {
    final pills = [
      {
        'label': '🍡 Sate 75k',
        'text': 'Yo, barusan jajan sate 75k saking laper'
      },
      {
        'label': '👔 Kemeja 200k',
        'text': 'Beli kemeja baru 200k buat ngedate'
      },
      {
        'label': '💸 Boba 30k',
        'text': 'Boba gofood 30k biar ga fomo'
      },
      {
        'label': '💼 Magang +1.2jt',
        'text': 'Cair gaji magang bulan ini 1.2jt!'
      },
    ];
    return SizedBox(
      height: 30,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: pills.length,
        itemBuilder: (ctx, i) {
          return Padding(
            padding: const EdgeInsets.only(right: 7),
            child: GestureDetector(
              onTap: () =>
                  _chatController.text = pills[i]['text']!,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  pills[i]['label']!,
                  style: GoogleFonts.outfit(
                    color: colors.textSub,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _getCategoryLabel(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return 'Makanan';
      case 'transport':
        return 'Transportasi';
      case 'shopping':
        return 'Belanja';
      case 'entertainment':
        return 'Hiburan';
      case 'fashion':
        return 'Fashion';
      case 'tech':
        return 'Teknologi';
      case 'savings':
        return 'Tabungan';
      case 'health':
        return 'Kesehatan';
      default:
        return category;
    }
  }

  double _getCategorySpent(String category, DateTime periodDate) {
    final budgetCatLower = category.toLowerCase();
    return transactions.where((tx) {
      if (tx.type != 'expense') return false;

      final txCatLower = tx.category.toLowerCase();
      bool isMatch = txCatLower == budgetCatLower;
      if (!isMatch) {
        for (var c in _userCategories) {
          final key = c['key'].toString().toLowerCase();
          final name = c['name'].toString().toLowerCase();
          if (name == budgetCatLower || key == budgetCatLower) {
            if (txCatLower == key || txCatLower == name) {
              isMatch = true;
              break;
            }
          }
        }
      }
      if (!isMatch) return false;

      try {
        final date = DateTime.parse(tx.date);
        return date.year == periodDate.year && date.month == periodDate.month;
      } catch (_) {
        return false;
      }
    }).fold(0.0, (sum, tx) => sum + tx.amount);
  }

  String _formatBudgetPeriodLabel() {
    return DateFormat('MMMM yyyy', 'id_ID').format(_budgetBaseDate);
  }

  void _navigateBudgetPeriod(int direction) {
    setState(() {
      _budgetBaseDate = DateTime(_budgetBaseDate.year, _budgetBaseDate.month + direction, 1);
    });
  }

  void _deleteBudget(String id) {
    setState(() {
      budgets.removeWhere((b) => b.id == id);
    });
    _saveBudgets();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF6C63FF),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          '🗑️ Anggaran berhasil dihapus!',
          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  void _copyPreviousMonthBudgets(NectarTheme colors) {
    final prevMonth = DateTime(_budgetBaseDate.year, _budgetBaseDate.month - 1, 1);
    final prevLabel = DateFormat('MMMM yyyy', 'id_ID').format(prevMonth);
    final prevBudgets = budgets.where((b) => b.period == prevLabel).toList();
    if (prevBudgets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          '❌ Tidak ada anggaran dari bulan lalu ($prevLabel) untuk disalin!',
          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ));
      return;
    }

    final currentLabel = _formatBudgetPeriodLabel();
    setState(() {
      budgets.removeWhere((b) => b.period == currentLabel);
      for (final pb in prevBudgets) {
        budgets.add(Budget(
          id: 'b-${DateTime.now().millisecondsSinceEpoch}-${pb.category}',
          category: pb.category,
          amount: pb.amount,
          period: currentLabel,
        ));
      }
    });
    _saveBudgets();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: colors.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Text(
        '📋 Berhasil menyalin ${prevBudgets.length} anggaran dari bulan $prevLabel!',
        style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    ));
  }

  Widget _buildBudgetSummaryCard(NectarTheme colors, double totalBudget, double totalSpent, double totalRemaining, double totalPct) {
    final pctString = (totalPct * 100).clamp(0, 999).toStringAsFixed(0);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.accent, colors.accent.withBlue(210)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colors.accent.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 20),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$pctString%',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Total Anggaran',
            style: GoogleFonts.outfit(
              color: Colors.white.withOpacity(0.75),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatFullRupiah(totalBudget),
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: totalPct.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.trending_up_rounded, color: Colors.white.withOpacity(0.7), size: 12),
                        const SizedBox(width: 4),
                        Text(
                          'Terpakai',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatFullRupiah(totalSpent),
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 26,
                color: Colors.white.withOpacity(0.2),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            totalRemaining >= 0 ? Icons.savings_outlined : Icons.warning_amber_rounded,
                            color: Colors.white.withOpacity(0.7),
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            totalRemaining >= 0 ? 'Sisa' : 'Over',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatFullRupiah(totalRemaining),
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddEditBudgetSheet(NectarTheme colors, {Budget? existingBudget}) {
    final isEn = _appLanguage == 'en';
    final amountController = TextEditingController(
      text: existingBudget != null ? existingBudget.amount.toStringAsFixed(0) : '',
    );
    String? selectedCategory = existingBudget?.category;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final periodLabel = _formatBudgetPeriodLabel();
            final periodBudgets = budgets.where((b) => b.period == periodLabel).toList();
            final existingCategories = periodBudgets
                .where((b) => existingBudget == null || b.category != existingBudget.category)
                .map((b) => b.category.toLowerCase())
                .toSet();

            final availableCategories = budgetCategories
                .where((cat) => !existingCategories.contains(cat['key']!.toLowerCase()))
                .toList();

            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Container(
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border.all(color: colors.border),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: colors.textMuted.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      existingBudget != null ? 'Edit Anggaran' : 'Buat Anggaran Baru',
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      isEn ? 'Period: $periodLabel' : 'Periode: $periodLabel',
                      style: GoogleFonts.outfit(
                        color: colors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (existingBudget == null) ...[
                      Text(
                        isEn ? 'Select Category' : 'Pilih Kategori',
                        style: GoogleFonts.outfit(
                          color: colors.textSub,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (availableCategories.isEmpty)
                        Text(
                          isEn ? 'All categories have been budgeted this month!' : 'Semua kategori sudah dianggarkan bulan ini!',
                          style: GoogleFonts.outfit(color: colors.red, fontSize: 13),
                        )
                      else
                        SizedBox(
                          height: 85,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: availableCategories.length,
                            itemBuilder: (ctx, i) {
                              final cat = availableCategories[i];
                              final isSelected = selectedCategory == cat['key'];
                              return GestureDetector(
                                onTap: () {
                                  setModalState(() {
                                    selectedCategory = cat['key'];
                                  });
                                },
                                child: Container(
                                  width: 80,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected ? colors.accent.withOpacity(0.15) : colors.elevatedCard,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected ? colors.accent : colors.border,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      CategoryIconWidget(
                                        categoryName: cat['key']!,
                                        size: 22,
                                        color: isSelected ? colors.accent : null,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        cat['label']!,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.outfit(
                                          color: isSelected ? colors.accent : colors.textSub,
                                          fontSize: 10,
                                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 20),
                    ] else ...[
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: colors.accent.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: CategoryIconWidget(
                              categoryName: existingBudget.category,
                              size: 20,
                              color: colors.accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getCategoryLabel(existingBudget.category),
                                style: GoogleFonts.outfit(
                                  color: colors.text,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                isEn ? 'Budget Category' : 'Kategori Anggaran',
                                style: GoogleFonts.outfit(
                                  color: colors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                    Text(
                      _appLanguage == 'en' ? 'Budget Amount' : 'Jumlah Anggaran',
                      style: GoogleFonts.outfit(
                        color: colors.textSub,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.outfit(color: colors.text),
                      decoration: InputDecoration(
                        prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',
                        prefixStyle: GoogleFonts.outfit(color: colors.textSub),
                        hintText: 'e.g. 1500000',
                        hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                        filled: true,
                        fillColor: colors.elevatedCard,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: colors.accent),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.accent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: (selectedCategory == null || amountController.text.isEmpty)
                            ? null
                            : () {
                                final amount = double.tryParse(amountController.text) ?? 0.0;
                                if (amount <= 0) return;

                                setState(() {
                                  if (existingBudget != null) {
                                    final b = budgets.firstWhere((element) => element.id == existingBudget.id);
                                    b.amount = amount;
                                  } else {
                                    budgets.add(Budget(
                                      id: 'b-${DateTime.now().millisecondsSinceEpoch}',
                                      category: selectedCategory!,
                                      amount: amount,
                                      period: periodLabel,
                                    ));
                                  }
                                });
                                _saveBudgets();
                                Navigator.pop(ctx);
                              },
                        child: Text(
                          existingBudget != null
                              ? (isEn ? 'Save Changes' : 'Simpan Perubahan')
                              : (isEn ? 'Create Budget' : 'Buat Anggaran'),
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAnggaranRoom(NectarTheme colors) {
    final periodLabel = _formatBudgetPeriodLabel();
    final periodBudgets = budgets.where((b) => b.period == periodLabel).toList();

    double totalBudget = periodBudgets.fold(0.0, (sum, b) => sum + b.amount);
    double totalSpent = 0.0;
    for (final b in periodBudgets) {
      totalSpent += _getCategorySpent(b.category, _budgetBaseDate);
    }
    double totalRemaining = totalBudget - totalSpent;
    double totalPct = totalBudget > 0 ? (totalSpent / totalBudget) : 0.0;

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _navigateBudgetPeriod(-1),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.border),
                      ),
                      child: Icon(Icons.chevron_left_rounded, color: colors.text, size: 20),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.calendar_month_outlined, color: colors.accent, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            periodLabel,
                            style: GoogleFonts.outfit(
                              color: colors.text,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _navigateBudgetPeriod(1),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.border),
                      ),
                      child: Icon(Icons.chevron_right_rounded, color: colors.text, size: 20),
                    ),
                  ),
                ],
              ),
            ),

            if (periodBudgets.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 80,
                        color: colors.textMuted.withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Belum Ada Anggaran',
                        style: GoogleFonts.outfit(
                          color: colors.textSub,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Buat anggaran untuk melacak pengeluaran Anda',
                        style: GoogleFonts.outfit(
                          color: colors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              _buildBudgetSummaryCard(colors, totalBudget, totalSpent, totalRemaining, totalPct),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(0, 0, 0, 100),
                  itemCount: periodBudgets.length,
                  itemBuilder: (ctx, idx) {
                    final b = periodBudgets[idx];
                    final spent = _getCategorySpent(b.category, _budgetBaseDate);
                    final sisa = b.amount - spent;
                    final pct = b.amount > 0 ? (spent / b.amount) : 0.0;
                    final isOver = sisa < 0;

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: (isOver ? colors.red : colors.green).withOpacity(0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: CategoryIconWidget(
                                    categoryName: b.category,
                                    size: 18,
                                    color: isOver ? colors.red : colors.green,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 44,
                                height: 44,
                                child: CircularProgressIndicator(
                                  value: pct.clamp(0.0, 1.0),
                                  strokeWidth: 3,
                                  backgroundColor: colors.border,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isOver ? colors.red : colors.green,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _getCategoryLabel(b.category),
                                      style: GoogleFonts.outfit(
                                        color: colors.text,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      formatFullRupiah(b.amount),
                                      style: GoogleFonts.outfit(
                                        color: colors.text,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: pct.clamp(0.0, 1.0),
                                    minHeight: 4,
                                    backgroundColor: colors.border,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      isOver ? colors.red : colors.green,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.trending_up_rounded, color: colors.textMuted, size: 12),
                                        const SizedBox(width: 4),
                                        Text(
                                          formatFullRupiah(spent),
                                          style: GoogleFonts.outfit(
                                            color: colors.textSub,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        if (isOver) ...[
                                          Icon(Icons.warning_amber_rounded, color: colors.red, size: 12),
                                          const SizedBox(width: 4),
                                          Text(
                                            formatFullRupiah(sisa),
                                            style: GoogleFonts.outfit(
                                              color: colors.red,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ] else ...[
                                          Icon(Icons.add_circle_outline_rounded, color: colors.green, size: 12),
                                          const SizedBox(width: 4),
                                          Text(
                                            '+${formatFullRupiah(sisa)}',
                                            style: GoogleFonts.outfit(
                                              color: colors.green,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          PopupMenuButton<String>(
                            icon: Icon(Icons.more_vert_rounded, color: colors.textSub, size: 20),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            color: colors.card,
                            onSelected: (val) {
                              if (val == 'edit') {
                                _showAddEditBudgetSheet(colors, existingBudget: b);
                              } else if (val == 'delete') {
                                _deleteBudget(b.id);
                              }
                            },
                            itemBuilder: (ctx) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_rounded, size: 16, color: colors.textSub),
                                    const SizedBox(width: 8),
                                    Text('Edit Anggaran', style: GoogleFonts.outfit(color: colors.text)),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete_rounded, size: 16, color: colors.red),
                                    const SizedBox(width: 8),
                                    Text('Hapus Anggaran', style: GoogleFonts.outfit(color: colors.red)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                  ),
                ),
              ],
            ],
          ),
        Positioned(
          bottom: 16,
          right: 16,
          child: FloatingActionButton(
            backgroundColor: colors.accent,
            shape: const CircleBorder(),
            elevation: 6,
            onPressed: () => _showAddEditBudgetSheet(colors),
            child: const Icon(Icons.add, color: Colors.white, size: 24),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // ROOM 4: SETTINGS
  // ==========================================

  Widget _buildSettingsRoom(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      children: [
        // AKUN & CLOUD SYNC
        _buildNewSettingsSectionHeader(colors, isEn ? 'ACCOUNT & CLOUD SYNC' : 'AKUN & CLOUD SYNC'),
        _buildSettingsGroupCard(colors, [
          _buildSettingsItemTile(
            colors: colors,
            title: _cloudSession != null
                ? (_isSyncingCloud
                    ? (isEn ? 'Syncing Cloud...' : 'Menyinkronkan...')
                    : (isEn ? 'Cloud Sync Active' : 'Cloud Sync Aktif'))
                : (isEn ? 'Guest Mode (Offline-First)' : 'Mode Tamu (Offline-First)'),
            subtitle: _cloudSession != null
                ? '${_cloudSession!.email}${_lastSyncedAt != null ? ' • ${DateFormat('dd MMM HH:mm').format(_lastSyncedAt!.toLocal())}' : ''}'
                : (isEn
                    ? 'Sign in with Supabase Free Tier to sync across devices'
                    : 'Masuk dengan Supabase Gratis untuk sinkronisasi antar perangkat'),
            icon: _cloudSession != null ? Icons.cloud_done_rounded : Icons.person_outline_rounded,
            iconBgColor: _cloudSession != null ? const Color(0xFFE6F4EA) : const Color(0xFFEDE9FE),
            iconColor: _cloudSession != null ? const Color(0xFF1E8E3E) : colors.accent,
            onTap: () async {
              final localSnap = await _buildCurrentVaultSnapshot();
              if (!mounted) return;
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CloudSyncScreen(
                    isDark: isDark,
                    appLanguage: _appLanguage,
                    cloudConfig: _cloudConfig,
                    session: _cloudSession,
                    lastSyncedAt: _lastSyncedAt,
                    autoSyncEnabled: _autoSyncEnabled,
                    isSyncing: _isSyncingCloud,
                    localHasData: localSnap.hasUserData,
                    syncError: _syncStatusError,
                    onSignIn: _handleCloudSignIn,
                    onSignUp: _handleCloudSignUp,
                    onSignOut: _handleCloudSignOut,
                    onSyncNow: _handleSyncNow,
                    onToggleAutoSync: (val) async {
                      setState(() => _autoSyncEnabled = val);
                      await _savePreference(SupabaseSyncService.autoSyncPrefsKey, val);
                    },
                    onSaveCustomConfig: (url, key) async {
                      await _syncService.saveCustomConfig(supabaseUrl: url, supabaseAnonKey: key);
                      final refreshed = await _syncService.fetchCloudConfig(_resolveApiBaseUrl());
                      if (mounted) {
                        setState(() => _cloudConfig = refreshed);
                      }
                    },
                  ),
                ),
              );
            },
          ),
        ]),
        const SizedBox(height: 12),

        // MANAJEMEN DATA
        _buildNewSettingsSectionHeader(colors, isEn ? 'DATA MANAGEMENT' : 'MANAJEMEN DATA'),
        _buildSettingsGroupCard(colors, [
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Manage Categories' : 'Kelola Kategori',
            subtitle: isEn ? 'Add, modify, or delete your categories' : 'Tambah, ubah, atau hapus kategori Anda',
            icon: Icons.grid_view_rounded,
            iconBgColor: const Color(0xFFE8F0FE),
            iconColor: const Color(0xFF1A73E8),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ManajemenKategoriScreen(
                    categories: _userCategories,
                    isDark: isDark,
                    appLanguage: _appLanguage,
                    onChanged: (newCats) {
                      setState(() {
                        _userCategories = newCats;
                        globalUserCategories = newCats;
                      });
                      _saveCategories();
                    },
                  ),
                ),
              );
            },
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Manage Accounts' : 'Kelola Akun',
            subtitle: isEn ? 'Set up your wallets, bank accounts, or e-wallets' : 'Atur dompet, bank, atau e-wallet Anda',
            icon: Icons.account_balance_wallet_rounded,
            iconBgColor: const Color(0xFFE8EAF6),
            iconColor: const Color(0xFF3F51B5),
            onTap: () => _showKelolaAkunGroupSheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Reset Data' : 'Atur Ulang Data',
            subtitle: isEn ? 'Delete transactions, accounts, categories, and budgets.' : 'Hapus transaksi, akun, kategori, dan anggaran.',
            icon: Icons.delete_rounded,
            iconBgColor: const Color(0xFFFCE8E6),
            iconColor: const Color(0xFFD93025),
            onTap: () => _showAturUlangDataSheet(colors),
          ),
        ]),
        const SizedBox(height: 12),

        // Fitur Tambahan
        _buildNewSettingsSectionHeader(colors, isEn ? 'ADDITIONAL FEATURES' : 'Fitur Tambahan'),
        _buildSettingsGroupCard(colors, [
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Savings Goal' : 'Target Tabungan',
            subtitle: isEn ? 'Manage your savings goals' : 'Kelola tujuan tabungan Anda',
            icon: Icons.savings_rounded,
            iconBgColor: const Color(0xFFE6F4EA),
            iconColor: const Color(0xFF1E8E3E),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TargetTabunganScreen(
                    isDark: isDark,
                    appLanguage: _appLanguage,
                    userAccounts: userAccounts,
                    onAccountsChanged: (updatedAccounts) {
                      setState(() {
                        userAccounts = updatedAccounts;
                      });
                      _saveAccounts();
                    },
                  ),
                ),
              );
            },
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Debts and Loans' : 'Hutang Piutang',
            subtitle: isEn ? 'Track money you borrowed and lent' : 'Lacak uang yang Anda pinjam dan yang Anda pinjamkan',
            icon: Icons.people_alt_rounded,
            iconBgColor: const Color(0xFFFEF7E0),
            iconColor: const Color(0xFFF9AB00),
            onTap: () => _showHutangPiutangSheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Split Bill' : 'Split Bill Nongkrong',
            subtitle: isEn
                ? 'Split hangout bills with tax/discount into Debts & Loans'
                : 'Bagi tagihan nongkrong (pajak/diskon) otomatis ke Hutang Piutang',
            icon: Icons.receipt_long_rounded,
            iconBgColor: const Color(0xFFE0F2F1),
            iconColor: const Color(0xFF00897B),
            onTap: () => _showSplitBillSheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Recurring & Bills' : 'Transaksi Berulang & Tagihan',
            subtitle: isEn
                ? 'Auto-schedule monthly bills, rent, salary & due reminders'
                : 'Jadwal tagihan rutin, gaji, kos & pengingat jatuh tempo',
            icon: Icons.event_repeat_rounded,
            iconBgColor: const Color(0xFFEDE7F6),
            iconColor: const Color(0xFF5E35B1),
            onTap: () => _showRecurringBillsSheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Health Score & Wrapped' : 'Skor Finansial & Wrapped',
            subtitle: isEn
                ? 'View 0–100 financial health score and shareable monthly card'
                : 'Lihat skor kesehatan 0–100 & kartu bulanan siap bagikan',
            icon: Icons.insights_rounded,
            iconBgColor: const Color(0xFFE8F5E9),
            iconColor: const Color(0xFF00897B),
            onTap: () => _showFinPalWrappedSheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Streak & No-Spend' : 'Streak & Tantangan Hemat',
            subtitle: isEn
                ? 'Keep your daily tracking streak and beat No-Spend challenges'
                : 'Pertahankan streak harian & menangkan tantangan No-Spend',
            icon: Icons.local_fire_department_rounded,
            iconBgColor: const Color(0xFFFFF3E0),
            iconColor: const Color(0xFFFB8C00),
            onTap: () => _showGamificationSheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Attachment Gallery' : 'Galeri Lampiran',
            subtitle: isEn ? 'View and share transaction photos' : 'Lihat dan bagikan foto transaksi',
            icon: Icons.collections_rounded,
            iconBgColor: const Color(0xFFF3E8FD),
            iconColor: const Color(0xFF9334E6),
            onTap: () => _showGaleriLampiranSheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Math Game' : 'Math Game',
            subtitle: isEn ? 'Test your arithmetic skills' : 'Uji kemampuan berhitung kamu',
            icon: Icons.calculate_rounded,
            iconBgColor: const Color(0xFFE0F7FA),
            iconColor: const Color(0xFF00ACC1),
            onTap: () => _showMathGameSheet(colors),
          ),
        ]),
        const SizedBox(height: 12),

        // PREFERENSI APLIKASI
        _buildNewSettingsSectionHeader(colors, isEn ? 'APP PREFERENCES' : 'PREFERENSI APLIKASI'),
        _buildSettingsGroupCard(colors, [
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Privacy & Security' : 'Privasi & Keamanan',
            subtitle:
                '${_pinLockConfig.isEnabled ? (isEn ? 'PIN Active' : 'PIN Aktif') : (isEn ? 'PIN Off' : 'PIN Nonaktif')} • ${_isBalanceHidden ? (isEn ? 'Masked' : 'Privasi Aktif') : (isEn ? 'Visible' : 'Nominal Terlihat')}',
            icon: Icons.lock_rounded,
            iconBgColor: const Color(0xFFEDE9FE),
            iconColor: colors.accent,
            onTap: () => _showPrivacySecuritySheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Language' : 'Bahasa',
            subtitle: _appLanguage == 'id' ? 'Indonesia' : 'English',
            icon: Icons.translate_rounded,
            iconBgColor: const Color(0xFFE8F0FE),
            iconColor: const Color(0xFF1A73E8),
            onTap: () => _showBahasaPickerSheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Currency' : 'Mata Uang',
            subtitle: _appCurrency == 'IDR' ? 'IDR (Rp)' : 'USD (\$)',
            icon: Icons.monetization_on_rounded,
            iconBgColor: const Color(0xFFE8EAF6),
            iconColor: const Color(0xFF3F51B5),
            onTap: () => _showMataUangPickerSheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Daily Reminder' : 'Pengingat Harian',
            subtitle: isEn ? 'Remind to record transactions' : 'Ingatkan untuk mencatat transaksi',
            icon: Icons.notifications_rounded,
            iconBgColor: const Color(0xFFE1F5FE),
            iconColor: const Color(0xFF0288D1),
            trailing: Switch(
              value: _dailyReminder,
              activeColor: colors.accent,
              onChanged: (val) {
                setState(() => _dailyReminder = val);
                _savePreference('finpal_daily_reminder', _dailyReminder);
                _triggerNotification(val
                    ? (isEn ? 'Daily reminder enabled! 🔔' : 'Pengingat harian diaktifkan! 🔔')
                    : (isEn ? 'Daily reminder disabled. 🔕' : 'Pengingat harian dinonaktifkan. 🔕'));
              },
            ),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Dark Mode' : 'Mode Gelap',
            subtitle: isDark ? (isEn ? 'Active' : 'Aktif') : (isEn ? 'Inactive' : 'Nonaktif'),
            icon: Icons.dark_mode_rounded,
            iconBgColor: const Color(0xFFECEFF1),
            iconColor: const Color(0xFF455A64),
            trailing: Switch(
              value: isDark,
              activeColor: colors.accent,
              onChanged: (val) => _toggleTheme(),
            ),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Export Data' : 'Ekspor Data',
            subtitle: isEn ? 'Export transactions to PDF or CSV' : 'Ekspor transaksi ke PDF atau CSV',
            icon: Icons.ios_share_rounded,
            iconBgColor: const Color(0xFFF3E8FD),
            iconColor: const Color(0xFF9334E6),
            onTap: () => _showExportDataSheet(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Backup Data (.json)' : 'Cadangkan Data (.json)',
            subtitle: isEn ? 'Download .json file or copy backup' : 'Unduh file .json atau salin cadangan',
            icon: Icons.cloud_upload_rounded,
            iconBgColor: const Color(0xFFE8F0FE),
            iconColor: const Color(0xFF1A73E8),
            onTap: () => _showBackupDataDialog(colors),
          ),
          _buildSettingsItemTile(
            colors: colors,
            title: isEn ? 'Restore Data (.json / Base64)' : 'Pulihkan Data (.json / Base64)',
            subtitle: isEn ? 'Import .json file or paste backup code' : 'Impor file .json atau tempel kode cadangan',
            icon: Icons.cloud_download_rounded,
            iconBgColor: const Color(0xFFFEF7E0),
            iconColor: const Color(0xFFF9AB00),
            onTap: () => _showRestoreDataDialog(colors),
          ),
        ]),
        const SizedBox(height: 28),

        // Footer
        Center(
          child: Column(
            children: [
              Text(
                'FinPal Wallet v2.0',
                style: GoogleFonts.outfit(
                    color: colors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                _cloudSession != null
                    ? (isEn
                        ? 'Cloud Sync active (${_cloudSession!.email}) • Supabase Free Tier'
                        : 'Cloud Sync aktif (${_cloudSession!.email}) • Supabase Gratis')
                    : (isEn
                        ? 'Guest Mode • Data stored locally on this device'
                        : 'Mode Tamu • Data tersimpan aman di perangkat ini'),
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: colors.textMuted.withValues(alpha: 0.65),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNewSettingsSectionHeader(NectarTheme colors, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 16, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: colors.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.outfit(
              color: colors.accent,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsGroupCard(NectarTheme colors, List<Widget> tiles) {
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: List.generate(tiles.length * 2 - 1, (index) {
            if (index.isOdd) {
              return Divider(
                height: 1,
                thickness: 0.8,
                color: colors.border.withValues(alpha: 0.5),
                indent: 64, // aligned with the title
              );
            }
            return tiles[index ~/ 2];
          }),
        ),
      ),
    );
  }

  Widget _buildSettingsItemTile({
    required NectarTheme colors,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final adaptiveBgColor = colors.isDark 
        ? iconColor.withValues(alpha: 0.15) 
        : iconBgColor;
    final adaptiveIconColor = colors.isDark
        ? iconColor.withValues(alpha: 0.9)
        : iconColor;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: adaptiveBgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: adaptiveIconColor, size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.outfit(
          color: colors.text,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle.isNotEmpty
          ? Text(
              subtitle,
              style: GoogleFonts.outfit(
                color: colors.textMuted,
                fontSize: 11,
              ),
            )
          : null,
      trailing: trailing ?? Icon(
        Icons.chevron_right_rounded,
        color: colors.textMuted,
        size: 20,
      ),
      onTap: onTap,
    );
  }

  void _showKelolaAkunGroupSheet(NectarTheme colors) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KelolaAkunScreen(
          isDark: isDark,
          appLanguage: _appLanguage,
          userAccounts: userAccounts,
          transactions: transactions,
          onAccountsChanged: (updatedAccounts) {
            setState(() {
              userAccounts = updatedAccounts;
            });
            _saveAccounts();
          },
        ),
      ),
    );
  }

  Future<void> _showPrivacySecuritySheet(NectarTheme colors) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => PrivacySecurityScreen(
          isDark: isDark,
          appLanguage: _appLanguage,
          isPrivacyMaskEnabled: _isBalanceHidden,
          pinConfig: _pinLockConfig,
          onPrivacyMaskChanged: (enabled) => _setPrivacyMask(enabled),
          onPinConfigChanged: (updatedCfg) {
            setState(() => _pinLockConfig = updatedCfg);
            _savePinLockConfig();
          },
          onLockNow: () {
            if (_pinLockConfig.isEnabled) {
              setState(() => _isPinLocked = true);
            }
          },
        ),
      ),
    );
  }

  Future<void> _showGamificationSheet(NectarTheme colors) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => GamificationScreen(
          isDark: isDark,
          appLanguage: _appLanguage,
          initialState: _gamificationState,
          transactions: transactions,
          onStateChanged: (updatedState) {
            setState(() {
              _gamificationState = updatedState;
            });
            _saveGamificationState();
          },
        ),
      ),
    );
  }

  Future<void> _showFinPalWrappedSheet(
    NectarTheme colors, {
    DateTime? initialMonth,
  }) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => FinPalWrappedScreen(
          isDark: isDark,
          appLanguage: _appLanguage,
          transactions: transactions,
          budgets: budgets,
          hutangPiutang: _hutangPiutangList,
          totalAssets: _getAccountBalance('all'),
          currentSavings: currentSavings,
          initialMonth: initialMonth ?? DateTime.now(),
        ),
      ),
    );
  }

  Future<void> _showRecurringBillsSheet(NectarTheme colors) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => RecurringBillsScreen(
          isDark: isDark,
          appLanguage: _appLanguage,
          initialRules: _recurringRules,
          userAccounts: userAccounts,
          userCategories: _userCategories,
          existingTransactions: transactions,
          getAccountBalance: _getAccountBalance,
          onRulesChanged: (updatedRules) {
            setState(() {
              _recurringRules = updatedRules;
            });
            _saveRecurringRules();
          },
          onRecordTransaction: _applyManualTransaction,
        ),
      ),
    );
  }

  Future<void> _showSplitBillSheet(NectarTheme colors) async {
    final payload = await Navigator.push<SplitBillSavePayload>(
      context,
      MaterialPageRoute(
        builder: (context) => SplitBillScreen(
          isDark: isDark,
          appLanguage: _appLanguage,
          userAccounts: userAccounts,
          getAccountBalance: _getAccountBalance,
        ),
      ),
    );
    if (payload == null) return;

    setState(() {
      _hutangPiutangList.insertAll(0, payload.debtEntries);
    });
    _saveHutangPiutangList();
    if (payload.walletTransaction != null) {
      _applyManualTransaction(payload.walletTransaction!);
    }

    final isEn = _appLanguage == 'en';
    final count = payload.debtEntries.length;
    final walletNote = payload.walletTransaction != null
        ? (isEn ? ' & Wallet updated' : ' & Wallet diperbarui')
        : '';
    _triggerNotification(
      isEn
          ? 'Split bill saved ($count debt/receivable entries)$walletNote!'
          : 'Split bill tersimpan ($count catatan Hutang/Piutang)$walletNote!',
    );
  }

  void _showHutangPiutangSheet(NectarTheme colors) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HutangPiutangScreen(
          isDark: isDark,
          appLanguage: _appLanguage,
          initialList: _hutangPiutangList,
          userAccounts: userAccounts,
          getAccountBalance: _getAccountBalance,
          onRecordTransaction: _applyManualTransaction,
          onDeleteTransaction: _deleteTransaction,
          onListChanged: (updatedList) {
            setState(() {
              _hutangPiutangList = updatedList;
            });
            _saveHutangPiutangList();
          },
        ),
      ),
    );
  }

  void _showGaleriLampiranSheet(NectarTheme colors) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final withReceipts = transactions.where((tx) => tx.receiptUrl != null && tx.receiptUrl!.isNotEmpty).toList();

        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: colors.border),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colors.textMuted.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Galeri Lampiran Belanja',
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              if (withReceipts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Column(
                      children: [
                        const Text('📂', style: TextStyle(fontSize: 44)),
                        const SizedBox(height: 12),
                        Text(
                          'Belum Ada Lampiran',
                          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Foto resi atau nota yang Anda unggah saat mencatat transaksi akan muncul di sini.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.5,
                  ),
                  child: GridView.builder(
                    shrinkWrap: true,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: withReceipts.length,
                    itemBuilder: (context, idx) {
                      final tx = withReceipts[idx];
                      final isBase64 = tx.receiptUrl!.startsWith('data:image') || !tx.receiptUrl!.contains('/');
                      Widget imageWidget;
                      if (isBase64) {
                        try {
                          final cleanBase64 = tx.receiptUrl!.contains(',') ? tx.receiptUrl!.split(',').last : tx.receiptUrl!;
                          imageWidget = Image.memory(
                            base64Decode(cleanBase64),
                            fit: BoxFit.cover,
                          );
                        } catch (_) {
                          imageWidget = const Icon(Icons.broken_image_rounded);
                        }
                      } else {
                        imageWidget = Image.network(
                          tx.receiptUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_rounded),
                        );
                      }

                      return GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) {
                              return Dialog(
                                backgroundColor: Colors.transparent,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: isBase64
                                          ? Image.memory(base64Decode(tx.receiptUrl!.contains(',') ? tx.receiptUrl!.split(',').last : tx.receiptUrl!))
                                          : Image.network(tx.receiptUrl!),
                                    ),
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: colors.card,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${tx.category} • ${formatFullRupiah(tx.amount)}',
                                        style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              imageWidget,
                              Positioned(
                                bottom: 0,
                                left: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  color: Colors.black.withOpacity(0.5),
                                  child: Text(
                                    tx.category,
                                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _generateGameQuestion() {
    final rand = math.Random();
    final op = rand.nextInt(3); // 0: +, 1: -, 2: *
    int n1, n2, ans;
    String q;
    if (op == 0) {
      n1 = rand.nextInt(50) + 1;
      n2 = rand.nextInt(50) + 1;
      ans = n1 + n2;
      q = '$n1 + $n2 = ?';
    } else if (op == 1) {
      n1 = rand.nextInt(50) + 20;
      n2 = rand.nextInt(n1 - 5) + 1;
      ans = n1 - n2;
      q = '$n1 - $n2 = ?';
    } else {
      n1 = rand.nextInt(9) + 2;
      n2 = rand.nextInt(9) + 2;
      ans = n1 * n2;
      q = '$n1 × $n2 = ?';
    }

    _gameQuestion = q;
    _gameCorrectAnswer = ans;
    _isGameAnswered = false;
    _wasGameAnswerCorrect = false;
    _selectedGameOption = null;

    final opts = <int>{ans};
    while (opts.length < 4) {
      final diff = rand.nextInt(15) - 7;
      final fake = ans + diff;
      if (fake > 0 && fake != ans) {
        opts.add(fake);
      }
    }
    _gameOptions = opts.toList()..shuffle();
  }

  void _showMathGameSheet(NectarTheme colors) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            _gameScore ??= 0;
            _gameStreak ??= 0;
            if (_gameQuestion == null) {
              _generateGameQuestion();
            }

            return Container(
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(color: colors.border),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: colors.textMuted.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Math Brain Trainer 🧠',
                        style: GoogleFonts.outfit(
                          color: colors.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Skor: $_gameScore  🔥 Streak: $_gameStreak',
                        style: GoogleFonts.outfit(
                          color: colors.accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: colors.accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: colors.accent.withValues(alpha: 0.2)),
                    ),
                    child: Center(
                      child: Text(
                        _gameQuestion!,
                        style: GoogleFonts.outfit(
                          color: colors.text,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _isGameAnswered
                        ? (_wasGameAnswerCorrect ? 'Hebat! Jawaban Benar! 🎉' : 'Aduh, salah! Jawaban: $_gameCorrectAnswer 😢')
                        : 'Pilih jawaban yang benar:',
                    style: GoogleFonts.outfit(
                      color: _isGameAnswered
                          ? (_wasGameAnswerCorrect ? colors.green : colors.red)
                          : colors.textSub,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    shrinkWrap: true,
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2.2,
                    children: List.generate(_gameOptions.length, (idx) {
                      final opt = _gameOptions[idx];
                      final isSelected = _selectedGameOption == opt;
                      Color btnColor = colors.elevatedCard;
                      Color txtColor = colors.text;

                      if (_isGameAnswered) {
                        if (opt == _gameCorrectAnswer) {
                          btnColor = colors.green;
                          txtColor = Colors.white;
                        } else if (isSelected) {
                          btnColor = colors.red;
                          txtColor = Colors.white;
                        }
                      } else if (isSelected) {
                        btnColor = colors.accent;
                        txtColor = Colors.white;
                      }

                      return ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: btnColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: isSelected ? Colors.transparent : colors.border),
                          ),
                          elevation: 0,
                        ),
                        onPressed: _isGameAnswered
                            ? null
                            : () {
                                setModalState(() {
                                  _selectedGameOption = opt;
                                  _isGameAnswered = true;
                                  if (opt == _gameCorrectAnswer) {
                                    _gameScore = _gameScore! + 10;
                                    _gameStreak = _gameStreak! + 1;
                                    _wasGameAnswerCorrect = true;
                                  } else {
                                    _gameStreak = 0;
                                    _wasGameAnswerCorrect = false;
                                  }
                                });
                                Future.delayed(const Duration(milliseconds: 1500), () {
                                  if (ctx.mounted) {
                                    setModalState(() {
                                      _generateGameQuestion();
                                    });
                                  }
                                });
                              },
                        child: Text(
                          opt.toString(),
                          style: GoogleFonts.outfit(
                            color: txtColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showBahasaPickerSheet(NectarTheme colors) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isEn = _appLanguage == 'en';
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: colors.border),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colors.textMuted.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isEn ? 'Select Language' : 'Pilih Bahasa',
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                title: Text('Bahasa Indonesia', style: GoogleFonts.outfit(color: colors.text, fontWeight: _appLanguage == 'id' ? FontWeight.bold : FontWeight.normal)),
                trailing: _appLanguage == 'id' ? Icon(Icons.check_rounded, color: colors.accent) : null,
                onTap: () {
                  setState(() => _appLanguage = 'id');
                  _savePreference('finpal_app_language', 'id');
                  Navigator.pop(ctx);
                },
              ),
              Divider(color: colors.border),
              ListTile(
                title: Text('English', style: GoogleFonts.outfit(color: colors.text, fontWeight: _appLanguage == 'en' ? FontWeight.bold : FontWeight.normal)),
                trailing: _appLanguage == 'en' ? Icon(Icons.check_rounded, color: colors.accent) : null,
                onTap: () {
                  setState(() => _appLanguage = 'en');
                  _savePreference('finpal_app_language', 'en');
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMataUangPickerSheet(NectarTheme colors) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isEn = _appLanguage == 'en';
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: colors.border),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colors.textMuted.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isEn ? 'Select Currency' : 'Pilih Mata Uang',
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                title: Text('IDR (Rp) - Rupiah', style: GoogleFonts.outfit(color: colors.text, fontWeight: _appCurrency == 'IDR' ? FontWeight.bold : FontWeight.normal)),
                trailing: _appCurrency == 'IDR' ? Icon(Icons.check_rounded, color: colors.accent) : null,
                onTap: () {
                  setState(() {
                    _appCurrency = 'IDR';
                    globalAppCurrency = 'IDR';
                  });
                  _savePreference('finpal_app_currency', 'IDR');
                  Navigator.pop(ctx);
                },
              ),
              Divider(color: colors.border),
              ListTile(
                title: Text(r'USD ($) - Dollar', style: GoogleFonts.outfit(color: colors.text, fontWeight: _appCurrency == 'USD' ? FontWeight.bold : FontWeight.normal)),
                trailing: _appCurrency == 'USD' ? Icon(Icons.check_rounded, color: colors.accent) : null,
                onTap: () {
                  setState(() {
                    _appCurrency = 'USD';
                    globalAppCurrency = 'USD';
                  });
                  _savePreference('finpal_app_currency', 'USD');
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showExportDataSheet(NectarTheme colors) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isEn = _appLanguage == 'en';
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: colors.border),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colors.textMuted.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isEn ? 'Export Transaction Data' : 'Ekspor Data Transaksi',
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(Icons.content_copy_outlined, color: colors.accent),
                title: Text(isEn ? 'Copy CSV to Clipboard' : 'Salin CSV ke Clipboard', style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600)),
                subtitle: Text(isEn ? 'CSV format containing ${transactions.length} transactions' : 'Format CSV berisi ${transactions.length} transaksi', style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11)),
                onTap: () {
                  Navigator.pop(ctx);
                  final buffer = StringBuffer('ID,Date,Category,Amount,Type,Description\n');
                  for (var t in transactions) {
                    buffer.write('${t.id},${t.date},${t.category},${t.amount},${t.type},"${t.description}"\n');
                  }
                  Clipboard.setData(ClipboardData(text: buffer.toString()));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(isEn ? 'CSV data successfully copied to Clipboard! 📋' : 'Data CSV berhasil disalin ke Clipboard! 📋')),
                  );
                },
              ),
              Divider(color: colors.border),
              ListTile(
                leading: Icon(Icons.picture_as_pdf_outlined, color: colors.red),
                title: Text(isEn ? 'Download PDF Summary' : 'Unduh Ringkasan PDF', style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600)),
                subtitle: Text(isEn ? 'Interactive summary report layout' : 'Simulasi dokumen ringkasan finansial', style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11)),
                onTap: () {
                  Navigator.pop(ctx);
                  _showPDFPreviewDialog(colors);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPreviewRow(String label, String value, NectarTheme colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
          ),
          Text(
            value,
            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewAmountRow(String label, double amount, Color amountColor, NectarTheme colors, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            color: colors.text,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
        Text(
          formatFullRupiah(amount),
          style: GoogleFonts.outfit(
            color: amountColor,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  void _showPDFPreviewDialog(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    final totalExpense = transactions.where((t) => t.type == 'expense').fold(0.0, (sum, t) => sum + t.amount);
    final totalIncome = transactions.where((t) => t.type == 'income').fold(0.0, (sum, t) => sum + t.amount);
    final netFlow = totalIncome - totalExpense;

    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isEn ? 'FINANCIAL REPORT' : 'LAPORAN KEUANGAN',
                              style: GoogleFonts.outfit(
                                color: colors.accent,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                letterSpacing: 1.0,
                              ),
                            ),
                            Text(
                              'FinPal Wallet v2.0',
                              style: GoogleFonts.outfit(
                                color: colors.textMuted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isEn ? 'PDF PREVIEW' : 'PRATINJAU PDF',
                            style: GoogleFonts.outfit(
                              color: colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Divider(color: colors.border, thickness: 1),
                    const SizedBox(height: 12),
                    // Report Metadata
                    _buildPreviewRow(isEn ? 'Date Generated:' : 'Tanggal Cetak:', DateFormat('yyyy-MM-dd').format(DateTime.now()), colors),
                    _buildPreviewRow(isEn ? 'Total Transactions:' : 'Total Transaksi:', '${transactions.length}', colors),
                    _buildPreviewRow(isEn ? 'Status:' : 'Status Dokumen:', isEn ? 'Locally Verified' : 'Terverifikasi Lokal', colors),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.bg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        children: [
                          _buildPreviewAmountRow(isEn ? 'Total Income' : 'Total Pemasukan', totalIncome, colors.green, colors),
                          const SizedBox(height: 8),
                          _buildPreviewAmountRow(isEn ? 'Total Expense' : 'Total Pengeluaran', totalExpense, colors.red, colors),
                          const SizedBox(height: 8),
                          Divider(color: colors.border),
                          const SizedBox(height: 8),
                          _buildPreviewAmountRow(isEn ? 'Net Balance' : 'Saldo Bersih', netFlow, netFlow >= 0 ? colors.accent : colors.red, colors, isBold: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Watermark / Seal
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: colors.accent.withOpacity(0.3), width: 1.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'FINPAL SECURE LOCAL DATA',
                          style: GoogleFonts.outfit(
                            color: colors.accent.withOpacity(0.5),
                            fontWeight: FontWeight.w900,
                            fontSize: 10,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              isEn ? 'Close' : 'Tutup',
                              style: GoogleFonts.outfit(color: colors.textMuted, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colors.accent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isEn ? 'PDF report downloaded successfully!' : 'Laporan PDF berhasil diunduh ke folder Downloads!',
                                  ),
                                ),
                              );
                            },
                            child: Text(
                              isEn ? 'Download' : 'Unduh',
                              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showBackupDataDialog(NectarTheme colors) async {
    final isEn = _appLanguage == 'en';
    try {
      final snap = await _buildCurrentVaultSnapshot();
      final jsonStr = snap.toPrettyJson(sanitizeReceipts: true);
      final fileName = 'finpal-backup-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.json';

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            backgroundColor: colors.card,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Icon(Icons.cloud_upload_rounded, color: colors.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isEn ? 'Backup Data (v2 JSON)' : 'Cadangkan Data (v2 JSON)',
                    style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ],
            ),
            content: Text(
              isEn
                  ? 'Export ${snap.transactions.length} transactions, ${snap.budgets.length} budgets, and ${snap.savingsGoals.length} savings goals into a portable .json file.'
                  : 'Ekspor ${snap.transactions.length} transaksi, ${snap.budgets.length} anggaran, dan ${snap.savingsGoals.length} target tabungan ke file .json portabel.',
              style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isEn ? 'Close' : 'Tutup', style: GoogleFonts.outfit(color: colors.textMuted)),
              ),
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: jsonStr));
                  Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: colors.green,
                        content: Text(isEn ? 'JSON backup copied to clipboard! 📋' : 'Backup JSON disalin ke clipboard! 📋'),
                      ),
                    );
                  }
                },
                child: Text(isEn ? 'Copy JSON' : 'Salin JSON', style: GoogleFonts.outfit(color: colors.accent, fontWeight: FontWeight.w600)),
              ),
              if (supportsDirectJsonFileTransfer)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: colors.accent, foregroundColor: Colors.white),
                  onPressed: () {
                    final ok = downloadJsonFile(fileName, jsonStr);
                    Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: ok ? colors.green : colors.red,
                          content: Text(
                            ok
                                ? (isEn ? 'Downloaded $fileName ✅' : 'Berhasil mengunduh $fileName ✅')
                                : (isEn ? 'Download failed' : 'Gagal mengunduh file'),
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: Text(isEn ? 'Download .json' : 'Unduh .json', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                ),
            ],
          );
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isEn ? 'Failed to backup data: $e' : 'Gagal mencadangkan data: $e')),
        );
      }
    }
  }

  void _showRestoreDataDialog(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    final textCtrl = TextEditingController();
    bool mergeMode = true;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: colors.card,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  Icon(Icons.cloud_download_rounded, color: colors.orange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isEn ? 'Restore Backup' : 'Pulihkan Cadangan',
                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEn
                          ? 'Upload a .json backup file or paste JSON / legacy Base64 backup code:'
                          : 'Pilih file backup .json atau tempel teks JSON / kode Base64 lama:',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    if (supportsDirectJsonFileTransfer) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.accent,
                          side: BorderSide(color: colors.accent.withValues(alpha: 0.5)),
                        ),
                        onPressed: () async {
                          final content = await pickJsonFileContent();
                          if (content != null && content.trim().isNotEmpty) {
                            setDialogState(() {
                              textCtrl.text = content;
                            });
                          }
                        },
                        icon: const Icon(Icons.upload_file_rounded, size: 16),
                        label: Text(
                          isEn ? 'Choose .json File' : 'Pilih File .json',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 12),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: textCtrl,
                      maxLines: 4,
                      style: GoogleFonts.outfit(color: colors.text, fontSize: 11),
                      decoration: InputDecoration(
                        hintText: isEn ? 'Paste .json or Base64 code here...' : 'Tempel JSON atau kode Base64 di sini...',
                        hintStyle: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
                        filled: true,
                        fillColor: colors.elevatedCard,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: colors.border)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: colors.accent,
                      title: Text(
                        isEn ? 'Merge with current data' : 'Gabungkan dengan data saat ini',
                        style: GoogleFonts.outfit(color: colors.text, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        mergeMode
                            ? (isEn ? 'Keeps existing items & avoids duplicates' : 'Menjaga data saat ini tanpa duplikasi')
                            : (isEn ? 'Replaces all local data with backup' : 'Menimpa seluruh data lokal dengan backup'),
                        style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11),
                      ),
                      value: mergeMode,
                      onChanged: (v) => setDialogState(() => mergeMode = v),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(isEn ? 'Cancel' : 'Batal', style: GoogleFonts.outfit(color: colors.textMuted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: colors.accent, foregroundColor: Colors.white),
                  onPressed: () async {
                    final input = textCtrl.text.trim();
                    if (input.isEmpty) return;
                    try {
                      final imported = VaultSnapshot.parseBackupInput(input);
                      final localSnap = await _buildCurrentVaultSnapshot();
                      final resolved = mergeMode
                          ? VaultMergeEngine.resolve(
                              local: localSnap,
                              remote: imported,
                              strategy: VaultMergeStrategy.merge,
                            )
                          : imported;
                      await _applyVaultSnapshot(resolved);
                      _scheduleCloudSync();

                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                      }
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            backgroundColor: colors.green,
                            content: Text(isEn ? 'Backup successfully restored! 🎉' : 'Data berhasil dipulihkan! 🎉'),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            backgroundColor: colors.red,
                            content: Text(isEn ? 'Invalid backup: $e' : 'Backup tidak valid: $e'),
                          ),
                        );
                      }
                    }
                  },
                  child: Text(isEn ? 'Restore' : 'Pulihkan', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================
  // SETTINGS MODALS
  // ==========================================

  Widget _buildAturUlangCard({
    required NectarTheme colors,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: colors.elevatedCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 24,
            ),
          ),
          title: Text(
            title,
            style: GoogleFonts.outfit(
              color: colors.text,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              subtitle,
              style: GoogleFonts.outfit(
                color: colors.textMuted,
                fontSize: 11,
                height: 1.3,
              ),
            ),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: colors.textMuted,
            size: 20,
          ),
        ),
      ),
    );
  }

  void _showAturUlangDataSheet(NectarTheme colors) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isEn = _appLanguage == 'en';
        final titleStr = isEn ? 'Reset Data' : 'Atur Ulang Data';
        final option1Title = isEn ? 'Reset Transaction History' : 'Reset Riwayat Transaksi';
        final option1Sub = isEn 
            ? 'Keep accounts and categories, delete all transactions and budgets.'
            : 'Pertahankan akun dan kategori, hapus semua transaksi dan anggaran.';
        final option2Title = isEn ? 'Reset All Data' : 'Atur Ulang Semua Data';
        final option2Sub = isEn 
            ? 'Delete all transactions, accounts, and categories.'
            : 'Hapus semua transaksi, akun, dan kategori.';

        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: colors.border),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colors.textMuted.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFCE8E6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_rounded,
                      color: Color(0xFFD93025),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    titleStr,
                    style: GoogleFonts.outfit(
                      color: colors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildAturUlangCard(
                colors: colors,
                title: option1Title,
                subtitle: option1Sub,
                icon: Icons.receipt_long_rounded,
                iconBgColor: const Color(0xFFFEF7E0),
                iconColor: const Color(0xFFF9AB00),
                onTap: () {
                  _confirmResetTransactions(colors);
                },
              ),
              _buildAturUlangCard(
                colors: colors,
                title: option2Title,
                subtitle: option2Sub,
                icon: Icons.warning_amber_rounded,
                iconBgColor: const Color(0xFFFCE8E6),
                iconColor: const Color(0xFFD93025),
                onTap: () {
                  _confirmResetAllData(colors);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _confirmResetTransactions(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Circular Orange Icon
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: Color(0xFFF9AB00),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 24),
              // Title
              Text(
                isEn ? 'Reset Transaction History' : 'Reset Riwayat Transaksi',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 16),
              // Description
              Text(
                isEn 
                    ? 'Are you sure you want to delete all transaction history and budgets? This action cannot be undone.'
                    : 'Anda yakin ingin menghapus semua riwayat transaksi dan anggaran? Tindakan ini tidak dapat dibatalkan.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: colors.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),
              // Action Buttons
              Row(
                children: [
                  // Batal Button
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colors.accent, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          isEn ? 'Cancel' : 'Batal',
                          style: GoogleFonts.outfit(
                            color: colors.accent,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Hapus Button
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF9AB00),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            transactions.clear();
                            budgets.clear();
                            currentSavings = 0;
                          });
                          _saveTransactions();
                          _saveBudgets();
                          _savePreference('finpal_current_savings', 0.0);
                          Navigator.pop(ctx); // Close dialog
                          Navigator.pop(context); // Close bottom sheet
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isEn ? 'Transaction history and budgets cleared.' : 'Riwayat transaksi dan anggaran telah di-reset.',
                              ),
                            ),
                          );
                        },
                        child: Text(
                          isEn ? 'Delete' : 'Hapus',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmResetAllData(NectarTheme colors) {
    final isEn = _appLanguage == 'en';
    final textController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final isConfirmEnabled = textController.text.trim() == 'RESET';

            return Dialog(
              backgroundColor: colors.card,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Circular Red Warning Icon
                    Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        color: Color(0xFFD93025),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.warning_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Title (Red)
                    Text(
                      isEn ? 'Are you sure?' : 'Apakah Anda yakin?',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        color: const Color(0xFFD93025),
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Description
                    Text(
                      isEn 
                          ? 'This action will delete ALL your data permanently and cannot be undone. This includes all transactions, budgets, accounts, and categories you have created.'
                          : 'Tindakan ini akan menghapus SEMUA data Anda secara permanen dan tidak dapat dibatalkan. Ini termasuk semua transaksi, anggaran, akun, dan kategori yang telah Anda buat.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        color: colors.textMuted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // "To proceed, type RESET below."
                    Text(
                      isEn ? "To proceed, type 'RESET' below." : "Untuk melanjutkan, ketik 'RESET' di bawah ini.",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Text Field
                    TextField(
                      controller: textController,
                      textAlign: TextAlign.center,
                      textCapitalization: TextCapitalization.characters,
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: 'RESET',
                        hintStyle: GoogleFonts.outfit(
                          color: colors.textMuted.withValues(alpha: 0.4),
                          fontWeight: FontWeight.w600,
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        filled: true,
                        fillColor: colors.elevatedCard,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFD93025)),
                        ),
                      ),
                      onChanged: (val) {
                        setDialogState(() {});
                      },
                    ),
                    const SizedBox(height: 24),
                    // Action Buttons
                    Row(
                      children: [
                        // Batal Button
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: colors.accent, width: 1.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(
                                isEn ? 'Cancel' : 'Batal',
                                style: GoogleFonts.outfit(
                                  color: colors.accent,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Ya, Saya Mengerti Button
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD93025),
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: const Color(0xFFD93025).withValues(alpha: 0.4),
                                disabledForegroundColor: Colors.white.withValues(alpha: 0.6),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: isConfirmEnabled
                                  ? () async {
                                      setState(() {
                                        transactions.clear();
                                        budgets.clear();
                                        currentSavings = 0;
                                        _setDefaultCategories();
                                        _setDefaultAccounts();
                                        _hutangPiutangList.clear();
                                        _recurringRules.clear();
                                        _gamificationState = GamificationState.empty;
                                        _isBalanceHidden = false;
                                        globalPrivacyMask = false;
                                        _pinLockConfig = PinLockConfig.disabled;
                                        _isPinLocked = false;
                                      });
                                      await _saveTransactions();
                                      await _saveBudgets();
                                      await _saveCategories();
                                      await _saveAccounts();
                                      await _saveHutangPiutangList();
                                      await _saveRecurringRules();
                                      await _saveGamificationState();
                                      await _savePreference('finpal_current_savings', 0.0);

                                      final prefs = await SharedPreferences.getInstance();
                                      await prefs.remove('finpal_savings_goals');
                                      await prefs.remove('finpal_pin_lock_config');
                                      await prefs.remove('finpal_privacy_mode');

                                      if (!mounted) return;
                                      if (ctx.mounted) {
                                        Navigator.pop(ctx); // Close dialog
                                      }
                                      Navigator.pop(context); // Close bottom sheet
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            isEn 
                                                ? 'All app data has been reset to defaults.'
                                                : 'Semua data aplikasi telah di-reset ke setelan awal.',
                                          ),
                                        ),
                                      );
                                    }
                                  : null,
                              child: Text(
                                isEn ? 'Yes, I Understand' : 'Ya, Saya Mengerti',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFabMenuOverlay(NectarTheme colors) {
    final isEn = _appLanguage == 'en';

    final bgOpacity = Tween<double>(begin: 0.0, end: 0.65).animate(
      CurvedAnimation(
        parent: _fabAnimCtrl,
        curve: const Interval(0.0, 0.5, curve: Curves.easeInOut),
      ),
    );

    return Positioned.fill(
      child: GestureDetector(
        onTap: () => _toggleFabMenu(false),
        child: AnimatedBuilder(
          animation: _fabAnimCtrl,
          builder: (ctx, childWidget) {
            return Container(
              color: Colors.black.withOpacity(bgOpacity.value),
              child: childWidget,
            );
          },
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned(
                bottom: 104, // Perfectly sits above the centerDocked FAB
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildAnimatedOption(
                      delayStart: 0.25,
                      child: _buildFabOption(
                        label: isEn ? 'Income' : 'Pemasukan',
                        icon: Icons.add,
                        color: colors.green,
                        onTap: () {
                          _toggleFabMenu(false);
                          _openTambahTransaksiScreen(type: 'income');
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildAnimatedOption(
                      delayStart: 0.125,
                      child: _buildFabOption(
                        label: isEn ? 'Expense' : 'Pengeluaran',
                        icon: Icons.remove,
                        color: colors.red,
                        onTap: () {
                          _toggleFabMenu(false);
                          _openTambahTransaksiScreen(type: 'expense');
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildAnimatedOption(
                      delayStart: 0.0,
                      child: _buildFabOption(
                        label: isEn ? 'Transfer' : 'Transfer',
                        icon: Icons.upload_rounded,
                        color: Colors.blue,
                        onTap: () {
                          _toggleFabMenu(false);
                          _openTambahTransaksiScreen(type: 'transfer');
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedOption({
    required Widget child,
    required double delayStart,
  }) {
    final fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _fabAnimCtrl,
        curve: Interval(delayStart, math.min(1.0, delayStart + 0.6), curve: Curves.easeOut),
      ),
    );
    final slideAnim = Tween<double>(begin: 60.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _fabAnimCtrl,
        curve: Interval(delayStart, math.min(1.0, delayStart + 0.6), curve: Curves.easeOutBack),
      ),
    );

    return AnimatedBuilder(
      animation: _fabAnimCtrl,
      builder: (ctx, childWidget) {
        return Opacity(
          opacity: fadeAnim.value,
          child: Transform.translate(
            offset: Offset(0, slideAnim.value),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }

  Widget _buildFabOption({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 300,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 6, offset: const Offset(0, 3)),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            Positioned(
              right: 186,
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2)),
                    ],
                  ),
                  child: Text(
                    label,
                    style: GoogleFonts.outfit(
                      color: Colors.black,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openTambahTransaksiScreen({required String type}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TambahTransaksiScreen(
          isDark: isDark,
          appLanguage: _appLanguage,
          userAccounts: userAccounts,
          userCategories: _userCategories,
          initialType: type,
          activeAccountId: _selectedAccountId,
          onSave: (tx) {
            _applyManualTransaction(tx);
            if (tx.type == 'expense' && tx.date == DateFormat('yyyy-MM-dd').format(DateTime.now())) {
              _checkSpendingAndAlert(tx.amount);
            }
          },
        ),
      ),
    );
  }
}

// ==========================================
// CUSTOM PAINTERS
// ==========================================
