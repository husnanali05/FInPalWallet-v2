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

import 'package:http/http.dart' as http;

import 'package:image_picker/image_picker.dart';

import 'package:intl/intl.dart' hide TextDirection;

import 'package:intl/date_symbol_data_local.dart';

import 'package:shared_preferences/shared_preferences.dart';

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

        bottomSheetTheme: const BottomSheetThemeData(

          constraints: BoxConstraints(maxWidth: 480),

        ),

      ),

      home: const MainChassis(),

    );

  }

}



// ==========================================

// MODELS

// ==========================================



class Transaction {

  final String id;

  final String date;

  final String category;

  final double amount;

  final String description;

  final String type; // 'expense' | 'income' | 'transfer'

  final String? slangComment;

  final String? receiptUrl;

  final String? accountId;

  final String? transferToAccountId;

  final bool excludeFromReports;

  final String? time;



  Transaction({

    required this.id,

    required this.date,

    required this.category,

    required this.amount,

    required this.description,

    required this.type,

    this.slangComment,

    this.receiptUrl,

    this.accountId,

    this.transferToAccountId,

    this.excludeFromReports = false,

    this.time,

  });



  Map<String, dynamic> toJson() => {

        'id': id,

        'date': date,

        'category': category,

        'amount': amount,

        'description': description,

        'type': type,

        'slangComment': slangComment,

        'receiptUrl': receiptUrl,

        'accountId': accountId,

        'transferToAccountId': transferToAccountId,

        'excludeFromReports': excludeFromReports,

        'time': time,

      };



  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(

        id: json['id'] as String,

        date: json['date'] as String,

        category: json['category'] as String,

        amount: (json['amount'] as num).toDouble(),

        description: json['description'] as String,

        type: json['type'] as String,

        slangComment: json['slangComment'] as String?,

        receiptUrl: json['receiptUrl'] as String?,

        accountId: json['accountId'] as String?,

        transferToAccountId: json['transferToAccountId'] as String?,

        excludeFromReports: json['excludeFromReports'] as bool? ?? false,

        time: json['time'] as String?,

      );

}



class ChatMessage {

  final String id;

  final String sender; // 'user' | 'finpal'

  final String text;

  final String timestamp;

  final String? imageUrl;

  final Transaction? extractedTransaction;



  ChatMessage({

    required this.id,

    required this.sender,

    required this.text,

    required this.timestamp,

    this.imageUrl,

    this.extractedTransaction,

  });



  Map<String, dynamic> toJson() => {
        'id': id,
        'sender': sender,
        'text': text,
        'timestamp': timestamp,
        // Deliberately omitting imageUrl to prevent base64 strings from crashing SharedPreferences 5MB limit

        'extractedTransaction': extractedTransaction?.toJson(),

      };



  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(

        id: json['id'] as String,

        sender: json['sender'] as String,

        text: json['text'] as String,

        timestamp: json['timestamp'] as String,

        imageUrl: json['imageUrl'] as String?,

        extractedTransaction: json['extractedTransaction'] != null

            ? Transaction.fromJson(

                json['extractedTransaction'] as Map<String, dynamic>)

            : null,

      );

}



// FinAccount — user-managed wallet account

class FinAccount {

  final String id;

  String name;

  double balance;

  int? iconCodePoint;

  String? iconFontFamily;

  String? emoji;

  String? customIconBase64;



  FinAccount({

    required this.id,

    required this.name,

    required this.balance,

    this.iconCodePoint,

    this.iconFontFamily,

    this.emoji,

    this.customIconBase64,

  });



  Map<String, dynamic> toJson() => {

        'id': id,

        'name': name,

        'balance': balance,

        'iconCodePoint': iconCodePoint,

        'iconFontFamily': iconFontFamily,

        'emoji': emoji,

        'customIconBase64': customIconBase64,

      };



  factory FinAccount.fromJson(Map<String, dynamic> j) => FinAccount(

        id: j['id'] as String,

        name: j['name'] as String,

        balance: (j['balance'] as num).toDouble(),

        iconCodePoint: j['iconCodePoint'] as int?,

        iconFontFamily: j['iconFontFamily'] as String?,

        emoji: j['emoji'] as String?,

        customIconBase64: j['customIconBase64'] as String?,

      );

}



Widget _buildAccountIconHelper(FinAccount acc, {required NectarTheme colors, double size = 18}) {

  if (acc.customIconBase64 != null && acc.customIconBase64!.isNotEmpty) {

    try {

      final bytes = base64Decode(acc.customIconBase64!);

      return Image.memory(

        bytes,

        width: size * 1.2,

        height: size * 1.2,

        fit: BoxFit.contain,

      );

    } catch (_) {}

  }

  if (acc.iconCodePoint != null) {

    return Icon(

      IconData(acc.iconCodePoint!, fontFamily: acc.iconFontFamily ?? 'MaterialIcons'),

      color: colors.accent,

      size: size,

    );

  }

  if (acc.emoji != null && acc.emoji!.isNotEmpty) {

    return Text(

      acc.emoji!,

      style: TextStyle(fontSize: size),

    );

  }

  return Icon(

    Icons.account_balance_wallet_rounded,

    color: colors.accent,

    size: size,

  );

}



class Budget {

  final String id;

  final String category;

  double amount;

  final String period; // Format: "Mei 2026"



  Budget({

    required this.id,

    required this.category,

    required this.amount,

    required this.period,

  });



  Map<String, dynamic> toJson() => {

        'id': id,

        'category': category,

        'amount': amount,

        'period': period,

      };



  factory Budget.fromJson(Map<String, dynamic> json) => Budget(

        id: json['id'] as String,

        category: json['category'] as String,

        amount: (json['amount'] as num).toDouble(),

        period: json['period'] as String,

      );

}



class SavingsHistoryLog {

  final String id;

  final double amount; // positive for deposit, negative for withdrawal

  final DateTime date;

  final String? accountName;

  final String? note;



  SavingsHistoryLog({

    required this.id,

    required this.amount,

    required this.date,

    this.accountName,

    this.note,

  });



  Map<String, dynamic> toJson() => {

        'id': id,

        'amount': amount,

        'date': date.toIso8601String(),

        'accountName': accountName,

        'note': note,

      };



  factory SavingsHistoryLog.fromJson(Map<String, dynamic> j) => SavingsHistoryLog(

        id: j['id'] as String,

        amount: (j['amount'] as num).toDouble(),

        date: DateTime.parse(j['date'] as String),

        accountName: j['accountName'] as String?,

        note: j['note'] as String?,

      );

}



class SavingsGoal {

  final String id;

  String name;

  double targetAmount;

  double currentAmount;

  DateTime? targetDate;

  int? iconCodePoint;

  String? iconFontFamily;

  String? emoji;

  String? note;

  List<SavingsHistoryLog> history;



  SavingsGoal({

    required this.id,

    required this.name,

    required this.targetAmount,

    required this.currentAmount,

    this.targetDate,

    this.iconCodePoint,

    this.iconFontFamily,

    this.emoji,

    this.note,

    required this.history,

  });



  Map<String, dynamic> toJson() => {

        'id': id,

        'name': name,

        'targetAmount': targetAmount,

        'currentAmount': currentAmount,

        'targetDate': targetDate?.toIso8601String(),

        'iconCodePoint': iconCodePoint,

        'iconFontFamily': iconFontFamily,

        'emoji': emoji,

        'note': note,

        'history': history.map((e) => e.toJson()).toList(),

      };



  factory SavingsGoal.fromJson(Map<String, dynamic> j) => SavingsGoal(

        id: j['id'] as String,

        name: j['name'] as String,

        targetAmount: (j['targetAmount'] as num).toDouble(),

        currentAmount: (j['currentAmount'] as num).toDouble(),

        targetDate: j['targetDate'] == null ? null : DateTime.parse(j['targetDate'] as String),

        iconCodePoint: j['iconCodePoint'] as int?,

        iconFontFamily: j['iconFontFamily'] as String?,

        emoji: j['emoji'] as String?,

        note: j['note'] as String?,

        history: j['history'] == null

            ? []

            : (j['history'] as List).map((e) => SavingsHistoryLog.fromJson(e as Map<String, dynamic>)).toList(),

      );

}



const budgetCategories = [

  {'key': 'Food', 'label': 'Makanan', 'emoji': '🍜'},

  {'key': 'Transport', 'label': 'Transportasi', 'emoji': '🚌'},

  {'key': 'Shopping', 'label': 'Belanja', 'emoji': '🛍️'},

  {'key': 'Entertainment', 'label': 'Hiburan', 'emoji': '🎮'},

  {'key': 'Fashion', 'label': 'Fashion', 'emoji': '👗'},

  {'key': 'Tech', 'label': 'Teknologi', 'emoji': '💻'},

  {'key': 'Savings', 'label': 'Tabungan', 'emoji': '🐖'},

  {'key': 'Health', 'label': 'Kesehatan', 'emoji': '🏥'},

];





// ==========================================

// NECTAR THEME — Premium Midnight Design System

// ==========================================



class NectarTheme {

  final bool isDark;

  final double? animValue;

  final bool? targetIsDark;



  NectarTheme(this.isDark, {this.animValue, this.targetIsDark});



  Color _lerp(Color cDark, Color cLight) {

    if (animValue != null && targetIsDark != null) {

      final oldIsDark = isDark;

      final newIsDark = targetIsDark!;

      final oldColor = oldIsDark ? cDark : cLight;

      final newColor = newIsDark ? cDark : cLight;

      return Color.lerp(oldColor, newColor, animValue!)!;

    }

    return isDark ? cDark : cLight;

  }



  Color lerpColor(Color cDark, Color cLight) => _lerp(cDark, cLight);



  // Surfaces
  Color get bg => _lerp(const Color(0xFF0D0E15), const Color(0xFFF4F6F9));
  Color get card => _lerp(const Color(0xFF141620), const Color(0xFFFFFFFF));
  Color get elevatedCard => _lerp(const Color(0xFF1C1E2B), const Color(0xFFE9EDF5));
  Color get subBg => _lerp(const Color(0xFF10121A), const Color(0xFFF0F3F7));

  // Typography
  Color get text => _lerp(const Color(0xFFF1F5F9), const Color(0xFF0F172A));
  Color get textSub => _lerp(const Color(0xFF94A3B8), const Color(0xFF475569));
  Color get textMuted => _lerp(const Color(0xFF4B5563), const Color(0xFF9CA3AF));

  // Semantic — Cyber-Pastel vibe
  Color get green => const Color(0xFF10B981);   // vibrant emerald
  Color get red => const Color(0xFFFF4757);      // vibrant coral red
  Color get accent => const Color(0xFF7C3AED);   // vibrant violet
  Color get accentLight => const Color(0xFFA78BFA);
  Color get amber => const Color(0xFFF59E0B);    // vibrant amber

  // Structure
  Color get border => _lerp(const Color(0xFF24283B), const Color(0xFFE2E8F0));
  Color get divider => _lerp(const Color(0xFF1E2132), const Color(0xFFE2E8F0));



  // Legacy compatibility for painters

  Color get pink => red;

  Color get cyan => accentLight;

  Color get purple => accent;

  Color get yellow => amber;

  Color get orange => const Color(0xFFF97316);

}



// ==========================================

// FORMATTERS & HELPERS

// ==========================================



String globalAppCurrency = 'IDR';



String formatRupiah(double val) {

  if (globalAppCurrency == 'USD') {

    if (val >= 1000000) {

      return '\$${(val / 1000000).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}M';

    }

    if (val >= 1000) return '\$${(val / 1000).toStringAsFixed(0)}K';

    return '\$${val.toStringAsFixed(0)}';

  }

  if (val >= 1000000) {

    return '${(val / 1000000).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}jt';

  }

  if (val >= 1000) return '${(val / 1000).toStringAsFixed(0)}k';

  return val.toStringAsFixed(0);

}



String formatFullRupiah(double val) {

  if (globalAppCurrency == 'USD') {

    final formatter =

        NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2);

    return formatter.format(val);

  }

  final formatter =

      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  return formatter.format(val);

}



List<Map<String, dynamic>> globalUserCategories = [];



String getCategoryEmoji(String category) {

  try {

    final match = globalUserCategories.firstWhere(

      (c) => c['key'].toString().toLowerCase() == category.toLowerCase() ||

             c['name'].toString().toLowerCase() == category.toLowerCase(),

      orElse: () => {},

    );

    if (match.isNotEmpty && match['emoji'] != null) {

      return match['emoji'] as String;

    }

  } catch (_) {}



  switch (category.toLowerCase()) {

    case 'semua pengeluaran':

      return '📊';

    case 'semua pemasukan':

      return '💰';

    case 'food':

      return '🍜';

    case 'fashion':

      return '👗';

    case 'entertainment':

      return '🎮';

    case 'transport':

      return '🚌';

    case 'tech':

      return '💻';

    case 'shopping':

      return '🛍️';

    case 'savings':

      return '🐖';

    case 'health':

      return '🏥';

    case 'income':

      return '💰';

    default:

      return '💳';

  }

}



class CategoryIconWidget extends StatelessWidget {

  final String categoryName;

  final double size;

  final Color? color;

  final double? fontSize;



  const CategoryIconWidget({

    super.key,

    required this.categoryName,

    this.size = 24,

    this.color,

    this.fontSize,

  });



  @override

  Widget build(BuildContext context) {

    Map<String, dynamic>? match;

    try {

      match = globalUserCategories.firstWhere(

        (c) => c['key'].toString().toLowerCase() == categoryName.toLowerCase() ||

               c['name'].toString().toLowerCase() == categoryName.toLowerCase(),

        orElse: () => {},

      );

    } catch (_) {}



    if (match != null && match.isNotEmpty) {

      final customIconBase64 = match['customIconBase64'] as String?;

      if (customIconBase64 != null && customIconBase64.isNotEmpty) {

        return ClipRRect(

          borderRadius: BorderRadius.circular(size * 0.2),

          child: Image.memory(

            base64Decode(customIconBase64),

            width: size,

            height: size,

            fit: BoxFit.cover,

          ),

        );

      }



      if (match['iconCodePoint'] != null) {

        final iconData = IconData(

          match['iconCodePoint'] as int,

          fontFamily: (match['iconFontFamily'] as String?) ?? 'MaterialIcons',

        );

        Color iconColor = color ?? const Color(0xFFFF4757);

        if (color == null) {

          final type = (match['type'] as String?) ?? 'expense';

          if (type == 'income') {

            iconColor = const Color(0xFF00D68F);

          } else if (type == 'both') {

            iconColor = const Color(0xFF1A73E8);

          } else {

            iconColor = const Color(0xFFFF4757);

          }

        }

        return Icon(

          iconData,

          size: size,

          color: iconColor,

        );

      }



      final emoji = match['emoji'] as String?;

      if (emoji != null && emoji.isNotEmpty) {

        return Text(

          emoji,

          style: TextStyle(fontSize: fontSize ?? (size * 0.8)),

        );

      }

    }



    // Default fallback icons based on default categories

    IconData? defaultIcon;

    String? defaultEmoji;



    switch (categoryName.toLowerCase()) {

      case 'semua pengeluaran':

        defaultEmoji = '📊';

        break;

      case 'semua pemasukan':

        defaultEmoji = '💰';

        break;

      case 'food':

        defaultIcon = Icons.restaurant_rounded;

        break;

      case 'fashion':

        defaultIcon = Icons.checkroom_rounded;

        break;

      case 'entertainment':

        defaultIcon = Icons.sports_esports_rounded;

        break;

      case 'transport':

        defaultIcon = Icons.directions_car_rounded;

        break;

      case 'tech':

        defaultIcon = Icons.computer_rounded;

        break;

      case 'shopping':

        defaultIcon = Icons.shopping_bag_rounded;

        break;

      case 'savings':

        defaultIcon = Icons.savings_rounded;

        break;

      case 'health':

        defaultIcon = Icons.favorite_rounded;

        break;

      case 'income':

        defaultEmoji = '💰';

        break;

    }



    if (defaultIcon != null) {

      Color iconColor = color ?? const Color(0xFFFF4757);

      if (color == null) {

        if (categoryName.toLowerCase() == 'income' || categoryName.toLowerCase() == 'semua pemasukan') {

          iconColor = const Color(0xFF00D68F);

        } else {

          iconColor = const Color(0xFFFF4757);

        }

      }

      return Icon(

        defaultIcon,

        size: size,

        color: iconColor,

      );

    }



    return Text(

      defaultEmoji ?? getCategoryEmoji(categoryName),

      style: TextStyle(fontSize: fontSize ?? (size * 0.8)),

    );

  }

}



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

  bool slayMode = false;

  double dailySpendingGoal = 0.0;

  double warningThresholdPercent = 80;

  bool showWarningThreshold = true;

  double monthlyBudgetLimit = 0.0;

  String savingsNote = '';



  // Account balances

  double cashBalance = 0.0;

  double bankBalance = 0.0;

  double eWalletBalance = 0.0;



  // API config

  String baseServerUrl = 'http://10.0.2.2:3000';



  // Temporary UI states

  bool isProcessingChat = false;

  bool isLoadingCritique = false;

  List<String> cachedCritiques = [];

  String? critiqueError;



  // Controllers

  final TextEditingController _chatController = TextEditingController();

  final ScrollController _chatScrollController = ScrollController();

  XFile? _selectedImage;

  String? _selectedImageBase64;

  String? _selectedImageMime;



  // Navigation

  int _currentTab = 0;

  late PageController _pageController;



  // Notifications

  String? _mockNotificationMessage;

  bool _showNotificationBanner = false;







  // ── NEW: Balance visibility

  bool _isBalanceHidden = false;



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



  // Hutang Piutang State

  List<Map<String, dynamic>> _hutangPiutangList = [

    {'id': 'hp-1', 'friend': 'Budi', 'amount': 150000.0, 'type': 'piutang', 'note': 'Beli makan siang', 'date': '2026-06-10'},

    {'id': 'hp-2', 'friend': 'Ani', 'amount': 100000.0, 'type': 'piutang', 'note': 'Patungan kado ultah', 'date': '2026-06-08'},

    {'id': 'hp-3', 'friend': 'Candra', 'amount': 50000.0, 'type': 'hutang', 'note': 'Bayar bensin ojol', 'date': '2026-06-09'},

  ];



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

      onError: (val) => print('onSpeechError: $val'),

      onStatus: (val) => print('onSpeechStatus: $val'),

    );

    if (mounted) setState(() {});

  }



  @override

  void dispose() {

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

      slayMode = prefs.getBool('finpal_slay_mode') ?? false;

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

    });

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

      ChatMessage(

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

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(

        'finpal_txs',

        jsonEncode(

            transactions.map((e) => e.toJson()).toList()));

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

  }



  Future<void> _saveHutangPiutangList() async {

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(

        'finpal_hutang_piutang', jsonEncode(_hutangPiutangList));

  }



  Future<void> _saveAccounts() async {

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('finpal_user_accounts',

        jsonEncode(userAccounts.map((a) => a.toJson()).toList()));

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

      final tx = transactions.firstWhere((t) => t.id == id);

      if (tx.type == 'income' && tx.category == 'Savings') {

        currentSavings = math.max(0, currentSavings - tx.amount);

        _savePreference('finpal_current_savings', currentSavings);

      }

      transactions.removeWhere((t) => t.id == id);

    });

    _saveTransactions();

    _triggerCritiqueRefresh();

  }



  // ── Update existing transaction (for edit feature)
  void _updateTransaction(Transaction updated) {
    _updateChatState(() {
      final idx = transactions.indexWhere((t) => t.id == updated.id);
      if (idx != -1) {
        transactions[idx] = updated;
      }
    });
    _saveTransactions();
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

    if (todayExpenses > dailyLimit) {

      _triggerNotification(

          '🚨 Daily limit exceeded! Spent ${formatRupiah(todayExpenses)} of ${formatRupiah(dailyLimit)} limit.');

    } else if (todayExpenses > dailySpendingGoal) {

      _triggerNotification(

          '⚠️ Spending goal breached! ${formatRupiah(todayExpenses)} spent vs ${formatRupiah(dailySpendingGoal)} goal.');

    } else if (showWarningThreshold &&

        todayExpenses >=

            dailySpendingGoal * (warningThresholdPercent / 100)) {

      _triggerNotification(

          '💡 ${warningThresholdPercent.toInt()}% of daily goal reached. ${formatRupiah(dailySpendingGoal - todayExpenses)} remaining.');

    }

  }



  void _applyManualTransaction(Transaction tx) {

    _updateChatState(() {

      if (transactions.any((t) => t.id == tx.id)) return;

      transactions.insert(0, tx);

      if (tx.type == 'income') {

        currentSavings += tx.amount;

        _savePreference('finpal_current_savings', currentSavings);

      } else if (tx.type == 'expense' && tx.date == DateFormat('yyyy-MM-dd').format(DateTime.now())) {

        _checkSpendingAndAlert(tx.amount);

      }

    });

    _saveTransactions();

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
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );

      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();

      final base64String = base64Encode(bytes);

      final ext = pickedFile.path.split('.').last.toLowerCase();

      String mime = 'image/jpeg';

      if (ext == 'png') mime = 'image/png';

      if (ext == 'gif') mime = 'image/gif';

      _updateChatState(() {

        _selectedImage = pickedFile;

        _selectedImageBase64 = base64String;

        _selectedImageMime = mime;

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

      Transaction? extTx;

      final bool hasImage = userMsg.imageUrl != null;
      final double amount = (responseBody['amount'] as num?)?.toDouble() ?? 0.0;

      if (amount > 0 || hasImage) {
        extTx = Transaction(
          id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
          date: responseBody['date'] ?? DateFormat('yyyy-MM-dd').format(DateTime.now()),
          category: responseBody['category'] ?? 'Others',
          amount: amount,
          description: responseBody['description'] != null && responseBody['description'].toString().trim().isNotEmpty
              ? responseBody['description']
              : (hasImage ? 'Scan Struk / Receipt' : 'Transaction'),
          type: responseBody['type'] ?? 'expense',
          accountId: _selectedAccountId == 'all'
              ? (userAccounts.isNotEmpty ? userAccounts.first.id : 'bank')
              : _selectedAccountId,
          slangComment: responseBody['slangExplanation'] ?? (hasImage && amount == 0 ? 'Gagal memproses struk secara otomatis, bestie. 💀 Silakan klik Edit untuk mengisi nominal secara manual!' : ''),
          receiptUrl: userMsg.imageUrl,
        );
      }

      final finpalMsg = ChatMessage(
        id: 'finpal-msg-${DateTime.now().millisecondsSinceEpoch}',
        sender: 'finpal',
        text: responseBody['reply'] ?? 'Got it!',
        timestamp: DateFormat('hh:mm a').format(DateTime.now()),
        extractedTransaction: extTx,
      );

      _updateChatState(() {
        messages.add(finpalMsg);
        if (extTx != null) {
          pendingTransactions[finpalMsg.id] = extTx;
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
    String effectivePrompt = prompt;

    if (fullDataUri != null && fullDataUri.isNotEmpty) {
      // User uploaded a receipt/photo
      if (prompt.isEmpty || prompt.startsWith('Processed receipt:')) {
        // No text provided alongside the image — ask Llama Vision to extract everything
        effectivePrompt =
            'Analyze this receipt/struk image and extract the transaction details (date, category, amount, description). If the total amount is visible, extract it and set the type to "expense". If you cannot find the amount, set it to 0.';
      } else {
        // User provided text + image
        effectivePrompt =
            '$prompt. Please analyze the attached receipt/struk image to verify or extract the details (date, category, amount, description).';
      }
    }

    return await _queryLlamaDirectly(effectivePrompt, imageUrl: fullDataUri);
  }



  Future<void> _fetchAICritique() async {

    setState(() {

      isLoadingCritique = true;

      critiqueError = null;

    });

    final double totalExpenses = transactions

        .where((t) =>

            t.type == 'expense' && t.date == DateFormat('yyyy-MM-dd').format(DateTime.now()))

        .fold(0, (sum, t) => sum + t.amount);

    final Map<String, double> categoriesMap = {};

    for (var t in transactions.where((t) => t.type == 'expense')) {

      categoriesMap[t.category] =

          (categoriesMap[t.category] ?? 0) + t.amount;

    }

    String topCategory = 'None';

    double topCategoryAmount = 0;

    categoriesMap.forEach((key, value) {

      if (value > topCategoryAmount) {

        topCategory = key;

        topCategoryAmount = value;

      }

    });

    try {

      final responseBody = await _callCritiqueEndpoint(

        topCategory: topCategory,

        topCategoryAmount: topCategoryAmount,

        totalExpenses: totalExpenses,

        totalSavings: currentSavings,

        savingsTarget: savingsTarget,

        daysSinceLastSaving: 99,

      );

      final List<dynamic>? critiquesJson =

          responseBody['critiques'] as List<dynamic>?;

      if (critiquesJson != null && critiquesJson.isNotEmpty) {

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

      setState(() => isLoadingCritique = false);

    }

  }



  Future<Map<String, dynamic>> _callCritiqueEndpoint({
    required String topCategory,
    required double topCategoryAmount,
    required double totalExpenses,
    required double totalSavings,
    required double savingsTarget,
    required int daysSinceLastSaving,
  }) async {
    return await _queryLlamaCritiqueDirectly(
      topCategory: topCategory,
      topCategoryAmount: topCategoryAmount,
      totalExpenses: totalExpenses,
      totalSavings: totalSavings,
      savingsTarget: savingsTarget,
      daysSinceLastSaving: daysSinceLastSaving,
    );
  }



  // ==========================================
  // LLAMA 3.2 API — via Express proxy /api/llama/chat
  // (Avoids browser CORS when running as Flutter web)
  // ==========================================

  Future<Map<String, dynamic>> _queryLlamaDirectly(String userText, {String? imageUrl}) async {
    final String baseUrl = Uri.base.origin.startsWith('http') ? Uri.base.origin : 'http://localhost:3000';
    final String llamaUrl = '$baseUrl/api/llama/chat';
    const modelName = 'meta-llama/Llama-3.2-11B-Vision-Instruct';
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // English system prompt — Llama 3.2 vision follows instructions better
    final systemPrompt = slayMode
        ? '''You are FIN-PAL in SLAY MODE — a savage, sarcastic Gen Z finance assistant.

You MUST ALWAYS respond with ONLY a valid JSON object. No extra text before or after JSON.

JSON format (all fields required):
{"date":"YYYY-MM-DD","category":"Food","amount":0,"description":"","type":"expense","slangExplanation":"","reply":""}

Rules:
- If user mentions spending/income or uploads a receipt: extract the transaction details.
  - "75k" = 75000, "200k" = 200000, "1.5jt" = 1500000, "30ribu" = 30000
  - category must be one of: Food, Fashion, Entertainment, Transport, Tech, Shopping, Income, Others
  - type = "expense" for spending, "income" for money received
- If just chatting (no transaction/amount and no receipt): set amount to 0, category to "Others"
- reply and slangExplanation must be written in savage sarcastic Indonesian Gen-Z Indoglish (mix EN+ID slang)
- Today's date is $today

Example 1 — Transaction:
User: "jajan sate 75k"
Response: {"date":"$today","category":"Food","amount":75000,"description":"Sate snack","type":"expense","slangExplanation":"75k demi sate? Bestie sedang menjalankan glowing but bankrupt era 💀","reply":"OMG 75k buat sate lagi bestie? Pocket literally screaming. Tapi sate hits different sih! 🍢💸"}

Example 2 — Income:
User: "dapat gaji 5jt"
Response: {"date":"$today","category":"Income","amount":5000000,"description":"Monthly salary","type":"income","slangExplanation":"Finally cuan masuk! Tapi jangan langsung dihabisin ya bestie 💀","reply":"Gaskeun! 5jt masuk, jangan sampai habis dalam 3 hari ya bestie! 📈💅"}

Example 3 — Chat only:
User: "halo"
Response: {"date":"$today","category":"Others","amount":0,"description":"Chat","type":"expense","slangExplanation":"User cuma mau ngobrol, financially surviving we hope 💀","reply":"Haloo bestie! Mau cerita pengeluaran hari ini? Jangan sampe lupa catat ya, financial glow up dimulai dari sini! 💸✨"}'''
        : '''You are FIN-PAL — a friendly, witty Gen Z personal finance assistant.

You MUST ALWAYS respond with ONLY a valid JSON object. No extra text before or after JSON.

JSON format (all fields required):
{"date":"YYYY-MM-DD","category":"Food","amount":0,"description":"","type":"expense","slangExplanation":"","reply":""}

Rules:
- If user mentions spending/income or uploads a receipt: extract the transaction details.
  - "75k" = 75000, "200k" = 200000, "1.5jt" = 1500000, "30ribu" = 30000
  - category must be one of: Food, Fashion, Entertainment, Transport, Tech, Shopping, Income, Others
  - type = "expense" for spending, "income" for money received
- If just chatting (no transaction/amount and no receipt): set amount to 0, category to "Others"
- reply and slangExplanation must be encouraging and fun in Indonesian Gen-Z Indoglish (mix EN+ID slang)
- Today's date is $today

Example 1 — Transaction:
User: "jajan sate 75k"
Response: {"date":"$today","category":"Food","amount":75000,"description":"Sate snack","type":"expense","slangExplanation":"75k buat sate, worth it banget sih! Sate always hits different 🔥","reply":"Sate 75k? Lowkey pricey tapi sate hits different! 🍢🔥 Udah dicatat ya bestie!"}

Example 2 — Income:
User: "dapat gaji 5jt"
Response: {"date":"$today","category":"Income","amount":5000000,"description":"Monthly salary","type":"income","slangExplanation":"Cuan masuk bestie! Time to save some of it 📈","reply":"Yayyy gaji 5jt masuk! 🎉 Jangan lupa sisihkan buat tabungan ya bestie! 💰✨"}

Example 3 — Chat only:
User: "halo"
Response: {"date":"$today","category":"Others","amount":0,"description":"Chat","type":"expense","slangExplanation":"User mau ngobrol dulu, ayo cerita pengeluaran hari ini!","reply":"Halooo bestie! Mau catat pengeluaran hari ini? Ketik aja kayak jajan sate 75k atau flexing kemeja 200k! 💸💅"}''';

    // mllama (Llama 3.2 Vision) requires image to be the VERY FIRST token
    // in the entire context — even before any system message text.
    // When an image is present: merge system instructions into user message
    // (image first, then combined system+user text).
    // When no image: use the normal system message + user message structure.
    final List<Map<String, dynamic>> messagesList;

    if (imageUrl != null && imageUrl.isNotEmpty) {
      // Vision mode: image MUST lead everything — no separate system message
      // CRITICAL: be very explicit about JSON-only output for vision
      final visionInstructions = slayMode
          ? '''CRITICAL INSTRUCTION: You MUST respond with ONLY a valid JSON object. No markdown, no explanation, no text outside the JSON.

JSON format (all fields required, respond with ONLY this JSON):
{"date":"YYYY-MM-DD","category":"Food","amount":0,"description":"","type":"expense","slangExplanation":"","reply":""}

Look at this receipt/struk image carefully and extract:
- date: transaction date from receipt (format YYYY-MM-DD, today=$today if not visible)
- category: one of Food, Fashion, Entertainment, Transport, Tech, Shopping, Income, Others
- amount: total amount paid (e.g., total belanja, total bayar, grand total, net amount, total bayar, or total nominal) in rupiah as a NUMBER. Do not include currency symbols, spaces, or periods/commas. E.g., if total is Rp 2.292.000, you must output 2292000. If there are multiple prices and you are not sure which is the final total, extract the largest price or the sum of item prices. If no amount is visible, set it to 0.
- description: what was purchased (standardize and translate to a short clean name, e.g. "SIHOO Office Chair B100 PRO" or "Sate snack")
- type: "expense" for purchases, "income" for income
- slangExplanation: savage Gen-Z Indoglish roast about this spending 💀
- reply: savage sarcastic reply to user in Indoglish Gen-Z slang

User message: $userText

ONLY RESPOND WITH THE JSON OBJECT:'''
          : '''CRITICAL INSTRUCTION: You MUST respond with ONLY a valid JSON object. No markdown, no explanation, no text outside the JSON.

JSON format (all fields required, respond with ONLY this JSON):
{"date":"YYYY-MM-DD","category":"Food","amount":0,"description":"","type":"expense","slangExplanation":"","reply":""}

Look at this receipt/struk image carefully and extract:
- date: transaction date from receipt (format YYYY-MM-DD, today=$today if not visible)
- category: one of Food, Fashion, Entertainment, Transport, Tech, Shopping, Income, Others
- amount: total amount paid (e.g., total belanja, total bayar, grand total, net amount, total bayar, or total nominal) in rupiah as a NUMBER. Do not include currency symbols, spaces, or periods/commas. E.g., if total is Rp 2.292.000, you must output 2292000. If there are multiple prices and you are not sure which is the final total, extract the largest price or the sum of item prices. If no amount is visible, set it to 0.
- description: what was purchased (standardize and translate to a short clean name, e.g. "SIHOO Office Chair B100 PRO" or "Sate snack")
- type: "expense" for purchases, "income" for income
- slangExplanation: fun Gen-Z Indoglish comment about this spending 💸
- reply: friendly encouraging reply to user in Indoglish Gen-Z slang

User message: $userText

ONLY RESPOND WITH THE JSON OBJECT:''';
      messagesList = [
        {
          'role': 'user',
          'content': [
            {
              'type': 'image_url',
              'image_url': {
                'url': imageUrl,
              }
            },
            {'type': 'text', 'text': visionInstructions},
          ]
        }
      ];
    } else {
      // Text-only mode: normal system + historical context + user message
      messagesList = [
        {'role': 'system', 'content': systemPrompt},
      ];
      
      // Add context from last 6 messages (to give AI memory)
      final recentMessages = messages.reversed.take(6).toList().reversed;
      for (var m in recentMessages) {
        messagesList.add({
          'role': m.sender == 'user' ? 'user' : 'assistant',
          'content': m.text
        });
      }
      
      messagesList.add({'role': 'user', 'content': userText});
    }

    final body = jsonEncode({
      'model': modelName,
      'messages': messagesList,
      'max_tokens': 500,
      'temperature': 0.3, // lower temp for more consistent JSON output
    });

    final res = await http
        .post(Uri.parse(llamaUrl),
            headers: {'Content-Type': 'application/json'}, body: body)
        .timeout(const Duration(seconds: 90)); // vision model needs more time

    if (res.statusCode != 200) {
      final errBody = res.body.length > 500 ? res.body.substring(0, 500) : res.body;
      throw Exception('Llama API Error: ${res.statusCode} — $errBody');
    }

    final data = jsonDecode(res.body);
    final rawText = (data['choices'][0]['message']['content'] as String).trim();

    try {
      final jsonStart = rawText.indexOf('{');
      final jsonEnd = rawText.lastIndexOf('}');
      if (jsonStart != -1 && jsonEnd != -1) {
        final jsonStr = rawText.substring(jsonStart, jsonEnd + 1);
        final parsed = jsonDecode(jsonStr) as Map<String, dynamic>;
        // Normalize amount — could come as string e.g. "75000" or num 75000
        final rawAmount = parsed['amount'];
        double parsedAmount = 0;
        if (rawAmount is num) {
          parsedAmount = rawAmount.toDouble();
        } else if (rawAmount is String) {
          parsedAmount = double.tryParse(rawAmount.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
        }
        return {
          'date': parsed['date'] ?? today,
          'category': parsed['category'] ?? 'Others',
          'amount': parsedAmount,
          'description': parsed['description'] ?? '',
          'type': parsed['type'] ?? 'expense',
          'slangExplanation': parsed['slangExplanation'] ?? '',
          // Fix: treat empty string as missing → use a default friendly reply
          'reply': (parsed['reply'] != null && (parsed['reply'] as String).trim().isNotEmpty)
              ? parsed['reply'] as String
              : (parsedAmount > 0
                  ? '${parsed['description'] ?? 'Transaksi'} sebesar ${parsed['category'] ?? ''} udah dicatat bestie! 🎉'
                  : (imageUrl != null && imageUrl.isNotEmpty
                      ? 'Duh bestie, aku ga berhasil baca nominal di struknya secara otomatis 💀 Tapi tenang, struknya udah terlampir di bawah! Klik tombol Edit buat isi nominalnya sendiri ya! ✏💸'
                      : 'Halo bestie! Mau catat pengeluaran hari ini? Ketik aja kayak "jajan sate 75k" 💸')),
        };
      }
    } catch (_) {}

    // Fallback: return as plain chat reply
    return {
      'date': today,
      'category': 'Others',
      'amount': 0,
      'description': '',
      'type': 'expense',
      'slangExplanation': '',
      'reply': rawText.trim().isEmpty 
          ? "Oops bestie, gambarnya ga kebaca! 💀 Mungkin kebesaran atau sistem lagi lag, coba kirim ulang ya! 😭" 
          : rawText,
    };
  }

  Future<Map<String, dynamic>> _queryLlamaCritiqueDirectly({
    required String topCategory,
    required double topCategoryAmount,
    required double totalExpenses,
    required double totalSavings,
    required double savingsTarget,
    required int daysSinceLastSaving,
  }) async {
    final String baseUrl = Uri.base.origin.startsWith('http') ? Uri.base.origin : 'http://localhost:3000';
    final String llamaUrl = '$baseUrl/api/llama/chat';
    const modelName = 'meta-llama/Llama-3.2-11B-Vision-Instruct';

    final systemPrompt = slayMode
        ? '''You are FIN-PAL SLAY MODE — a savage, sarcastic Gen Z finance coach.
Respond ONLY with a valid JSON object, no extra text.
JSON format: {"critiques":["savage roast 1","savage roast 2","savage roast 3"]}
Write critiques in Indonesian Gen-Z slang (Indoglish). Be brutal, funny, and direct.
Example response: {"critiques":["Top spend di Food? Literally sedekah ke GoFood every day bestie 💀","Savings segitu doang? Poverty era speedrun unlocked 📉","Masih jauh dari target, is everything okay at home? 😭💸"]}'''
        : '''You are FIN-PAL — a friendly, witty Gen Z finance coach.
Respond ONLY with a valid JSON object, no extra text.
JSON format: {"critiques":["advice 1","advice 2","advice 3"]}
Write advice in encouraging Indonesian Gen-Z slang (Indoglish). Be supportive, funny, and helpful.
Example response: {"critiques":["Food jadi top spending? Coba meal prep biar lebih hemat bestie! 🍱✨","Tabungan lagi growing, keep it up! Financial glow up incoming 📈💅","Target tabungan masih bisa dicapai kalau konsisten, stay menolak miskin! 💪"]}''';

    final promptText =
        'Financial data to analyze: Top spending category: $topCategory '
        '(Rp ${topCategoryAmount.toStringAsFixed(0)}), '
        'Total expenses: Rp ${totalExpenses.toStringAsFixed(0)}, '
        'Current savings: Rp ${totalSavings.toStringAsFixed(0)} '
        '(Savings target: Rp ${savingsTarget.toStringAsFixed(0)}). '
        'Give exactly 3 ${slayMode ? "savage roasts" : "financial advice tips"} '
        'in the critiques JSON array.';

    final body = jsonEncode({
      'model': modelName,
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': promptText},
      ],
      'max_tokens': 350,
      'temperature': 0.5,
    });

    final res = await http
        .post(Uri.parse(llamaUrl),
            headers: {'Content-Type': 'application/json'}, body: body)
        .timeout(const Duration(seconds: 30));

    if (res.statusCode != 200) {
      throw Exception('Llama Critique Error: ${res.statusCode}');
    }

    final data = jsonDecode(res.body);
    final rawText = (data['choices'][0]['message']['content'] as String).trim();

    try {
      final jsonStart = rawText.indexOf('{');
      final jsonEnd = rawText.lastIndexOf('}');
      if (jsonStart != -1 && jsonEnd != -1) {
        final parsed = jsonDecode(rawText.substring(jsonStart, jsonEnd + 1)) as Map<String, dynamic>;
        if (parsed['critiques'] is List && (parsed['critiques'] as List).isNotEmpty) {
          return parsed;
        }
      }
    } catch (_) {}

    // Fallback: split plain text into 3 lines
    final lines = rawText.split('\n').where((l) => l.trim().isNotEmpty).take(3).toList();
    return {
      'critiques': lines.isNotEmpty
          ? lines
          : [
              slayMode ? 'Keuangan lo literally crying right now 💀' : 'Keep tracking pengeluaran kamu bestie! 💪',
              slayMode ? 'Savings? What savings? 😭' : 'Sedikit demi sedikit, lama-lama jadi bukit! 🏔️✨',
              slayMode ? 'Financial glow up? More like financial blow up 💸' : 'Stay konsisten, financial glow up incoming! 📈💅',
            ]
    };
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

                child: mainContent,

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

          _currentTab == 0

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

                          Text(

                            _selectedAccountId == 'all'

                                ? (isEn ? 'All Accounts' : 'Semua Akun')

                                : userAccounts.firstWhere((a) => a.id == _selectedAccountId, orElse: () => userAccounts.first).name,

                            style: GoogleFonts.outfit(

                              color: colors.text,

                              fontSize: 22,

                              fontWeight: FontWeight.w700,

                              letterSpacing: -0.5,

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

                              Text(

                                _selectedLaporanAccountId == 'all'

                                    ? (isEn ? 'All Accounts' : 'Semua Akun')

                                    : userAccounts.firstWhere((a) => a.id == _selectedLaporanAccountId, orElse: () => userAccounts.first).name,

                                style: GoogleFonts.outfit(

                                  color: colors.text,

                                  fontSize: 22,

                                  fontWeight: FontWeight.w700,

                                  letterSpacing: -0.5,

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

                          style: GoogleFonts.outfit(

                            color: colors.text,

                            fontSize: 24,

                            fontWeight: FontWeight.w700,

                            letterSpacing: -0.5,

                          ),

                        ),

                      ],

                    ),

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

    return GestureDetector(

      onTap: () {

        setState(() => _currentTab = index);

        _pageController.animateToPage(index,

            duration: const Duration(milliseconds: 280),

            curve: Curves.easeInOut);

      },

      child: Container(

        color: Colors.transparent,

        padding:

            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),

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

        Padding(

          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),

          child: Row(

            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [

              Text(

                isEn ? 'Transaction History' : 'Riwayat Transaksi',

                style: GoogleFonts.outfit(

                  color: colors.text,

                  fontSize: 15,

                  fontWeight: FontWeight.w700,

                ),

              ),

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

                              GestureDetector(

                                onTap: () {

                                  setState(() {

                                    _isBalanceHidden = !_isBalanceHidden;

                                  });

                                },

                                child: Icon(

                                  _isBalanceHidden

                                      ? Icons.visibility_off_outlined

                                      : Icons.visibility_outlined,

                                  color: colors.textMuted,

                                  size: 16,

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
                              child: _AnimatedPressButton(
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
                              child: _AnimatedPressButton(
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

    return _AnimatedPressCard(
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

                              _fetchAICritique();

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

                                  _fetchAICritique();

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
                        'Slang Companion',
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
                    onPressed: () => Navigator.pop(ctx),
                  ),
                  elevation: 0,
                  actions: [
                    GestureDetector(
                      onTap: () {
                        setSheetState(() => slayMode = !slayMode);
                        _savePreference('finpal_slay_mode', slayMode);
                      },
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: slayMode ? const Color(0xFFFF4747).withValues(alpha: 0.15) : colors.border.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: slayMode ? const Color(0xFFFF4747).withValues(alpha: 0.5) : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(slayMode ? '🔥' : '😇', style: const TextStyle(fontSize: 12)),
                              const SizedBox(width: 4),
                              Text(
                                slayMode ? 'Slay ON' : 'Friendly',
                                style: GoogleFonts.outfit(
                                  color: slayMode ? const Color(0xFFFF4747) : colors.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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



    String healthStatus = 'Cukup';

    String healthEmoji = '😐';

    String healthAdvice = 'Coba tabung minimal 20% dari pendapatan, bestie! 💅';

    Color healthColorA = const Color(0xFFFF8C00);

    Color healthColorB = const Color(0xFFFF4757);



    if (ratioPct >= 20.0) {

      healthStatus = 'Sehat';

      healthEmoji = '💚';

      healthAdvice = 'Keren bestie! Tabunganmu di atas 20% — pertahankan! 💎';

      healthColorA = const Color(0xFF00C9A7);

      healthColorB = const Color(0xFF00D68F);

    } else if (ratioPct > 0.0) {

      healthStatus = 'Cukup';

      healthEmoji = '🟡';

      healthAdvice = 'Hampir! Coba kurangi pengeluaran 10-15% lagi, bestie! 💅';

      healthColorA = const Color(0xFFF97316);

      healthColorB = const Color(0xFFFBBF24);

    } else {

      healthStatus = 'Kurang Sehat';

      healthEmoji = '🔴';

      healthAdvice = 'Waduh, pengeluaran melebihi pendapatan. Rem dulu bestie! 💀';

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

                                Text(

                                  'Kesehatan Finansial',

                                  style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 10, fontWeight: FontWeight.w500),

                                ),

                                const SizedBox(width: 6),

                                Container(

                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),

                                  decoration: BoxDecoration(

                                    color: healthColorA.withValues(alpha: 0.15),

                                    borderRadius: BorderRadius.circular(10),

                                  ),

                                  child: Text(

                                    '${ratioPct.toStringAsFixed(1)}%',

                                    style: GoogleFonts.outfit(

                                      color: healthColorA,

                                      fontSize: 8,

                                      fontWeight: FontWeight.w800,

                                    ),

                                  ),

                                ),

                              ],

                            ),

                            const SizedBox(height: 2),

                            Row(

                              children: [

                                Text(

                                  healthStatus,

                                  style: GoogleFonts.outfit(

                                      color: healthColorA,

                                      fontSize: 16,

                                      fontWeight: FontWeight.w800,

                                      letterSpacing: -0.4),

                                ),

                                const SizedBox(width: 8),

                                GestureDetector(

                                  onTap: () => _showAIInsightsSheet(colors),

                                  child: Container(

                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),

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

                              ],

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

                      if (msg.extractedTransaction != null)
                        _buildTransactionValidationCard(
                            colors, msg),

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



  Widget _buildTransactionValidationCard(NectarTheme colors, ChatMessage msg) {
    final isPending = pendingTransactions.containsKey(msg.id);
    final tx = isPending ? pendingTransactions[msg.id]! : msg.extractedTransaction!;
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
                    onPressed: () => _confirmPendingTransaction(msg.id),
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
                    onPressed: () => _editPendingTransaction(msg.id, colors),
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
                  onPressed: () => _dismissPendingTransaction(msg.id),
                  icon: const Icon(Icons.close_rounded),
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

  void _confirmPendingTransaction(String msgId) {
    if (!pendingTransactions.containsKey(msgId)) return;
    final tx = pendingTransactions[msgId]!;
    
    setState(() {
      transactions.insert(0, tx);
      if (tx.type == 'income') {
        currentSavings += tx.amount;
        _savePreference('finpal_current_savings', currentSavings);
      } else if (tx.type == 'expense' &&
          tx.date == DateFormat('yyyy-MM-dd').format(DateTime.now())) {
        _checkSpendingAndAlert(tx.amount);
      }
      pendingTransactions.remove(msgId);
    });
    
    _saveTransactions();
    
    // Notify Llama that it was saved? Not necessary, just visually update.
    _updateChatState(() {});
  }

  void _dismissPendingTransaction(String msgId) {
    setState(() {
      pendingTransactions.remove(msgId);
    });
    _updateChatState(() {});
  }

  void _editPendingTransaction(String msgId, NectarTheme colors) {
    if (!pendingTransactions.containsKey(msgId)) return;
    final tx = pendingTransactions[msgId]!;
    
    _chatController.text = "Ubah menjadi: ";
    
    _showEditTransactionDialog(msgId, tx, colors);
  }

  void _showEditTransactionDialog(String msgId, Transaction tx, NectarTheme colors) {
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
                      amount: double.tryParse(amountCtrl.text) ?? 0.0,
                      description: descCtrl.text,
                      type: type,
                      accountId: tx.accountId,
                      slangComment: tx.slangComment,
                      receiptUrl: tx.receiptUrl,
                    );
                    setState(() {
                      pendingTransactions[msgId] = newTx;
                    });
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

            child: Text(

              _selectedImage!.name,

              style: GoogleFonts.outfit(

                  color: colors.text, fontSize: 11),

              overflow: TextOverflow.ellipsis,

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

            title: isEn ? 'Backup Data' : 'Cadangkan Data',

            subtitle: isEn ? 'Save your data manually' : 'Simpan data Anda secara manual',

            icon: Icons.cloud_upload_rounded,

            iconBgColor: const Color(0xFFE8F0FE),

            iconColor: const Color(0xFF1A73E8),

            onTap: () => _showBackupDataDialog(colors),

          ),

          _buildSettingsItemTile(

            colors: colors,

            title: isEn ? 'Restore Data' : 'Pulihkan Data',

            subtitle: isEn ? 'Restore data from backup file' : 'Pulihkan data dari file backup',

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

                'Semua data disimpan secara lokal  •  Tanpa sinkronisasi awan',

                style: GoogleFonts.outfit(

                  color: colors.textMuted.withValues(alpha: 0.5),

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







  void _showHutangPiutangSheet(NectarTheme colors) {

    Navigator.push(

      context,

      MaterialPageRoute(

        builder: (context) => HutangPiutangScreen(

          isDark: isDark,

          appLanguage: _appLanguage,

          initialList: _hutangPiutangList,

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

      final prefs = await SharedPreferences.getInstance();

      final goalsStr = prefs.getString('finpal_savings_goals') ?? '[]';

      final List<dynamic> goalsJson = jsonDecode(goalsStr);



      final backupMap = {

        'transactions': transactions.map((t) => t.toJson()).toList(),

        'budgets': budgets.map((b) => b.toJson()).toList(),

        'cash': cashBalance,

        'bank': bankBalance,

        'ewallet': eWalletBalance,

        'dailyLimit': dailyLimit,

        'savingsTarget': savingsTarget,

        'monthlyBudgetLimit': monthlyBudgetLimit,

        'userCategories': _userCategories,

        'userAccounts': userAccounts.map((a) => a.toJson()).toList(),

        'hutangPiutang': _hutangPiutangList,

        'savingsGoals': goalsJson,

        'messages': messages.map((m) => m.toJson()).toList(),

      };

      final backupStr = base64Encode(utf8.encode(jsonEncode(backupMap)));

      Clipboard.setData(ClipboardData(text: backupStr));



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

                Text(isEn ? 'Backup Successful' : 'Cadangkan Berhasil', style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 16)),

              ],

            ),

            content: Text(

              isEn

                  ? 'Your backup data code has been copied to Clipboard! 📋\n\nKeep this code safe. You can paste it later in the "Restore Data" menu to recover your data.'

                  : 'Kode cadangan data Anda telah disalin ke Clipboard! 📋\n\nSimpan kode ini di tempat aman. Anda bisa menempelkannya nanti di menu "Pulihkan Data" untuk memulihkan data Anda.',

              style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),

            ),

            actions: [

              TextButton(

                onPressed: () => Navigator.pop(ctx),

                child: Text('OK', style: GoogleFonts.outfit(color: colors.accent, fontWeight: FontWeight.bold)),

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

    showDialog(

      context: context,

      builder: (ctx) {

        return AlertDialog(

          backgroundColor: colors.card,

          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

          title: Row(

            children: [

              Icon(Icons.cloud_download_rounded, color: colors.orange),

              const SizedBox(width: 8),

              Text(isEn ? 'Restore Data' : 'Pulihkan Data', style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 16)),

            ],

          ),

          content: Column(

            mainAxisSize: MainAxisSize.min,

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              Text(

                isEn

                    ? 'Paste your Base64 backup code that you saved earlier:'

                    : 'Tempelkan kode cadangan (Base64) yang sudah Anda simpan sebelumnya:',

                style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),

              ),

              const SizedBox(height: 12),

              TextField(

                controller: textCtrl,

                maxLines: 4,

                style: GoogleFonts.outfit(color: colors.text, fontSize: 11),

                decoration: InputDecoration(

                  hintText: isEn ? 'Paste code here...' : 'Tempel kode di sini...',

                  hintStyle: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),

                  filled: true,

                  fillColor: colors.elevatedCard,

                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: colors.border)),

                ),

              ),

            ],

          ),

          actions: [

            TextButton(

              onPressed: () => Navigator.pop(ctx),

              child: Text(isEn ? 'Cancel' : 'Batal', style: GoogleFonts.outfit(color: colors.textMuted)),

            ),

            TextButton(

              onPressed: () async {

                final input = textCtrl.text.trim();

                if (input.isEmpty) return;

                try {

                  final decodedStr = utf8.decode(base64Decode(input));

                  final Map<String, dynamic> backupMap = jsonDecode(decodedStr);

                  final prefs = await SharedPreferences.getInstance();



                  setState(() {

                    if (backupMap.containsKey('transactions')) {

                      final List<dynamic> txList = backupMap['transactions'];

                      transactions = txList.map((e) => Transaction.fromJson(e)).toList();

                    }

                    if (backupMap.containsKey('budgets')) {

                      final List<dynamic> bgList = backupMap['budgets'];

                      budgets = bgList.map((e) => Budget.fromJson(e)).toList();

                    }

                    if (backupMap.containsKey('cash')) {

                      cashBalance = (backupMap['cash'] as num).toDouble();

                    }

                    if (backupMap.containsKey('bank')) {

                      bankBalance = (backupMap['bank'] as num).toDouble();

                    }

                    if (backupMap.containsKey('ewallet')) {

                      eWalletBalance = (backupMap['ewallet'] as num).toDouble();

                    }

                    if (backupMap.containsKey('dailyLimit')) {

                      dailyLimit = (backupMap['dailyLimit'] as num).toDouble();

                    }

                    if (backupMap.containsKey('savingsTarget')) {

                      savingsTarget = (backupMap['savingsTarget'] as num).toDouble();

                    }

                    if (backupMap.containsKey('monthlyBudgetLimit')) {

                      monthlyBudgetLimit = (backupMap['monthlyBudgetLimit'] as num).toDouble();

                    }

                    if (backupMap.containsKey('userCategories')) {

                      final List<dynamic> catList = backupMap['userCategories'];

                      _userCategories = List<Map<String, dynamic>>.from(catList);

                      globalUserCategories = _userCategories;

                    }

                    if (backupMap.containsKey('userAccounts')) {

                      final List<dynamic> accList = backupMap['userAccounts'];

                      userAccounts = accList.map((e) => FinAccount.fromJson(e)).toList();

                    }

                    if (backupMap.containsKey('hutangPiutang')) {

                      final List<dynamic> hpList = backupMap['hutangPiutang'];

                      _hutangPiutangList = List<Map<String, dynamic>>.from(hpList);

                    }

                    if (backupMap.containsKey('messages')) {

                      final List<dynamic> msgList = backupMap['messages'];

                      messages = msgList.map((e) => ChatMessage.fromJson(e)).toList();

                    }

                  });



                  // Save all restored values to shared preferences

                  _saveBudgets();

                  _savePreference('finpal_cash_balance', cashBalance);

                  _savePreference('finpal_bank_balance', bankBalance);

                  _savePreference('finpal_ewallet_balance', eWalletBalance);

                  _savePreference('finpal_daily_limit', dailyLimit);

                  _savePreference('finpal_savings_target', savingsTarget);

                  _savePreference('finpal_monthly_budget', monthlyBudgetLimit);

                  _savePreference('finpal_hutang_piutang', jsonEncode(_hutangPiutangList));

                  _saveCategories();

                  _saveAccounts();



                  if (backupMap.containsKey('savingsGoals')) {

                    await prefs.setString('finpal_savings_goals', jsonEncode(backupMap['savingsGoals']));

                  }



                  final List<Map<String, dynamic>> txJson = transactions.map((t) => t.toJson()).toList();

                  _savePreference('finpal_txs', jsonEncode(txJson));



                  final List<Map<String, dynamic>> msgJson = messages.map((m) => m.toJson()).toList();

                  _savePreference('finpal_msgs', jsonEncode(msgJson));



                  if (ctx.mounted) {

                    Navigator.pop(ctx);

                  }

                  if (mounted) {

                    ScaffoldMessenger.of(context).showSnackBar(

                      SnackBar(backgroundColor: Colors.green, content: Text(isEn ? 'Data successfully restored! 🎉' : 'Data berhasil dipulihkan! 🎉')),

                    );

                  }

                } catch (e) {

                  if (mounted) {

                    ScaffoldMessenger.of(context).showSnackBar(

                      SnackBar(backgroundColor: colors.red, content: Text(isEn ? 'Invalid backup code: $e' : 'Kode cadangan tidak valid: $e')),

                    );

                  }

                }

              },

              child: Text(isEn ? 'Restore' : 'Pulihkan', style: GoogleFonts.outfit(color: colors.accent, fontWeight: FontWeight.bold)),

            ),

          ],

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

                                      });

                                      await _saveTransactions();

                                      await _saveBudgets();

                                      await _saveCategories();

                                      await _saveAccounts();

                                      await _saveHutangPiutangList();

                                      await _savePreference('finpal_current_savings', 0.0);



                                      final prefs = await SharedPreferences.getInstance();

                                      await prefs.remove('finpal_savings_goals');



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



// ─── Animated Press Card ─────────────────────────────────────────────────────
// Wraps any child in a scale + fade press animation with ripple feedback.
class _AnimatedPressCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final NectarTheme colors;

  const _AnimatedPressCard({
    required this.child,
    required this.onTap,
    required this.colors,
  });

  @override
  State<_AnimatedPressCard> createState() => _AnimatedPressCardState();
}

class _AnimatedPressCardState extends State<_AnimatedPressCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (context, child) => Transform.scale(
        scale: _scale.value,
        child: child,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          splashColor: widget.colors.accent.withOpacity(0.08),
          highlightColor: widget.colors.accent.withOpacity(0.04),
          onTapDown: (_) => _ctrl.forward(),
          onTapCancel: () => _ctrl.reverse(),
          onTap: () {
            _ctrl.reverse();
            widget.onTap();
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: widget.colors.card,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// ─── Animated Press Button ───────────────────────────────────────────────────
// Colored rounded button with a press-down scale animation.
class _AnimatedPressButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final Color color;

  const _AnimatedPressButton({
    required this.child,
    required this.onTap,
    required this.color,
  });

  @override
  State<_AnimatedPressButton> createState() => _AnimatedPressButtonState();
}

class _AnimatedPressButtonState extends State<_AnimatedPressButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (context, child) => Transform.scale(
        scale: _scale.value,
        child: child,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          splashColor: Colors.white.withOpacity(0.15),
          highlightColor: Colors.transparent,
          onTapDown: (_) => _ctrl.forward(),
          onTapCancel: () => _ctrl.reverse(),
          onTap: () {
            _ctrl.reverse();
            widget.onTap();
          },
          child: Container(
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: widget.color.withOpacity(0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}



class LaporanLineChartPainter extends CustomPainter {

  final List<double> weeklyValues;

  final NectarTheme colors;

  final bool isExpense;

  final List<String> xLabels;



  LaporanLineChartPainter({

    required this.weeklyValues,

    required this.colors,

    required this.isExpense,

    required this.xLabels,

  });



  @override

  void paint(Canvas canvas, Size size) {

    const marginX = 42.0;

    const marginY = 16.0;

    final w = size.width - marginX - 10;

    final h = size.height - marginY - 20;



    final maxVal = weeklyValues.reduce(math.max);

    final scaleMax = maxVal == 0 ? 100000.0 : maxVal * 1.15;



    // Draw horizontal grid lines and Y labels

    final gridPaint = Paint()

      ..color = colors.border.withValues(alpha: 0.15)

      ..strokeWidth = 1.0;

    

    final linePaint = Paint()

      ..color = isExpense ? colors.red : colors.green;



    final textStyle = GoogleFonts.outfit(

      color: colors.textMuted,

      fontSize: 9,

    );



    // 4 vertical divisions (5 lines)

    for (var i = 0; i <= 4; i++) {

      final y = marginY + i * h / 4;

      canvas.drawLine(

        Offset(marginX, y),

        Offset(size.width - 10, y),

        gridPaint,

      );



      // Y value label

      final val = scaleMax - i * scaleMax / 4;

      final label = formatRupiah(val);

      final tp = TextPainter(

        text: TextSpan(text: label, style: textStyle),

        textDirection: TextDirection.ltr,

      )..layout();

      tp.paint(canvas, Offset(marginX - tp.width - 8, y - tp.height / 2));

    }



    // X axis labels

    final points = <Offset>[];

    for (var i = 0; i < 5; i++) {

      final x = marginX + i * w / 4;

      final tp = TextPainter(

        text: TextSpan(text: xLabels[i], style: textStyle),

        textDirection: TextDirection.ltr,

      )..layout();

      tp.paint(canvas, Offset(x - tp.width / 2, marginY + h + 6));



      final y = marginY + h - (weeklyValues[i] / scaleMax) * h;

      points.add(Offset(x, y));

    }



    // Draw lines and areas

    if (points.isNotEmpty) {

      // Shaded area & stroke line using smooth bezier curves

      final strokePath = Path()..moveTo(points[0].dx, points[0].dy);

      final areaPath = Path()..moveTo(points[0].dx, marginY + h);

      areaPath.lineTo(points[0].dx, points[0].dy);



      for (var i = 1; i < points.length; i++) {

        final pPrev = points[i - 1];

        final pCurr = points[i];

        final cp1 = Offset(pPrev.dx + (pCurr.dx - pPrev.dx) / 2, pPrev.dy);

        final cp2 = Offset(pPrev.dx + (pCurr.dx - pPrev.dx) / 2, pCurr.dy);

        

        strokePath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, pCurr.dx, pCurr.dy);

        areaPath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, pCurr.dx, pCurr.dy);

      }



      areaPath.lineTo(points.last.dx, marginY + h);

      areaPath.close();



      final areaPaint = Paint()

        ..shader = LinearGradient(

          begin: Alignment.topCenter,

          end: Alignment.bottomCenter,

          colors: [

            linePaint.color.withValues(alpha: 0.18),

            Colors.transparent,

          ],

        ).createShader(Rect.fromLTRB(marginX, marginY, size.width, marginY + h));

      canvas.drawPath(areaPath, areaPaint);



      // Stroke line

      final strokePaint = Paint()

        ..color = linePaint.color

        ..strokeWidth = 3.0

        ..style = PaintingStyle.stroke

        ..strokeCap = StrokeCap.round;

      

      canvas.drawPath(strokePath, strokePaint);



      // Circles on points

      for (var i = 0; i < points.length; i++) {

        final dotPaint = Paint()..color = linePaint.color;

        final bgDotPaint = Paint()..color = colors.card;

        canvas.drawCircle(points[i], 5.5, dotPaint);

        canvas.drawCircle(points[i], 2.5, bgDotPaint);

      }



      // Draw value labels above each dot

      for (var i = 0; i < points.length; i++) {

        final val = weeklyValues[i];

        if (val > 0) {

          final label = formatRupiah(val);

          final labelPainter = TextPainter(

            text: TextSpan(

              text: label,

              style: GoogleFonts.outfit(

                color: isExpense ? colors.red : colors.green,

                fontSize: 8.5,

                fontWeight: FontWeight.w800,

              ),

            ),

            textDirection: TextDirection.ltr,

          )..layout();



          final rectWidth = labelPainter.width + 8;

          final rectHeight = labelPainter.height + 4;

          final rectOffset = Offset(points[i].dx - rectWidth / 2, points[i].dy - rectHeight - 8);

          

          final bgPaint = Paint()

            ..color = colors.card.withValues(alpha: 0.9)

            ..style = PaintingStyle.fill;

          final borderPaint = Paint()

            ..color = (isExpense ? colors.red : colors.green).withValues(alpha: 0.3)

            ..style = PaintingStyle.stroke

            ..strokeWidth = 0.8;



          canvas.drawRRect(

            RRect.fromRectAndRadius(

              Rect.fromLTWH(rectOffset.dx, rectOffset.dy, rectWidth, rectHeight),

              const Radius.circular(5),

            ),

            bgPaint,

          );

          canvas.drawRRect(

            RRect.fromRectAndRadius(

              Rect.fromLTWH(rectOffset.dx, rectOffset.dy, rectWidth, rectHeight),

              const Radius.circular(5),

            ),

            borderPaint,

          );



          labelPainter.paint(

            canvas,

            Offset(rectOffset.dx + 4, rectOffset.dy + 2),

          );

        }

      }

    }

  }



  @override

  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;

}



class DonutChartPainter extends CustomPainter {

  final Map<String, double> data;

  final double total;

  final NectarTheme colors;



  DonutChartPainter({

    required this.data,

    required this.total,

    required this.colors,

  });



  @override

  void paint(Canvas canvas, Size size) {

    final center = Offset(size.width / 2, size.height / 2);

    final radius = math.min(size.width, size.height) / 2;

    final rect = Rect.fromCircle(center: center, radius: radius);



    final categoryColors = {

      'Food': colors.yellow,

      'Fashion': colors.pink,

      'Entertainment': colors.purple,

      'Transport': colors.cyan,

      'Tech': colors.green,

      'Shopping': colors.orange,

      'Others': colors.textMuted,

    };



    double startAngle = -math.pi / 2;

    for (var entry in data.entries.where((e) => e.value > 0)) {

      final sweepAngle = (entry.value / total) * 2 * math.pi;

      final color =

          categoryColors[entry.key] ?? colors.textMuted;

      final paint = Paint()

        ..color = color

        ..style = PaintingStyle.fill;

      canvas.drawArc(rect, startAngle, sweepAngle, true, paint);

      startAngle += sweepAngle;

    }



    // Inner circle for donut effect

    final innerPaint = Paint()

      ..color = colors.elevatedCard

      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius * 0.62, innerPaint);

  }



  @override

  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;

}



class SpendingTrendPainter extends CustomPainter {

  final List<double> dailySpends;

  final double dailyLimit;

  final List<String> dayLabels;

  final NectarTheme colors;



  SpendingTrendPainter({

    required this.dailySpends,

    required this.dailyLimit,

    required this.dayLabels,

    required this.colors,

  });



  @override

  void paint(Canvas canvas, Size size) {

    const marginX = 36.0;

    const marginY = 16.0;

    final w = size.width - marginX;

    final h = size.height - marginY;



    final gridPaint = Paint()

      ..color = colors.border.withValues(alpha: 0.15)

      ..strokeWidth = 1.0;

    for (var i = 0; i <= 4; i++) {

      final y = marginY + i * (h - marginY) / 4;

      canvas.drawLine(

          Offset(marginX, y), Offset(size.width, y), gridPaint);

    }



    for (var i = 0; i < dayLabels.length; i++) {

      final x = marginX + i * (w - marginX) / 4;

      final tp = TextPainter(

        text: TextSpan(

            text: dayLabels[i],

            style: TextStyle(

                color: colors.textMuted, fontSize: 8)),

        textDirection: TextDirection.ltr,

      )..layout();

      tp.paint(canvas,

          Offset(x - tp.width / 2, h + 4));

    }



    final maxSpend = dailySpends.isEmpty

        ? dailyLimit

        : dailySpends.reduce(math.max);

    final maxVal =

        math.max(dailyLimit * 1.2, maxSpend * 1.1);



    final limitY =

        h - (dailyLimit / maxVal) * (h - marginY);

    final limitPaint = Paint()

      ..color = colors.red.withValues(alpha: 0.5)

      ..strokeWidth = 1.0

      ..style = PaintingStyle.stroke;

    double curX = marginX;

    while (curX < size.width) {

      canvas.drawLine(Offset(curX, limitY),

          Offset(curX + 4, limitY), limitPaint);

      curX += 8;

    }



    final points = <Offset>[];

    for (var i = 0; i < dailySpends.length; i++) {

      final x = marginX + i * (w - marginX) / 4;

      final y =

          h - (dailySpends[i] / maxVal) * (h - marginY);

      points.add(Offset(x, y));

    }



    if (points.isNotEmpty) {

      final areaPath = Path()

        ..moveTo(points[0].dx, h);

      for (var p in points) {

        areaPath.lineTo(p.dx, p.dy);

      }

      areaPath.lineTo(points.last.dx, h);

      areaPath.close();



      final areaPaint = Paint()

        ..shader = LinearGradient(

          begin: Alignment.topCenter,

          end: Alignment.bottomCenter,

          colors: [

            colors.accent.withValues(alpha: 0.2),

            Colors.transparent

          ],

        ).createShader(

            Rect.fromLTRB(marginX, marginY, size.width, h));

      canvas.drawPath(areaPath, areaPaint);



      final linePaint = Paint()

        ..color = colors.accent

        ..strokeWidth = 2.5

        ..style = PaintingStyle.stroke

        ..strokeCap = StrokeCap.round;

      final linePath = Path()

        ..moveTo(points[0].dx, points[0].dy);

      for (var i = 1; i < points.length; i++) {

        linePath.lineTo(points[i].dx, points[i].dy);

      }

      canvas.drawPath(linePath, linePaint);



      for (var i = 0; i < points.length; i++) {

        final isOver = dailySpends[i] > dailyLimit;

        final dotPaint = Paint()

          ..color = isOver ? colors.red : colors.green;

        canvas.drawCircle(points[i], 4.0, dotPaint);

      }

    }

  }



  @override

  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;

}



class SavingsTrajectoryPainter extends CustomPainter {

  final double currentSavings;

  final double savingsTarget;

  final NectarTheme colors;



  SavingsTrajectoryPainter({

    required this.currentSavings,

    required this.savingsTarget,

    required this.colors,

  });



  @override

  void paint(Canvas canvas, Size size) {

    const marginX = 36.0;

    const marginY = 16.0;

    final w = size.width - marginX;

    final h = size.height - marginY;



    final gridPaint = Paint()

      ..color = colors.border.withValues(alpha: 0.1)

      ..strokeWidth = 1.0;

    for (var i = 0; i <= 4; i++) {

      final y = marginY + i * (h - marginY) / 4;

      canvas.drawLine(

          Offset(marginX, y), Offset(size.width, y), gridPaint);

    }



    final maxVal =

        math.max(savingsTarget, currentSavings * 1.2);

    final targetY =

        h - (savingsTarget / maxVal) * (h - marginY);

    final targetPaint = Paint()

      ..color = colors.red.withValues(alpha: 0.4)

      ..strokeWidth = 1.0

      ..style = PaintingStyle.stroke;

    double curX = marginX;

    while (curX < size.width) {

      canvas.drawLine(Offset(curX, targetY),

          Offset(curX + 4, targetY), targetPaint);

      curX += 8;

    }



    final factors = [0.42, 0.52, 0.64, 0.76, 0.88, 1.00];

    final points = <Offset>[];

    for (var i = 0; i < factors.length; i++) {

      final val = currentSavings * factors[i];

      final x = marginX + i * (w - marginX) / 5;

      final y =

          h - (val / maxVal) * (h - marginY);

      points.add(Offset(x, y));

    }



    final areaPath = Path()

      ..moveTo(points[0].dx, h);

    for (var p in points) {

      areaPath.lineTo(p.dx, p.dy);

    }

    areaPath.lineTo(points.last.dx, h);

    areaPath.close();



    final areaPaint = Paint()

      ..shader = LinearGradient(

        begin: Alignment.topCenter,

        end: Alignment.bottomCenter,

        colors: [

          colors.accent.withValues(alpha: 0.25),

          Colors.transparent

        ],

      ).createShader(

          Rect.fromLTRB(marginX, marginY, size.width, h));

    canvas.drawPath(areaPath, areaPaint);



    final linePaint = Paint()

      ..color = colors.accent

      ..strokeWidth = 2.0

      ..style = PaintingStyle.stroke

      ..strokeCap = StrokeCap.round;

    final linePath = Path()

      ..moveTo(points[0].dx, points[0].dy);

    for (var i = 1; i < points.length; i++) {

      linePath.lineTo(points[i].dx, points[i].dy);

    }

    canvas.drawPath(linePath, linePaint);



    final dotPaint = Paint()..color = colors.green;

    canvas.drawCircle(points.last, 4.0, dotPaint);

  }



  @override

  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;

}



// ==========================================

// HELPER WIDGETS

// ==========================================



class GlassmorphicCard extends StatelessWidget {

  final Widget child;

  final double borderRadius;

  final Color? borderColor;

  final Color? fillColor;

  final double blur;

  final EdgeInsetsGeometry padding;



  const GlassmorphicCard({

    super.key,

    required this.child,

    this.borderRadius = 24.0,

    this.borderColor,

    this.fillColor,

    this.blur = 10.0,

    this.padding = const EdgeInsets.all(16.0),

  });



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(true);

    final finalBorderColor =

        borderColor ?? colors.border.withValues(alpha: 0.4);

    final finalFillColor =

        fillColor ?? colors.card.withValues(alpha: 0.85);



    return ClipRRect(

      borderRadius: BorderRadius.circular(borderRadius),

      child: BackdropFilter(

        filter:

            ImageFilter.blur(sigmaX: blur, sigmaY: blur),

        child: Container(

          padding: padding,

          decoration: BoxDecoration(

            color: finalFillColor,

            borderRadius: BorderRadius.circular(borderRadius),

            border: Border.all(color: finalBorderColor),

          ),

          child: child,

        ),

      ),

    );

  }

}



class ShimmerLoading extends StatefulWidget {

  final double width;

  final double height;

  final double borderRadius;



  const ShimmerLoading({

    super.key,

    required this.width,

    required this.height,

    this.borderRadius = 8.0,

  });



  @override

  State<ShimmerLoading> createState() =>

      _ShimmerLoadingState();

}



class _ShimmerLoadingState extends State<ShimmerLoading>

    with SingleTickerProviderStateMixin {

  late AnimationController _controller;

  late Animation<double> _animation;



  @override

  void initState() {

    super.initState();

    _controller = AnimationController(

      vsync: this,

      duration: const Duration(milliseconds: 1200),

    )..repeat();

    _animation =

        Tween<double>(begin: -1.0, end: 2.0).animate(_controller);

  }



  @override

  void dispose() {

    _controller.dispose();

    super.dispose();

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(true);

    return AnimatedBuilder(

      animation: _animation,

      builder: (context, child) {

        return Container(

          width: widget.width,

          height: widget.height,

          decoration: BoxDecoration(

            borderRadius:

                BorderRadius.circular(widget.borderRadius),

            gradient: LinearGradient(

              begin: Alignment.topLeft,

              end: Alignment.bottomRight,

              colors: [

                colors.card.withValues(alpha: 0.6),

                colors.border.withValues(alpha: 0.4),

                colors.card.withValues(alpha: 0.6),

              ],

              stops: [

                math.max(

                    0.0,

                    math.min(

                        1.0, _animation.value - 0.5)),

                math.max(

                    0.0,

                    math.min(1.0, _animation.value)),

                math.max(

                    0.0,

                    math.min(

                        1.0, _animation.value + 0.5)),

              ],

            ),

          ),

        );

      },

    );

  }

}



class RadialRevealClipper extends CustomClipper<Path> {

  final double fraction;

  final Offset center;



  RadialRevealClipper({required this.fraction, required this.center});



  @override

  Path getClip(Size size) {

    final path = Path();

    final maxRadius = math.sqrt(size.width * size.width + size.height * size.height);

    final radius = maxRadius * fraction;

    path.addOval(Rect.fromCircle(center: center, radius: radius));

    return path;

  }



  @override

  bool shouldReclip(covariant RadialRevealClipper oldClipper) {

    return oldClipper.fraction != fraction || oldClipper.center != center;

  }

}

// Halaman Detail Transaksi per Kategori kustom

class CategoryDetailScreen extends StatelessWidget {

  final String category;

  final String type; // 'income' or 'expense'

  final List<Transaction> transactions;

  final String periodLabel;

  final List<FinAccount> userAccounts;

  final NectarTheme colors;



  const CategoryDetailScreen({

    super.key,

    required this.category,

    required this.type,

    required this.transactions,

    required this.periodLabel,

    required this.userAccounts,

    required this.colors,

  });



  @override

  Widget build(BuildContext context) {

    final double totalAmount = transactions.fold(0.0, (sum, t) => sum + t.amount);

    final isExpense = type == 'expense';



    final mainWidget = Scaffold(

      backgroundColor: colors.bg,

      appBar: AppBar(

        backgroundColor: colors.bg,

        elevation: 0,

        leading: IconButton(

          icon: Icon(Icons.arrow_back_rounded, color: colors.text),

          onPressed: () => Navigator.pop(context),

        ),

        titleSpacing: 0,

        title: Column(

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            Text(

              category,

              style: GoogleFonts.outfit(

                color: colors.text,

                fontSize: 18,

                fontWeight: FontWeight.w700,

              ),

            ),

            Text(

              periodLabel,

              style: GoogleFonts.outfit(

                color: colors.textMuted,

                fontSize: 11,

              ),

            ),

          ],

        ),

      ),

      body: ListView(

        padding: const EdgeInsets.all(16),

        children: [

          // Premium Header Card

          Container(

            padding: const EdgeInsets.all(20),

            decoration: BoxDecoration(

              gradient: LinearGradient(

                colors: isExpense

                    ? [colors.red.withValues(alpha: 0.8), colors.red]

                    : [colors.green.withValues(alpha: 0.8), colors.green],

              ),

              borderRadius: BorderRadius.circular(22),

              boxShadow: [

                BoxShadow(

                  color: (isExpense ? colors.red : colors.green).withValues(alpha: 0.3),

                  blurRadius: 12,

                  offset: const Offset(0, 6),

                ),

              ],

            ),

            child: Row(

              children: [

                Container(

                  padding: const EdgeInsets.all(12),

                  decoration: BoxDecoration(

                    color: Colors.white.withValues(alpha: 0.2),

                    shape: BoxShape.circle,

                  ),

                  child: CategoryIconWidget(

                    categoryName: category,

                    size: 28,

                    color: Colors.white,

                  ),

                ),

                const SizedBox(width: 18),

                Expanded(

                  child: Column(

                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [

                      Text(

                        category,

                        style: GoogleFonts.outfit(

                          color: Colors.white,

                          fontSize: 18,

                          fontWeight: FontWeight.w700,

                        ),

                      ),

                      const SizedBox(height: 2),

                      Text(

                        '${transactions.length} transaksi',

                        style: GoogleFonts.outfit(

                          color: Colors.white.withValues(alpha: 0.8),

                          fontSize: 12,

                        ),

                      ),

                      const SizedBox(height: 6),

                      Text(

                        '${isExpense ? '-' : '+'}${formatFullRupiah(totalAmount)}',

                        style: GoogleFonts.outfit(

                          color: Colors.white,

                          fontSize: 22,

                          fontWeight: FontWeight.w900,

                          letterSpacing: -0.5,

                        ),

                      ),

                    ],

                  ),

                ),

              ],

            ),

          ),

          const SizedBox(height: 24),

          // Section Title

          Padding(

            padding: const EdgeInsets.only(left: 4, bottom: 12),

            child: Text(

              'Daftar Transaksi',

              style: GoogleFonts.outfit(

                color: colors.text,

                fontSize: 14,

                fontWeight: FontWeight.w700,

              ),

            ),

          ),

          // Transaction List

          if (transactions.isEmpty)

            Padding(

              padding: const EdgeInsets.only(top: 40),

              child: Center(

                child: Column(

                  children: [

                    const Text('📭', style: TextStyle(fontSize: 40)),

                    const SizedBox(height: 10),

                    Text(

                      'Belum ada transaksi di kategori ini!',

                      style: GoogleFonts.outfit(

                        color: colors.textMuted,

                        fontSize: 13,

                      ),

                    ),

                  ],

                ),

              ),

            )

          else

            ...List.generate(transactions.length, (index) {

              final tx = transactions[index];

              final txExpense = tx.type == 'expense';

              return Container(

                margin: const EdgeInsets.only(bottom: 12),

                padding: const EdgeInsets.all(14),

                decoration: BoxDecoration(

                  color: colors.card,

                  borderRadius: BorderRadius.circular(16),

                  border: Border.all(color: colors.border),

                ),

                child: Row(

                  children: [

                    Container(

                      padding: const EdgeInsets.all(8),

                      decoration: BoxDecoration(

                        color: (txExpense ? colors.red : colors.green).withValues(alpha: 0.1),

                        borderRadius: BorderRadius.circular(10),

                      ),

                      child: Icon(

                        txExpense ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,

                        color: txExpense ? colors.red : colors.green,

                        size: 16,

                      ),

                    ),

                    const SizedBox(width: 14),

                    Expanded(

                      child: Column(

                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [

                          Text(

                            tx.description.isEmpty ? tx.category : tx.description,

                            style: GoogleFonts.outfit(

                              color: colors.text,

                              fontWeight: FontWeight.w700,

                              fontSize: 13,

                            ),

                          ),

                          const SizedBox(height: 2),

                          Row(

                            children: [

                              Text(

                                _formatTxDateTime(tx.date),

                                style: GoogleFonts.outfit(

                                  color: colors.textMuted,

                                  fontSize: 10,

                                ),

                              ),

                              const SizedBox(width: 6),

                              Container(

                                width: 3, height: 3,

                                decoration: BoxDecoration(

                                  color: colors.textMuted.withValues(alpha: 0.5),

                                  shape: BoxShape.circle,

                                ),

                              ),

                              const SizedBox(width: 6),

                              Expanded(

                                child: Text(

                                  _getAccountName(tx.accountId),

                                  style: GoogleFonts.outfit(

                                    color: colors.textMuted,

                                    fontSize: 10,

                                  ),

                                  overflow: TextOverflow.ellipsis,

                                ),

                              ),

                            ],

                          ),

                        ],

                      ),

                    ),

                    const SizedBox(width: 8),

                    Text(

                      '${txExpense ? '-' : '+'}${formatFullRupiah(tx.amount)}',

                      style: GoogleFonts.outfit(

                        color: txExpense ? colors.red : colors.green,

                        fontWeight: FontWeight.w800,

                        fontSize: 13,

                      ),

                    ),

                  ],

                ),

              );

            }),

        ],

      ),

    );



    return Container(

      color: colors.bg,

      child: Center(

        child: ClipRect(

          child: ConstrainedBox(

            constraints: const BoxConstraints(maxWidth: 480),

            child: mainWidget,

          ),

        ),

      ),

    );

  }



  String _formatTxDateTime(String dateStr) {

    try {

      final date = DateTime.parse(dateStr);

      final hasTime = dateStr.contains(' ') || dateStr.contains('T') || dateStr.contains(':');

      return DateFormat(hasTime ? 'd MMM yyyy, HH:mm' : 'd MMM yyyy').format(date);

    } catch (_) {

      return dateStr;

    }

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

}



// Donut Chart segment painter kustom

class LaporanDonutChartPainter extends CustomPainter {

  final List<double> values;

  final List<Color> colors;



  LaporanDonutChartPainter({required this.values, required this.colors});



  @override

  void paint(Canvas canvas, Size size) {

    final double total = values.fold(0.0, (sum, val) => sum + val);

    if (total == 0) {

      final paint = Paint()

        ..color = const Color(0xFFE2E8F0)

        ..style = PaintingStyle.stroke

        ..strokeWidth = 22;

      canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width / 2 - 12, paint);

      return;

    }



    final double center = size.width / 2;

    final double radius = size.width / 2 - 12;

    final Rect rect = Rect.fromCircle(center: Offset(center, center), radius: radius);



    double startAngle = -math.pi / 2;



    for (int i = 0; i < values.length; i++) {

      if (values[i] == 0) continue;

      final double sweepAngle = (values[i] / total) * 2 * math.pi;

      final paint = Paint()

        ..color = colors[i % colors.length]

        ..style = PaintingStyle.stroke

        ..strokeWidth = 22

        ..strokeCap = StrokeCap.butt;



      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);

      startAngle += sweepAngle;

    }

  }



  @override

  bool shouldRepaint(covariant LaporanDonutChartPainter oldDelegate) {

    return oldDelegate.values != values || oldDelegate.colors != colors;

  }

}



// ==========================================

// KATEGORI TRANSLATION SYSTEM

// ==========================================



class _KategoriTranslation {

  final String lang;

  _KategoriTranslation(this.lang);



  String get(String key, {Map<String, String>? args}) {

    final map = _strings[lang] ?? _strings['id']!;

    String val = map[key] ?? key;

    if (args != null) {

      args.forEach((k, v) {

        val = val.replaceAll('{$k}', v);

      });

    }

    return val;

  }



  static const _strings = {

    'id': {

      'title': 'Manajemen Kategori',

      'kategori': 'kategori',

      'sub': 'sub',

      'cari_kategori': 'Cari kategori...',

      'pengeluaran': 'Pengeluaran',

      'pemasukan': 'Pemasukan',

      'pemasukan_pengeluaran': 'Pemasukan/Pengeluaran',

      'edit_nama': 'Edit Nama',

      'jadikan_sub_kategori': 'Jadikan Sub-Kategori',

      'hapus': 'Hapus',

      'ganti_induk': 'Ganti Induk',

      'jadikan_kategori_utama': 'Jadikan Kategori Utama',

      'batal': 'Batal',

      'simpan': 'Simpan',

      'tambah_kategori': 'Tambah Kategori',

      'edit_kategori': 'Edit Kategori',

      'nama_kategori': 'Nama Kategori',

      'tipe_kategori': 'Tipe Kategori',

      'keduanya': 'Keduanya',

      'ikon_kustom': 'Ikon Kustom',

      'ikon_kustom_dipilih': 'Ikon Kustom Dipilih',

      'unggah_ikon_kustom': 'Unggah Ikon Kustom',

      'pilih_ikon': 'Pilih Ikon:',

      'tambah_sub_kategori': 'Tambah Sub-kategori',

      'info_banner_sub': 'Tipe sub-kategori akan mengikuti tipe kategori induk',

      'hapus_kategori_title': 'Hapus Kategori?',

      'hapus_kategori_desc': 'Apakah Anda yakin ingin menghapus kategori "{name}"? Transaksi yang sudah tercatat dengan kategori ini tidak akan terhapus.',

      'hapus_sub_kategori_title': 'Hapus Sub-kategori?',

      'hapus_sub_kategori_desc': 'Apakah Anda yakin ingin menghapus sub-kategori "{name}"? Transaksi yang sudah tercatat dengan sub-kategori ini tidak akan terhapus.',

      'pilih_kategori_induk': 'Pilih Kategori Induk',

      'pilih_kategori_induk_baru': 'Pilih Kategori Induk Baru',

      'tidak_ada_induk': 'Tidak ada kategori lain untuk dijadikan induk.',

      'snackbar_convert_sub': '"{name}" telah dijadikan sub-kategori dari "{parent}"',

      'snackbar_move_sub': 'Sub-kategori "{name}" dipindahkan ke "{parent}"',

      'snackbar_promote_main': '"{name}" berhasil dijadikan Kategori Utama',

      'error_empty_cat': 'Nama kategori tidak boleh kosong',

      'error_empty_sub': 'Nama subkategori tidak boleh kosong',

    },

    'en': {

      'title': 'Category Management',

      'kategori': 'categories',

      'sub': 'sub',

      'cari_kategori': 'Search categories...',

      'pengeluaran': 'Expenses',

      'pemasukan': 'Income',

      'pemasukan_pengeluaran': 'Income/Expenses',

      'edit_nama': 'Edit Name',

      'jadikan_sub_kategori': 'Make Sub-Category',

      'hapus': 'Delete',

      'ganti_induk': 'Change Parent',

      'jadikan_kategori_utama': 'Make Main Category',

      'batal': 'Cancel',

      'simpan': 'Save',

      'tambah_kategori': 'Add Category',

      'edit_kategori': 'Edit Category',

      'nama_kategori': 'Category Name',

      'tipe_kategori': 'Category Type',

      'keduanya': 'Both',

      'ikon_kustom': 'Custom Icon',

      'ikon_kustom_dipilih': 'Custom Icon Selected',

      'unggah_ikon_kustom': 'Upload Custom Icon',

      'pilih_ikon': 'Select Icon:',

      'tambah_sub_kategori': 'Add Sub-category',

      'info_banner_sub': 'Sub-category type will follow the parent category type',

      'hapus_kategori_title': 'Delete Category?',

      'hapus_kategori_desc': 'Are you sure you want to delete category "{name}"? Recorded transactions with this category won\'t be deleted.',

      'hapus_sub_kategori_title': 'Delete Sub-category?',

      'hapus_sub_kategori_desc': 'Are you sure you want to delete sub-category "{name}"? Recorded transactions with this sub-category won\'t be deleted.',

      'pilih_kategori_induk': 'Select Parent Category',

      'pilih_kategori_induk_baru': 'Select New Parent Category',

      'tidak_ada_induk': 'No other categories to use as parent.',

      'snackbar_convert_sub': '"{name}" has been made a sub-category of "{parent}"',

      'snackbar_move_sub': 'Sub-category "{name}" moved to "{parent}"',

      'snackbar_promote_main': '"{name}" successfully made a Main Category',

      'error_empty_cat': 'Category name cannot be empty',

      'error_empty_sub': 'Subcategory name cannot be empty',

    }

  };

}



class ManajemenKategoriScreen extends StatefulWidget {

  final List<Map<String, dynamic>> categories;

  final bool isDark;

  final String appLanguage;

  final Function(List<Map<String, dynamic>>) onChanged;



  const ManajemenKategoriScreen({

    super.key,

    required this.categories,

    required this.isDark,

    required this.appLanguage,

    required this.onChanged,

  });



  @override

  State<ManajemenKategoriScreen> createState() => _ManajemenKategoriScreenState();

}



class _ManajemenKategoriScreenState extends State<ManajemenKategoriScreen> {

  late List<Map<String, dynamic>> _localCats;

  bool _isSearchActive = false;

  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  final Set<String> _expandedCategoryKeys = {};



  @override

  void initState() {

    super.initState();

    _localCats = List<Map<String, dynamic>>.from(widget.categories);

    _searchController.addListener(() {

      setState(() {

        _searchQuery = _searchController.text;

      });

    });

  }



  @override

  void dispose() {

    _searchController.dispose();

    super.dispose();

  }



  void _triggerUpdate() {

    widget.onChanged(_localCats);

  }



  int get _totalSubcategories {

    int total = 0;

    for (final c in _localCats) {

      if (c['subcategories'] != null) {

        total += (c['subcategories'] as List).length;

      }

    }

    return total;

  }



  _KategoriTranslation get _t => _KategoriTranslation(widget.appLanguage);



  void _showAddSubcategoryDialog(Map<String, dynamic> cat) async {

    final result = await showDialog<Map<String, dynamic>>(

      context: context,

      builder: (ctx) => TambahSubKategoriDialog(

        parentCategory: cat,

        isDark: widget.isDark,

        appLanguage: widget.appLanguage,

      ),

    );



    if (result != null) {

      setState(() {

        final List<dynamic> subs = List<dynamic>.from(cat['subcategories'] ?? []);

        subs.add(result);

        cat['subcategories'] = subs;

      });

      _triggerUpdate();

    }

  }



  void _showDeleteConfirmDialog(Map<String, dynamic> cat) {

    final colors = NectarTheme(widget.isDark);

    showDialog(

      context: context,

      builder: (ctx) => AlertDialog(

        backgroundColor: colors.card,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

        title: Text(_t.get('hapus_kategori_title'), style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold)),

        content: Text(

          _t.get('hapus_kategori_desc', args: {'name': cat['name'] ?? ''}),

          style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),

        ),

        actions: [

          TextButton(

            onPressed: () => Navigator.pop(ctx),

            child: Text(_t.get('batal'), style: GoogleFonts.outfit(color: colors.textMuted)),

          ),

          ElevatedButton(

            style: ElevatedButton.styleFrom(backgroundColor: colors.red, elevation: 0),

            onPressed: () {

              setState(() {

                _localCats.removeWhere((c) => c['key'] == cat['key']);

              });

              _triggerUpdate();

              Navigator.pop(ctx);

            },

            child: Text(_t.get('hapus'), style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),

          ),

        ],

      ),

    );

  }



  void _showConvertToSubcategoryDialog(Map<String, dynamic> cat) async {

    final targets = _localCats.where((c) => c['key'] != cat['key']).toList();

    final parent = await showDialog<Map<String, dynamic>>(

      context: context,

      builder: (ctx) {

        final dialogColors = NectarTheme(widget.isDark);

        return AlertDialog(

          backgroundColor: dialogColors.card,

          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

          title: Text(_t.get('pilih_kategori_induk'), style: GoogleFonts.outfit(color: dialogColors.text, fontWeight: FontWeight.bold, fontSize: 16)),

          content: targets.isEmpty

              ? Text(_t.get('tidak_ada_induk'), style: GoogleFonts.outfit(color: dialogColors.textSub, fontSize: 13))

              : SizedBox(

                  width: double.maxFinite,

                  child: ListView.builder(

                    shrinkWrap: true,

                    itemCount: targets.length,

                    itemBuilder: (context, index) {

                      final target = targets[index];

                      return ListTile(

                        contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),

                        leading: CategoryIconWidget(

                          categoryName: target['key'] ?? target['name'],

                          size: 24,

                        ),

                        title: Text(

                          target['name'] as String,

                          style: GoogleFonts.outfit(color: dialogColors.text, fontSize: 14),

                        ),

                        onTap: () {

                          Navigator.pop(ctx, target);

                        },

                      );

                    },

                  ),

                ),

          actions: [

            TextButton(

              onPressed: () => Navigator.pop(ctx),

              child: Text(_t.get('batal'), style: GoogleFonts.outfit(color: dialogColors.textMuted)),

            ),

          ],

        );

      },

    );



    if (parent != null) {

      setState(() {

        final newSub = {

          'name': cat['name'],

          'iconCodePoint': cat['iconCodePoint'],

          'iconFontFamily': cat['iconFontFamily'],

          'customIconBase64': cat['customIconBase64'],

          'emoji': cat['emoji'],

        };

        final List<dynamic> subs = List<dynamic>.from(parent['subcategories'] ?? []);

        subs.add(newSub);

        parent['subcategories'] = subs;



        _localCats.removeWhere((c) => c['key'] == cat['key']);

      });

      _triggerUpdate();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(

          content: Text(_t.get('snackbar_convert_sub', args: {'name': cat['name'], 'parent': parent['name']})),

        ),

      );

    }

  }



  void _showEditSubcategoryDialog(Map<String, dynamic> cat, Map<String, dynamic> sub) async {

    final result = await showDialog<Map<String, dynamic>>(

      context: context,

      builder: (ctx) => TambahSubKategoriDialog(

        parentCategory: cat,

        subCategoryToEdit: sub,

        isDark: widget.isDark,

        appLanguage: widget.appLanguage,

      ),

    );



    if (result != null) {

      setState(() {

        final List<dynamic> subs = List<dynamic>.from(cat['subcategories'] ?? []);

        final idx = subs.indexWhere((s) => s['name'] == sub['name']);

        if (idx != -1) {

          subs[idx] = result;

        }

        cat['subcategories'] = subs;

      });

      _triggerUpdate();

    }

  }



  void _showChangeParentDialog(Map<String, dynamic> currentParent, Map<String, dynamic> sub) async {

    final targets = _localCats.where((c) => c['key'] != currentParent['key']).toList();

    final newParent = await showDialog<Map<String, dynamic>>(

      context: context,

      builder: (ctx) {

        final dialogColors = NectarTheme(widget.isDark);

        return AlertDialog(

          backgroundColor: dialogColors.card,

          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

          title: Text(_t.get('pilih_kategori_induk_baru'), style: GoogleFonts.outfit(color: dialogColors.text, fontWeight: FontWeight.bold, fontSize: 16)),

          content: targets.isEmpty

              ? Text(_t.get('tidak_ada_induk'), style: GoogleFonts.outfit(color: dialogColors.textSub, fontSize: 13))

              : SizedBox(

                  width: double.maxFinite,

                  child: ListView.builder(

                    shrinkWrap: true,

                    itemCount: targets.length,

                    itemBuilder: (context, index) {

                      final target = targets[index];

                      return ListTile(

                        contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),

                        leading: CategoryIconWidget(

                          categoryName: target['key'] ?? target['name'],

                          size: 24,

                        ),

                        title: Text(

                          target['name'] as String,

                          style: GoogleFonts.outfit(color: dialogColors.text, fontSize: 14),

                        ),

                        onTap: () {

                          Navigator.pop(ctx, target);

                        },

                      );

                    },

                  ),

                ),

          actions: [

            TextButton(

              onPressed: () => Navigator.pop(ctx),

              child: Text(_t.get('batal'), style: GoogleFonts.outfit(color: dialogColors.textMuted)),

            ),

          ],

        );

      },

    );



    if (newParent != null) {

      setState(() {

        final List<dynamic> newSubs = List<dynamic>.from(newParent['subcategories'] ?? []);

        newSubs.add(sub);

        newParent['subcategories'] = newSubs;



        final List<dynamic> oldSubs = List<dynamic>.from(currentParent['subcategories'] ?? []);

        oldSubs.removeWhere((s) => s['name'] == sub['name']);

        currentParent['subcategories'] = oldSubs;

      });

      _triggerUpdate();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(

          content: Text(_t.get('snackbar_move_sub', args: {'name': sub['name'], 'parent': newParent['name']})),

        ),

      );

    }

  }



  void _promoteToMainCategory(Map<String, dynamic> parent, Map<String, dynamic> sub) {

    setState(() {

      final newMain = {

        'key': 'cat-${DateTime.now().millisecondsSinceEpoch}',

        'name': sub['name'],

        'type': parent['type'] ?? 'expense',

        'iconCodePoint': sub['iconCodePoint'],

        'iconFontFamily': sub['iconFontFamily'],

        'customIconBase64': sub['customIconBase64'],

        'emoji': sub['emoji'],

        'subcategories': <dynamic>[],

      };

      _localCats.add(newMain);



      final List<dynamic> subs = List<dynamic>.from(parent['subcategories'] ?? []);

      subs.removeWhere((s) => s['name'] == sub['name']);

      parent['subcategories'] = subs;

    });

    _triggerUpdate();

    ScaffoldMessenger.of(context).showSnackBar(

      SnackBar(

        content: Text(_t.get('snackbar_promote_main', args: {'name': sub['name']})),

      ),

    );

  }



  void _showDeleteSubcategoryConfirmDialog(Map<String, dynamic> parent, Map<String, dynamic> sub) {

    final colors = NectarTheme(widget.isDark);

    showDialog(

      context: context,

      builder: (ctx) => AlertDialog(

        backgroundColor: colors.card,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

        title: Text(_t.get('hapus_sub_kategori_title'), style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold)),

        content: Text(

          _t.get('hapus_sub_kategori_desc', args: {'name': sub['name'] ?? ''}),

          style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),

        ),

        actions: [

          TextButton(

            onPressed: () => Navigator.pop(ctx),

            child: Text(_t.get('batal'), style: GoogleFonts.outfit(color: colors.textMuted)),

          ),

          ElevatedButton(

            style: ElevatedButton.styleFrom(backgroundColor: colors.red, elevation: 0),

            onPressed: () {

              setState(() {

                final List<dynamic> subs = List<dynamic>.from(parent['subcategories'] ?? []);

                subs.removeWhere((s) => s['name'] == sub['name']);

                parent['subcategories'] = subs;

              });

              _triggerUpdate();

              Navigator.pop(ctx);

            },

            child: Text(_t.get('hapus'), style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),

          ),

        ],

      ),

    );

  }



  void _showAddEditCategoryDialog(Map<String, dynamic>? catToEdit) async {

    final result = await showDialog<Map<String, dynamic>>(

      context: context,

      builder: (ctx) => TambahKategoriDialog(

        categoryToEdit: catToEdit,

        isDark: widget.isDark,

        appLanguage: widget.appLanguage,

      ),

    );



    if (result != null) {

      setState(() {

        if (catToEdit != null) {

          final idx = _localCats.indexWhere((c) => c['key'] == catToEdit['key']);

          if (idx != -1) {

            _localCats[idx] = result;

          }

        } else {

          _localCats.add(result);

        }

      });

      _triggerUpdate();

    }

  }



  Color _getCategoryColor(String type) {

    switch (type) {

      case 'income':

        return const Color(0xFF00D68F);

      case 'both':

        return const Color(0xFF1A73E8);

      case 'expense':

      default:

        return const Color(0xFFFF4757);

    }

  }



  IconData _getCategoryIconData(Map<String, dynamic> cat) {

    if (cat['iconCodePoint'] != null) {

      return IconData(

        cat['iconCodePoint'] as int,

        fontFamily: (cat['iconFontFamily'] as String?) ?? 'MaterialIcons',

      );

    }

    return Icons.credit_card_rounded;

  }



  Widget _buildSectionHeader(String label, Color color) {

    return Padding(

      padding: const EdgeInsets.symmetric(vertical: 14),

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

          Text(

            label.toUpperCase(),

            style: GoogleFonts.outfit(

              color: color,

              fontSize: 11,

              fontWeight: FontWeight.bold,

              letterSpacing: 1.2,

            ),

          ),

          const SizedBox(width: 8),

          Expanded(

            child: Container(

              height: 1,

              color: color.withOpacity(0.15),

            ),

          ),

        ],

      ),

    );

  }



  Widget _buildCategoryCard(NectarTheme colors, Map<String, dynamic> cat) {

    final type = (cat['type'] as String?) ?? 'expense';

    final name = (cat['name'] as String?) ?? '';

    final color = _getCategoryColor(type);

    final iconData = _getCategoryIconData(cat);

    final customIconBase64 = cat['customIconBase64'] as String?;

    final key = cat['key'] as String;



    final subCategories = List<Map<String, dynamic>>.from(

        (cat['subcategories'] as List<dynamic>?)?.map((s) => Map<String, dynamic>.from(s)) ?? []);

    final isExpanded = _expandedCategoryKeys.contains(key);



    return Column(

      crossAxisAlignment: CrossAxisAlignment.start,

      children: [

        // Parent Card Container

        Container(

          margin: const EdgeInsets.only(bottom: 12),

          padding: const EdgeInsets.all(14),

          decoration: BoxDecoration(

            color: colors.card,

            borderRadius: BorderRadius.circular(18),

            border: Border.all(color: colors.border),

          ),

          child: Row(

            children: [

              // Tinted squircle icon box

              Container(

                width: 48,

                height: 48,

                decoration: BoxDecoration(

                  color: color.withOpacity(0.08),

                  borderRadius: BorderRadius.circular(14),

                ),

                child: Center(

                  child: customIconBase64 != null

                      ? ClipRRect(

                          borderRadius: BorderRadius.circular(10),

                          child: Image.memory(

                            base64Decode(customIconBase64),

                            width: 24,

                            height: 24,

                            fit: BoxFit.cover,

                          ),

                        )

                      : cat['iconCodePoint'] != null

                          ? Icon(iconData, color: color, size: 24)

                          : Text(

                              (cat['emoji'] as String?) ?? '📁',

                              style: const TextStyle(fontSize: 20),

                            ),

                ),

              ),

              const SizedBox(width: 14),

              // Name and subcategory list preview

              Expanded(

                child: Column(

                  crossAxisAlignment: CrossAxisAlignment.start,

                  mainAxisAlignment: MainAxisAlignment.center,

                  children: [

                    Text(

                      name,

                      style: GoogleFonts.outfit(

                        color: colors.text,

                        fontWeight: FontWeight.bold,

                        fontSize: 15,

                      ),

                    ),

                    if (subCategories.isNotEmpty) ...[

                      const SizedBox(height: 3),

                      Text(

                        subCategories.map((s) => s['name']).join(', '),

                        style: GoogleFonts.outfit(

                          color: colors.textMuted,

                          fontSize: 11,

                        ),

                        maxLines: 1,

                        overflow: TextOverflow.ellipsis,

                      ),

                    ],

                  ],

                ),

              ),

              const SizedBox(width: 8),

              // Trailing elements

              Row(

                mainAxisSize: MainAxisSize.min,

                children: [

                  // Expand/collapse arrow if has subcategories

                  if (subCategories.isNotEmpty) ...[

                    GestureDetector(

                      onTap: () {

                        setState(() {

                          if (isExpanded) {

                            _expandedCategoryKeys.remove(key);

                          } else {

                            _expandedCategoryKeys.add(key);

                          }

                        });

                      },

                      child: Container(

                        width: 32,

                        height: 32,

                        alignment: Alignment.center,

                        child: Icon(

                          isExpanded

                              ? Icons.keyboard_arrow_up_rounded

                              : Icons.keyboard_arrow_down_rounded,

                          color: colors.textMuted,

                          size: 22,

                        ),

                      ),

                    ),

                    const SizedBox(width: 4),

                  ],

                  // Blueish circle plus button

                  GestureDetector(

                    onTap: () => _showAddSubcategoryDialog(cat),

                    child: Container(

                      width: 32,

                      height: 32,

                      decoration: BoxDecoration(

                        color: colors.accent.withOpacity(0.08),

                        shape: BoxShape.circle,

                      ),

                      child: Icon(Icons.add_rounded, color: colors.accent, size: 18),

                    ),

                  ),

                  const SizedBox(width: 8),

                  // Menu three dots (Popup menu button)

                  PopupMenuButton<String>(

                    icon: Icon(Icons.more_vert_rounded, color: colors.textMuted),

                    color: colors.card,

                    surfaceTintColor: Colors.transparent,

                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                    onSelected: (val) {

                      if (val == 'edit') {

                        _showAddEditCategoryDialog(cat);

                      } else if (val == 'convert_to_sub') {

                        _showConvertToSubcategoryDialog(cat);

                      } else if (val == 'delete') {

                        _showDeleteConfirmDialog(cat);

                      }

                    },

                    itemBuilder: (ctx) => [

                      PopupMenuItem(

                        value: 'edit',

                        child: Row(

                          children: [

                            Icon(Icons.edit_square, color: colors.text, size: 16),

                            const SizedBox(width: 8),

                            Text(_t.get('edit_nama'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),

                          ],

                        ),

                      ),

                      PopupMenuItem(

                        value: 'convert_to_sub',

                        child: Row(

                          children: [

                            Icon(Icons.subdirectory_arrow_right_rounded, color: colors.accent, size: 16),

                            const SizedBox(width: 8),

                            Text(_t.get('jadikan_sub_kategori'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),

                          ],

                        ),

                      ),

                      PopupMenuItem(

                        value: 'delete',

                        child: Row(

                          children: [

                            Icon(Icons.delete_rounded, color: colors.red, size: 16),

                            const SizedBox(width: 8),

                            Text(_t.get('hapus'), style: GoogleFonts.outfit(color: colors.red, fontSize: 13)),

                          ],

                        ),

                      ),

                    ],

                  ),

                ],

              ),

            ],

          ),

        ),



        // Expanded subcategories list

        if (isExpanded && subCategories.isNotEmpty)

          ...subCategories.map((sub) => _buildSubcategoryCard(colors, cat, sub, color)),

      ],

    );

  }



  Widget _buildSubcategoryCard(

      NectarTheme colors, Map<String, dynamic> parentCat, Map<String, dynamic> sub, Color parentColor) {

    final subName = (sub['name'] as String?) ?? '';

    final subCustomIconBase64 = sub['customIconBase64'] as String?;

    final subIconCodePoint = sub['iconCodePoint'] as int?;



    IconData subIconData = Icons.credit_card_rounded;

    if (subIconCodePoint != null) {

      subIconData = IconData(

        subIconCodePoint,

        fontFamily: (sub['iconFontFamily'] as String?) ?? 'MaterialIcons',

      );

    }



    return Container(

      margin: const EdgeInsets.only(left: 32, bottom: 8),

      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),

      decoration: BoxDecoration(

        color: colors.card.withOpacity(0.6),

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: colors.border.withOpacity(0.5)),

      ),

      child: Row(

        children: [

          // Subcategory icon box

          Container(

            width: 38,

            height: 38,

            decoration: BoxDecoration(

              color: parentColor.withOpacity(0.06),

              borderRadius: BorderRadius.circular(12),

            ),

            child: Center(

              child: subCustomIconBase64 != null && subCustomIconBase64.isNotEmpty

                  ? ClipRRect(

                      borderRadius: BorderRadius.circular(8),

                      child: Image.memory(

                        base64Decode(subCustomIconBase64),

                        width: 20,

                        height: 20,

                        fit: BoxFit.cover,

                      ),

                    )

                  : subIconCodePoint != null

                      ? Icon(subIconData, color: parentColor, size: 18)

                      : Text(

                          (sub['emoji'] as String?) ?? '📁',

                          style: const TextStyle(fontSize: 16),

                        ),

            ),

          ),

          const SizedBox(width: 12),

          // Subcategory Name

          Expanded(

            child: Text(

              subName,

              style: GoogleFonts.outfit(

                color: colors.textSub,

                fontWeight: FontWeight.w600,

                fontSize: 13.5,

              ),

            ),

          ),

          // Subcategory actions

          PopupMenuButton<String>(

            icon: Icon(Icons.more_vert_rounded, color: colors.textMuted, size: 20),

            color: colors.card,

            surfaceTintColor: Colors.transparent,

            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

            onSelected: (val) {

              if (val == 'edit') {

                _showEditSubcategoryDialog(parentCat, sub);

              } else if (val == 'change_parent') {

                _showChangeParentDialog(parentCat, sub);

              } else if (val == 'make_main') {

                _promoteToMainCategory(parentCat, sub);

              } else if (val == 'delete') {

                _showDeleteSubcategoryConfirmDialog(parentCat, sub);

              }

            },

            itemBuilder: (ctx) => [

              PopupMenuItem(

                value: 'edit',

                child: Row(

                  children: [

                    Icon(Icons.edit_square, color: colors.text, size: 16),

                    const SizedBox(width: 8),

                    Text(_t.get('edit_nama'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),

                  ],

                ),

              ),

              PopupMenuItem(

                value: 'change_parent',

                child: Row(

                  children: [

                    Icon(Icons.subdirectory_arrow_right_rounded, color: colors.accent, size: 16),

                    const SizedBox(width: 8),

                    Text(_t.get('ganti_induk'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),

                  ],

                ),

              ),

              PopupMenuItem(

                value: 'make_main',

                child: Row(

                  children: [

                    const Icon(Icons.alt_route_rounded, color: Color(0xFFFFB300), size: 16),

                    const SizedBox(width: 8),

                    Text(_t.get('jadikan_kategori_utama'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),

                  ],

                ),

              ),

              PopupMenuItem(

                value: 'delete',

                child: Row(

                  children: [

                    Icon(Icons.delete_rounded, color: colors.red, size: 16),

                    const SizedBox(width: 8),

                    Text(_t.get('hapus'), style: GoogleFonts.outfit(color: colors.red, fontSize: 13)),

                  ],

                ),

              ),

            ],

          ),

        ],

      ),

    );

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(widget.isDark);



    // Filter categories by search query

    final filteredCats = _localCats.where((c) {

      final name = (c['name'] as String?) ?? '';

      return name.toLowerCase().contains(_searchQuery.toLowerCase());

    }).toList();



    // Grouping

    final expenseCats = filteredCats.where((c) => c['type'] == 'expense' || c['type'] == null).toList();

    final incomeCats = filteredCats.where((c) => c['type'] == 'income').toList();

    final bothCats = filteredCats.where((c) => c['type'] == 'both').toList();



    final mainWidget = Scaffold(

      backgroundColor: colors.bg,

      appBar: PreferredSize(

        preferredSize: const Size.fromHeight(70),

        child: Padding(

          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),

          child: SafeArea(

            child: Row(

              children: [

                // Back Button (Rounded Box)

                GestureDetector(

                  onTap: () => Navigator.pop(context),

                  child: Container(

                    width: 44,

                    height: 44,

                    decoration: BoxDecoration(

                      color: colors.card,

                      borderRadius: BorderRadius.circular(12),

                      border: Border.all(color: colors.border),

                    ),

                    child: Icon(Icons.chevron_left_rounded, color: colors.text),

                  ),

                ),

                const SizedBox(width: 14),

                // Title and subtitle

                Expanded(

                  child: Column(

                    mainAxisAlignment: MainAxisAlignment.center,

                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [

                      Text(

                        _t.get('title'),

                        style: GoogleFonts.outfit(

                          color: colors.text,

                          fontSize: 18,

                          fontWeight: FontWeight.bold,

                        ),

                      ),

                      Text(

                        '${_localCats.length} ${_t.get('kategori')} • $_totalSubcategories ${_t.get('sub')}',

                        style: GoogleFonts.outfit(

                          color: colors.textMuted,

                          fontSize: 11,

                        ),

                      ),

                    ],

                  ),

                ),

                // Search Button (Rounded Box)

                GestureDetector(

                  onTap: () {

                    setState(() {

                      _isSearchActive = !_isSearchActive;

                      if (!_isSearchActive) _searchController.clear();

                    });

                  },

                  child: Container(

                    width: 44,

                    height: 44,

                    decoration: BoxDecoration(

                      color: colors.card,

                      borderRadius: BorderRadius.circular(12),

                      border: Border.all(color: colors.border),

                    ),

                    child: Icon(

                      _isSearchActive ? Icons.close_rounded : Icons.search_rounded,

                      color: colors.text,

                    ),

                  ),

                ),

                const SizedBox(width: 10),

                // Plus Button (Rounded blue box with shadow)

                GestureDetector(

                  onTap: () => _showAddEditCategoryDialog(null),

                  child: Container(

                    width: 44,

                    height: 44,

                    decoration: BoxDecoration(

                      color: colors.accent,

                      borderRadius: BorderRadius.circular(12),

                      boxShadow: [

                        BoxShadow(

                          color: colors.accent.withOpacity(0.3),

                          blurRadius: 8,

                          offset: const Offset(0, 4),

                        ),

                      ],

                    ),

                    child: const Icon(Icons.add_rounded, color: Colors.white),

                  ),

                ),

              ],

            ),

          ),

        ),

      ),

      body: ListView(

        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),

        children: [

          // Search Field if Active

          if (_isSearchActive)

            Padding(

              padding: const EdgeInsets.only(bottom: 12),

              child: TextField(

                controller: _searchController,

                autofocus: true,

                style: GoogleFonts.outfit(color: colors.text, fontSize: 14),

                decoration: InputDecoration(

                  hintText: _t.get('cari_kategori'),

                  hintStyle: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),

                  prefixIcon: Icon(Icons.search, color: colors.textMuted, size: 18),

                  filled: true,

                  fillColor: colors.card,

                  contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),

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

                    borderSide: BorderSide(color: colors.accent),

                  ),

                ),

              ),

            ),

          // Sections

          if (expenseCats.isNotEmpty) ...[

            _buildSectionHeader(_t.get('pengeluaran'), const Color(0xFFFF4757)),

            ...expenseCats.map((c) => _buildCategoryCard(colors, c)),

          ],

          if (incomeCats.isNotEmpty) ...[

            _buildSectionHeader(_t.get('pemasukan'), const Color(0xFF00D68F)),

            ...incomeCats.map((c) => _buildCategoryCard(colors, c)),

          ],

          if (bothCats.isNotEmpty) ...[

            _buildSectionHeader(_t.get('pemasukan_pengeluaran'), const Color(0xFF1A73E8)),

            ...bothCats.map((c) => _buildCategoryCard(colors, c)),

          ],

        ],

      ),

    );



    return Container(

      color: colors.bg,

      child: Center(

        child: ClipRect(

          child: ConstrainedBox(

            constraints: const BoxConstraints(maxWidth: 480),

            child: mainWidget,

          ),

        ),

      ),

    );

  }

}



// ==========================================

// TAMBAH KATEGORI DIALOG

// ==========================================



class TambahKategoriDialog extends StatefulWidget {

  final Map<String, dynamic>? categoryToEdit;

  final bool isDark;

  final String appLanguage;



  const TambahKategoriDialog({

    super.key,

    this.categoryToEdit,

    required this.isDark,

    required this.appLanguage,

  });



  @override

  State<TambahKategoriDialog> createState() => _TambahKategoriDialogState();

}



class _TambahKategoriDialogState extends State<TambahKategoriDialog> {

  final TextEditingController _nameController = TextEditingController();

  String selectedType = 'expense';

  String? customIconBase64;

  IconData? selectedIcon;

  String? selectedEmoji;

  String activeTab = 'icons';



  final List<IconData> iconList = [

    Icons.restaurant_rounded,

    Icons.directions_car_rounded,

    Icons.shopping_cart_rounded,

    Icons.shopping_bag_rounded,

    Icons.receipt_long_rounded,

    Icons.sports_esports_rounded,

    Icons.favorite_rounded,

    Icons.savings_rounded,

    Icons.home_rounded,

    Icons.trending_up_rounded,

    Icons.checkroom_rounded,

    Icons.computer_rounded,

    Icons.credit_card_rounded,

    Icons.monetization_on_rounded,

    Icons.account_balance_wallet_rounded,

    Icons.swap_horiz_rounded,

    Icons.settings_rounded,

    Icons.assignment_rounded,

  ];



  final List<String> emojiList = [

    '🍜', '🚗', '🛒', '🛍️', '🧾', '🎮', '🏥', '🐖', '🏠', '📈', '👗', '💻', '💳', '💰', '👛', '✈️', '☕', '🎬'

  ];



  @override

  void initState() {

    super.initState();

    if (widget.categoryToEdit != null) {

      final cat = widget.categoryToEdit!;

      _nameController.text = (cat['name'] as String?) ?? '';

      selectedType = (cat['type'] as String?) ?? 'expense';

      customIconBase64 = cat['customIconBase64'] as String?;

      if (cat['iconCodePoint'] != null) {

        selectedIcon = IconData(

          cat['iconCodePoint'] as int,

          fontFamily: (cat['iconFontFamily'] as String?) ?? 'MaterialIcons',

        );

      }

      selectedEmoji = cat['emoji'] as String?;

      if (selectedEmoji != null && selectedIcon == null && customIconBase64 == null) {

        activeTab = 'emoji';

      }

    } else {

      selectedIcon = Icons.restaurant_rounded;

    }

  }



  @override

  void dispose() {

    _nameController.dispose();

    super.dispose();

  }



  _KategoriTranslation get _t => _KategoriTranslation(widget.appLanguage);



  void _save() {

    if (_nameController.text.trim().isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(content: Text(_t.get('error_empty_cat'))),

      );

      return;

    }



    String emoji = selectedEmoji ?? '📁';

    if (selectedIcon != null) {

      if (selectedIcon == Icons.restaurant_rounded) {

        emoji = '🍜';

      } else if (selectedIcon == Icons.directions_car_rounded) {

        emoji = '🚗';

      } else if (selectedIcon == Icons.shopping_cart_rounded) {

        emoji = '🛒';

      } else if (selectedIcon == Icons.shopping_bag_rounded) {

        emoji = '🛍️';

      } else if (selectedIcon == Icons.receipt_long_rounded) {

        emoji = '🧾';

      } else if (selectedIcon == Icons.sports_esports_rounded) {

        emoji = '🎮';

      } else if (selectedIcon == Icons.favorite_rounded) {

        emoji = '🏥';

      } else if (selectedIcon == Icons.savings_rounded) {

        emoji = '🐖';

      } else if (selectedIcon == Icons.home_rounded) {

        emoji = '🏠';

      } else if (selectedIcon == Icons.trending_up_rounded) {

        emoji = '📈';

      } else if (selectedIcon == Icons.checkroom_rounded) {

        emoji = '👗';

      } else if (selectedIcon == Icons.computer_rounded) {

        emoji = '💻';

      } else if (selectedIcon == Icons.credit_card_rounded) {

        emoji = '💳';

      } else if (selectedIcon == Icons.monetization_on_rounded) {

        emoji = '💰';

      } else if (selectedIcon == Icons.account_balance_wallet_rounded) {

        emoji = '👛';

      } else if (selectedIcon == Icons.swap_horiz_rounded) {

        emoji = '🔄';

      } else if (selectedIcon == Icons.settings_rounded) {

        emoji = '⚙️';

      } else if (selectedIcon == Icons.assignment_rounded) {

        emoji = '📝';

      }

    }



    final key = widget.categoryToEdit != null

        ? widget.categoryToEdit!['key'] as String

        : 'cat-${DateTime.now().millisecondsSinceEpoch}';



    final result = {

      'key': key,

      'name': _nameController.text.trim(),

      'type': selectedType,

      'iconCodePoint': selectedIcon?.codePoint,

      'iconFontFamily': selectedIcon?.fontFamily,

      'customIconBase64': customIconBase64,

      'emoji': emoji,

      'subcategories': widget.categoryToEdit != null

          ? List<dynamic>.from(widget.categoryToEdit!['subcategories'] ?? [])

          : <dynamic>[],

    };



    Navigator.pop(context, result);

  }



  Widget _buildSegmentItem(NectarTheme colors, String key, String label, IconData icon) {

    final isSelected = selectedType == key;

    return Expanded(

      child: GestureDetector(

        onTap: () => setState(() => selectedType = key),

        child: Container(

          padding: const EdgeInsets.symmetric(vertical: 12),

          decoration: BoxDecoration(

            color: isSelected ? colors.accent : Colors.transparent,

            borderRadius: BorderRadius.horizontal(

              left: key == 'expense' ? const Radius.circular(10) : Radius.zero,

              right: key == 'both' ? const Radius.circular(10) : Radius.zero,

            ),

          ),

          child: Row(

            mainAxisAlignment: MainAxisAlignment.center,

            children: [

              if (isSelected)

                const Icon(Icons.check_rounded, color: Colors.white, size: 14)

              else

                Icon(icon, color: colors.accent, size: 14),

              const SizedBox(width: 4),

              Expanded(

                child: Text(

                  label,

                  style: GoogleFonts.outfit(

                    color: isSelected ? Colors.white : colors.accent,

                    fontWeight: FontWeight.bold,

                    fontSize: 10,

                  ),

                  textAlign: TextAlign.center,

                  overflow: TextOverflow.ellipsis,

                ),

              ),

            ],

          ),

        ),

      ),

    );

  }



  Widget _buildTabItem(NectarTheme colors, String key, String label) {

    final isSelected = activeTab == key;

    return GestureDetector(

      onTap: () => setState(() => activeTab = key),

      child: Container(

        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),

        decoration: BoxDecoration(

          color: isSelected ? colors.accent : Colors.transparent,

          borderRadius: BorderRadius.circular(20),

          border: Border.all(

            color: isSelected ? colors.accent : colors.border,

          ),

        ),

        child: Text(

          label,

          style: GoogleFonts.outfit(

            color: isSelected ? Colors.white : colors.textSub,

            fontWeight: FontWeight.bold,

            fontSize: 13,

          ),

        ),

      ),

    );

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(widget.isDark);



    return Dialog(

      backgroundColor: Colors.transparent,

      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),

      child: Container(

        decoration: BoxDecoration(

          color: colors.card,

          borderRadius: BorderRadius.circular(24),

        ),

        width: 400,

        child: ClipRRect(

          borderRadius: BorderRadius.circular(24),

          child: Column(

            mainAxisSize: MainAxisSize.min,

            children: [

              // Gradient Header

              Container(

                decoration: BoxDecoration(

                  gradient: LinearGradient(

                    colors: [colors.accent, colors.accentLight],

                    begin: Alignment.topLeft,

                    end: Alignment.bottomRight,

                  ),

                ),

                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),

                child: Row(

                  children: [

                    Container(

                      padding: const EdgeInsets.all(6),

                      decoration: BoxDecoration(

                        color: Colors.white,

                        borderRadius: BorderRadius.circular(8),

                      ),

                      child: Icon(Icons.add, color: colors.accent, size: 20),

                    ),

                    const SizedBox(width: 14),

                    Text(

                      widget.categoryToEdit != null ? _t.get('edit_kategori') : _t.get('tambah_kategori'),

                      style: GoogleFonts.outfit(

                        color: Colors.white,

                        fontWeight: FontWeight.bold,

                        fontSize: 18,

                      ),

                    ),

                    const Spacer(),

                    GestureDetector(

                      onTap: () => Navigator.pop(context),

                      child: Container(

                        padding: const EdgeInsets.all(6),

                        decoration: BoxDecoration(

                          color: Colors.white.withOpacity(0.2),

                          borderRadius: BorderRadius.circular(8),

                        ),

                        child: const Icon(Icons.close, color: Colors.white, size: 16),

                      ),

                    ),

                  ],

                ),

              ),

              // Body

              Flexible(

                child: SingleChildScrollView(

                  padding: const EdgeInsets.all(20),

                  child: Column(

                    crossAxisAlignment: CrossAxisAlignment.start,

                    mainAxisSize: MainAxisSize.min,

                    children: [

                      // Nama Kategori

                      Row(

                        children: [

                          Icon(Icons.text_fields_rounded, color: colors.accent, size: 18),

                          const SizedBox(width: 8),

                          Text(

                            _t.get('nama_kategori'),

                            style: GoogleFonts.outfit(

                              color: colors.accent,

                              fontWeight: FontWeight.bold,

                              fontSize: 14,

                            ),

                          ),

                        ],

                      ),

                      const SizedBox(height: 8),

                      TextField(

                        controller: _nameController,

                        style: GoogleFonts.outfit(color: colors.text),

                        decoration: InputDecoration(

                          hintText: _t.get('nama_kategori'),

                          hintStyle: GoogleFonts.outfit(color: colors.textMuted),

                          filled: true,

                          fillColor: colors.elevatedCard,

                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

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

                            borderSide: BorderSide(color: colors.accent),

                          ),

                        ),

                      ),

                      const SizedBox(height: 18),

                      // Tipe Kategori

                      Row(

                        children: [

                          Icon(Icons.local_offer_rounded, color: colors.accent, size: 18),

                          const SizedBox(width: 8),

                          Text(

                            _t.get('tipe_kategori'),

                            style: GoogleFonts.outfit(

                              color: colors.accent,

                              fontWeight: FontWeight.bold,

                              fontSize: 14,

                            ),

                          ),

                        ],

                      ),

                      const SizedBox(height: 8),

                      Container(

                        decoration: BoxDecoration(

                          border: Border.all(color: colors.accent),

                          borderRadius: BorderRadius.circular(12),

                        ),

                        child: Row(

                          children: [

                            _buildSegmentItem(colors, 'expense', _t.get('pengeluaran'), Icons.arrow_upward_rounded),

                            _buildSegmentItem(colors, 'income', _t.get('pemasukan'), Icons.arrow_downward_rounded),

                            _buildSegmentItem(colors, 'both', _t.get('keduanya'), Icons.account_balance_wallet_rounded),

                          ],

                        ),

                      ),

                      const SizedBox(height: 18),

                      // Ikon Kustom

                      Row(

                        children: [

                          const Icon(Icons.military_tech_rounded, color: Colors.amber, size: 18),

                          const SizedBox(width: 8),

                          Text(

                            _t.get('ikon_kustom'),

                            style: GoogleFonts.outfit(

                              color: Colors.amber,

                              fontWeight: FontWeight.bold,

                              fontSize: 14,

                            ),

                          ),

                        ],

                      ),

                      const SizedBox(height: 8),

                      GestureDetector(

                        onTap: () async {

                          final picker = ImagePicker();

                          final XFile? image = await picker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1024,
                            maxHeight: 1024,
                            imageQuality: 80,
                          );

                          if (image != null) {

                            final bytes = await image.readAsBytes();

                            setState(() {

                              customIconBase64 = base64Encode(bytes);

                              selectedIcon = null;

                              selectedEmoji = null;

                            });

                          }

                        },

                        child: Container(

                          width: double.infinity,

                          padding: const EdgeInsets.symmetric(vertical: 14),

                          decoration: BoxDecoration(

                            border: Border.all(color: Colors.amber, width: 2),

                            borderRadius: BorderRadius.circular(12),

                            color: Colors.amber.withOpacity(0.04),

                          ),

                          child: Row(

                            mainAxisAlignment: MainAxisAlignment.center,

                            children: [

                              const Icon(Icons.military_tech_rounded, color: Colors.amber),

                              const SizedBox(width: 8),

                              Text(

                                customIconBase64 != null ? _t.get('ikon_kustom_dipilih') : _t.get('unggah_ikon_kustom'),

                                style: GoogleFonts.outfit(

                                  color: Colors.amber,

                                  fontWeight: FontWeight.bold,

                                ),

                              ),

                            ],

                          ),

                        ),

                      ),

                      const SizedBox(height: 18),

                      // Pilih Ikon

                      Row(

                        children: [

                          Icon(Icons.face_unlock_rounded, color: colors.accent, size: 18),

                          const SizedBox(width: 8),

                          Text(

                            _t.get('pilih_ikon'),

                            style: GoogleFonts.outfit(

                              color: colors.accent,

                              fontWeight: FontWeight.bold,

                              fontSize: 14,

                            ),

                          ),

                        ],

                      ),

                      const SizedBox(height: 8),

                      Row(

                        children: [

                          _buildTabItem(colors, 'icons', 'Icons'),

                          const SizedBox(width: 12),

                          _buildTabItem(colors, 'emoji', 'Emoji'),

                        ],

                      ),

                      const SizedBox(height: 14),

                      // Grid List

                      Container(

                        padding: const EdgeInsets.all(10),

                        decoration: BoxDecoration(

                          color: colors.elevatedCard,

                          borderRadius: BorderRadius.circular(16),

                          border: Border.all(color: colors.border),

                        ),

                        height: 180,

                        child: GridView.builder(

                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(

                            crossAxisCount: 5,

                            crossAxisSpacing: 8,

                            mainAxisSpacing: 8,

                          ),

                          itemCount: activeTab == 'icons' ? iconList.length : emojiList.length,

                          itemBuilder: (ctx, idx) {

                            if (activeTab == 'icons') {

                              final icon = iconList[idx];

                              final isSelected = selectedIcon == icon && customIconBase64 == null;

                              return GestureDetector(

                                onTap: () {

                                  setState(() {

                                    selectedIcon = icon;

                                    selectedEmoji = null;

                                    customIconBase64 = null;

                                  });

                                },

                                child: Container(

                                  decoration: BoxDecoration(

                                    color: isSelected ? colors.accent.withOpacity(0.1) : colors.card,

                                    borderRadius: BorderRadius.circular(10),

                                    border: Border.all(

                                      color: isSelected ? colors.accent : colors.border,

                                      width: isSelected ? 2 : 1,

                                    ),

                                  ),

                                  child: Icon(

                                    icon,

                                    color: isSelected ? colors.accent : colors.textSub,

                                    size: 20,

                                  ),

                                ),

                              );

                            } else {

                              final emoji = emojiList[idx];

                              final isSelected = selectedEmoji == emoji && customIconBase64 == null;

                              return GestureDetector(

                                onTap: () {

                                  setState(() {

                                    selectedEmoji = emoji;

                                    selectedIcon = null;

                                    customIconBase64 = null;

                                  });

                                },

                                child: Container(

                                  decoration: BoxDecoration(

                                    color: isSelected ? colors.accent.withOpacity(0.1) : colors.card,

                                    borderRadius: BorderRadius.circular(10),

                                    border: Border.all(

                                      color: isSelected ? colors.accent : colors.border,

                                      width: isSelected ? 2 : 1,

                                    ),

                                  ),

                                  alignment: Alignment.center,

                                  child: Text(

                                    emoji,

                                    style: const TextStyle(fontSize: 18),

                                  ),

                                ),

                              );

                            }

                          },

                        ),

                      ),

                    ],

                  ),

                ),

              ),

              // Bottom Buttons

              Padding(

                padding: const EdgeInsets.all(20),

                child: Row(

                  children: [

                    Expanded(

                      child: OutlinedButton(

                        style: OutlinedButton.styleFrom(

                          side: BorderSide(color: colors.border),

                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                          padding: const EdgeInsets.symmetric(vertical: 14),

                        ),

                        onPressed: () => Navigator.pop(context),

                        child: Text(

                          _t.get('batal'),

                          style: GoogleFonts.outfit(

                            color: colors.textSub,

                            fontWeight: FontWeight.bold,

                          ),

                        ),

                      ),

                    ),

                    const SizedBox(width: 12),

                    Expanded(

                      child: ElevatedButton(

                        style: ElevatedButton.styleFrom(

                          backgroundColor: colors.accent,

                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                          padding: const EdgeInsets.symmetric(vertical: 14),

                          elevation: 0,

                        ),

                        onPressed: _save,

                        child: Text(

                          _t.get('simpan'),

                          style: GoogleFonts.outfit(

                            color: Colors.white,

                            fontWeight: FontWeight.bold,

                          ),

                        ),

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

}



// ==========================================

// TAMBAH SUB-KATEGORI DIALOG

// ==========================================



class TambahSubKategoriDialog extends StatefulWidget {

  final Map<String, dynamic> parentCategory;

  final Map<String, dynamic>? subCategoryToEdit;

  final bool isDark;

  final String appLanguage;



  const TambahSubKategoriDialog({

    super.key,

    required this.parentCategory,

    this.subCategoryToEdit,

    required this.isDark,

    required this.appLanguage,

  });



  @override

  State<TambahSubKategoriDialog> createState() => _TambahSubKategoriDialogState();

}



class _TambahSubKategoriDialogState extends State<TambahSubKategoriDialog> {

  final TextEditingController _nameController = TextEditingController();

  String? customIconBase64;

  IconData? selectedIcon;

  String? selectedEmoji;

  String activeTab = 'icons';



  final List<IconData> iconList = [

    Icons.restaurant_rounded,

    Icons.directions_car_rounded,

    Icons.shopping_cart_rounded,

    Icons.shopping_bag_rounded,

    Icons.receipt_long_rounded,

    Icons.sports_esports_rounded,

    Icons.favorite_rounded,

    Icons.savings_rounded,

    Icons.home_rounded,

    Icons.trending_up_rounded,

    Icons.checkroom_rounded,

    Icons.computer_rounded,

    Icons.credit_card_rounded,

    Icons.monetization_on_rounded,

    Icons.account_balance_wallet_rounded,

    Icons.swap_horiz_rounded,

    Icons.settings_rounded,

    Icons.assignment_rounded,

  ];



  final List<String> emojiList = [

    '🍜', '🚗', '🛒', '🛍️', '🧾', '🎮', '🏥', '🐖', '🏠', '📈', '👗', '💻', '💳', '💰', '👛', '✈️', '☕', '🎬'

  ];



  @override

  void initState() {

    super.initState();

    if (widget.subCategoryToEdit != null) {

      final sub = widget.subCategoryToEdit!;

      _nameController.text = (sub['name'] as String?) ?? '';

      customIconBase64 = sub['customIconBase64'] as String?;

      if (sub['iconCodePoint'] != null) {

        selectedIcon = IconData(

          sub['iconCodePoint'] as int,

          fontFamily: (sub['iconFontFamily'] as String?) ?? 'MaterialIcons',

        );

      }

      selectedEmoji = sub['emoji'] as String?;

      if (selectedEmoji != null && selectedIcon == null && customIconBase64 == null) {

        activeTab = 'emoji';

      }

    } else {

      selectedIcon = Icons.restaurant_rounded;

    }

  }



  @override

  void dispose() {

    _nameController.dispose();

    super.dispose();

  }



  _KategoriTranslation get _t => _KategoriTranslation(widget.appLanguage);



  void _save() {

    if (_nameController.text.trim().isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(content: Text(_t.get('error_empty_sub'))),

      );

      return;

    }



    String emoji = selectedEmoji ?? '📁';

    if (selectedIcon != null) {

      if (selectedIcon == Icons.restaurant_rounded) {

        emoji = '🍜';

      } else if (selectedIcon == Icons.directions_car_rounded) {

        emoji = '🚗';

      } else if (selectedIcon == Icons.shopping_cart_rounded) {

        emoji = '🛒';

      } else if (selectedIcon == Icons.shopping_bag_rounded) {

        emoji = '🛍️';

      } else if (selectedIcon == Icons.receipt_long_rounded) {

        emoji = '🧾';

      } else if (selectedIcon == Icons.sports_esports_rounded) {

        emoji = '🎮';

      } else if (selectedIcon == Icons.favorite_rounded) {

        emoji = '🏥';

      } else if (selectedIcon == Icons.savings_rounded) {

        emoji = '🐖';

      } else if (selectedIcon == Icons.home_rounded) {

        emoji = '🏠';

      } else if (selectedIcon == Icons.trending_up_rounded) {

        emoji = '📈';

      } else if (selectedIcon == Icons.checkroom_rounded) {

        emoji = '👗';

      } else if (selectedIcon == Icons.computer_rounded) {

        emoji = '💻';

      } else if (selectedIcon == Icons.credit_card_rounded) {

        emoji = '💳';

      } else if (selectedIcon == Icons.monetization_on_rounded) {

        emoji = '💰';

      } else if (selectedIcon == Icons.account_balance_wallet_rounded) {

        emoji = '👛';

      } else if (selectedIcon == Icons.swap_horiz_rounded) {

        emoji = '🔄';

      } else if (selectedIcon == Icons.settings_rounded) {

        emoji = '⚙️';

      } else if (selectedIcon == Icons.assignment_rounded) {

        emoji = '📝';

      }

    }



    final result = {

      'name': _nameController.text.trim(),

      'iconCodePoint': selectedIcon?.codePoint,

      'iconFontFamily': selectedIcon?.fontFamily,

      'customIconBase64': customIconBase64,

      'emoji': emoji,

    };



    Navigator.pop(context, result);

  }



  Widget _buildTabItem(NectarTheme colors, String key, String label) {

    final isSelected = activeTab == key;

    return GestureDetector(

      onTap: () => setState(() => activeTab = key),

      child: Container(

        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),

        decoration: BoxDecoration(

          color: isSelected ? colors.accent : Colors.transparent,

          borderRadius: BorderRadius.circular(20),

          border: Border.all(

            color: isSelected ? colors.accent : colors.border,

          ),

        ),

        child: Text(

          label,

          style: GoogleFonts.outfit(

            color: isSelected ? Colors.white : colors.textSub,

            fontWeight: FontWeight.bold,

            fontSize: 13,

          ),

        ),

      ),

    );

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(widget.isDark);

    final parentName = widget.parentCategory['name'] as String? ?? '';

    final parentEmoji = widget.parentCategory['emoji'] as String? ?? '📁';



    return Dialog(

      backgroundColor: Colors.transparent,

      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),

      child: Container(

        decoration: BoxDecoration(

          color: colors.card,

          borderRadius: BorderRadius.circular(24),

        ),

        width: 400,

        child: ClipRRect(

          borderRadius: BorderRadius.circular(24),

          child: Column(

            mainAxisSize: MainAxisSize.min,

            children: [

              // Gradient Header

              Container(

                decoration: BoxDecoration(

                  gradient: LinearGradient(

                    colors: [colors.accent, colors.accentLight],

                    begin: Alignment.topLeft,

                    end: Alignment.bottomRight,

                  ),

                ),

                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),

                child: Row(

                  children: [

                    Container(

                      padding: const EdgeInsets.all(6),

                      decoration: BoxDecoration(

                        color: Colors.white,

                        borderRadius: BorderRadius.circular(8),

                      ),

                      child: Icon(Icons.merge_type_rounded, color: colors.accent, size: 20),

                    ),

                    const SizedBox(width: 14),

                    Expanded(

                      child: Column(

                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [

                          Text(

                            _t.get('tambah_sub_kategori'),

                            style: GoogleFonts.outfit(

                              color: Colors.white,

                              fontWeight: FontWeight.bold,

                              fontSize: 18,

                            ),

                          ),

                          const SizedBox(height: 2),

                          Text(

                            '$parentEmoji $parentName',

                            style: GoogleFonts.outfit(

                              color: Colors.white.withValues(alpha: 0.8),

                              fontSize: 11,

                            ),

                          ),

                        ],

                      ),

                    ),

                    GestureDetector(

                      onTap: () => Navigator.pop(context),

                      child: Container(

                        padding: const EdgeInsets.all(6),

                        decoration: BoxDecoration(

                          color: Colors.white.withValues(alpha: 0.2),

                          borderRadius: BorderRadius.circular(8),

                        ),

                        child: const Icon(Icons.close, color: Colors.white, size: 16),

                      ),

                    ),

                  ],

                ),

              ),

              // Body

              Flexible(

                child: SingleChildScrollView(

                  padding: const EdgeInsets.all(20),

                  child: Column(

                    crossAxisAlignment: CrossAxisAlignment.start,

                    mainAxisSize: MainAxisSize.min,

                    children: [

                      // Nama Kategori Label

                      Row(

                        children: [

                          Icon(Icons.text_fields_rounded, color: colors.accent, size: 18),

                          const SizedBox(width: 8),

                          Text(

                            _t.get('nama_kategori'),

                            style: GoogleFonts.outfit(

                              color: colors.accent,

                              fontWeight: FontWeight.bold,

                              fontSize: 14,

                            ),

                          ),

                        ],

                      ),

                      const SizedBox(height: 8),

                      TextField(

                        controller: _nameController,

                        style: GoogleFonts.outfit(color: colors.text),

                        decoration: InputDecoration(

                          hintText: _t.get('nama_kategori'),

                          hintStyle: GoogleFonts.outfit(color: colors.textMuted),

                          filled: true,

                          fillColor: colors.elevatedCard,

                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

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

                            borderSide: BorderSide(color: colors.accent),

                          ),

                        ),

                      ),

                      const SizedBox(height: 14),

                      // Info Banner

                      Container(

                        padding: const EdgeInsets.all(12),

                        decoration: BoxDecoration(

                          color: colors.accent.withOpacity(0.08),

                          borderRadius: BorderRadius.circular(12),

                          border: Border.all(color: colors.accent.withOpacity(0.2)),

                        ),

                        child: Row(

                          children: [

                            Icon(Icons.info_outline_rounded, color: colors.accent, size: 18),

                            const SizedBox(width: 10),

                            Expanded(

                              child: Text(

                                _t.get('info_banner_sub'),

                                style: GoogleFonts.outfit(

                                  color: colors.textSub,

                                  fontSize: 11,

                                  fontWeight: FontWeight.w500,

                                ),

                              ),

                            ),

                          ],

                        ),

                      ),

                      const SizedBox(height: 18),

                      // Ikon Kustom

                      Row(

                        children: [

                          const Icon(Icons.military_tech_rounded, color: Colors.amber, size: 18),

                          const SizedBox(width: 8),

                          Text(

                            _t.get('ikon_kustom'),

                            style: GoogleFonts.outfit(

                              color: Colors.amber,

                              fontWeight: FontWeight.bold,

                              fontSize: 14,

                            ),

                          ),

                        ],

                      ),

                      const SizedBox(height: 8),

                      GestureDetector(

                        onTap: () async {

                          final picker = ImagePicker();

                          final XFile? image = await picker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1024,
                            maxHeight: 1024,
                            imageQuality: 80,
                          );

                          if (image != null) {

                            final bytes = await image.readAsBytes();

                            setState(() {

                              customIconBase64 = base64Encode(bytes);

                              selectedIcon = null;

                              selectedEmoji = null;

                            });

                          }

                        },

                        child: Container(

                          width: double.infinity,

                          padding: const EdgeInsets.symmetric(vertical: 14),

                          decoration: BoxDecoration(

                            border: Border.all(color: Colors.amber, width: 2),

                            borderRadius: BorderRadius.circular(12),

                            color: Colors.amber.withOpacity(0.04),

                          ),

                          child: Row(

                            mainAxisAlignment: MainAxisAlignment.center,

                            children: [

                              const Icon(Icons.military_tech_rounded, color: Colors.amber),

                              const SizedBox(width: 8),

                              Text(

                                customIconBase64 != null ? _t.get('ikon_kustom_dipilih') : _t.get('unggah_ikon_kustom'),

                                style: GoogleFonts.outfit(

                                  color: Colors.amber,

                                  fontWeight: FontWeight.bold,

                                ),

                              ),

                            ],

                          ),

                        ),

                      ),

                      const SizedBox(height: 18),

                      // Pilih Ikon

                      Row(

                        children: [

                          Icon(Icons.face_unlock_rounded, color: colors.accent, size: 18),

                          const SizedBox(width: 8),

                          Text(

                            _t.get('pilih_ikon'),

                            style: GoogleFonts.outfit(

                              color: colors.accent,

                              fontWeight: FontWeight.bold,

                              fontSize: 14,

                            ),

                          ),

                        ],

                      ),

                      const SizedBox(height: 8),

                      Row(

                        children: [

                          _buildTabItem(colors, 'icons', 'Icons'),

                          const SizedBox(width: 12),

                          _buildTabItem(colors, 'emoji', 'Emoji'),

                        ],

                      ),

                      const SizedBox(height: 14),

                      // Grid List

                      Container(

                        padding: const EdgeInsets.all(10),

                        decoration: BoxDecoration(

                          color: colors.elevatedCard,

                          borderRadius: BorderRadius.circular(16),

                          border: Border.all(color: colors.border),

                        ),

                        height: 180,

                        child: GridView.builder(

                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(

                            crossAxisCount: 5,

                            crossAxisSpacing: 8,

                            mainAxisSpacing: 8,

                          ),

                          itemCount: activeTab == 'icons' ? iconList.length : emojiList.length,

                          itemBuilder: (ctx, idx) {

                            if (activeTab == 'icons') {

                              final icon = iconList[idx];

                              final isSelected = selectedIcon == icon && customIconBase64 == null;

                              return GestureDetector(

                                onTap: () {

                                  setState(() {

                                    selectedIcon = icon;

                                    selectedEmoji = null;

                                    customIconBase64 = null;

                                  });

                                },

                                child: Container(

                                  decoration: BoxDecoration(

                                    color: isSelected ? colors.accent.withOpacity(0.1) : colors.card,

                                    borderRadius: BorderRadius.circular(10),

                                    border: Border.all(

                                      color: isSelected ? colors.accent : colors.border,

                                      width: isSelected ? 2 : 1,

                                    ),

                                  ),

                                  child: Icon(

                                    icon,

                                    color: isSelected ? colors.accent : colors.textSub,

                                    size: 20,

                                  ),

                                ),

                              );

                            } else {

                              final emoji = emojiList[idx];

                              final isSelected = selectedEmoji == emoji && customIconBase64 == null;

                              return GestureDetector(

                                onTap: () {

                                  setState(() {

                                    selectedEmoji = emoji;

                                    selectedIcon = null;

                                    customIconBase64 = null;

                                  });

                                },

                                child: Container(

                                  decoration: BoxDecoration(

                                    color: isSelected ? colors.accent.withOpacity(0.1) : colors.card,

                                    borderRadius: BorderRadius.circular(10),

                                    border: Border.all(

                                      color: isSelected ? colors.accent : colors.border,

                                      width: isSelected ? 2 : 1,

                                    ),

                                  ),

                                  alignment: Alignment.center,

                                  child: Text(

                                    emoji,

                                    style: const TextStyle(fontSize: 18),

                                  ),

                                ),

                              );

                            }

                          },

                        ),

                      ),

                    ],

                  ),

                ),

              ),

              // Bottom Buttons

              Padding(

                padding: const EdgeInsets.all(20),

                child: Row(

                  children: [

                    Expanded(

                      child: OutlinedButton(

                        style: OutlinedButton.styleFrom(

                          side: BorderSide(color: colors.border),

                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                          padding: const EdgeInsets.symmetric(vertical: 14),

                        ),

                        onPressed: () => Navigator.pop(context),

                        child: Text(

                          _t.get('batal'),

                          style: GoogleFonts.outfit(

                            color: colors.textSub,

                            fontWeight: FontWeight.bold,

                          ),

                        ),

                      ),

                    ),

                    const SizedBox(width: 12),

                    Expanded(

                      child: ElevatedButton(

                        style: ElevatedButton.styleFrom(

                          backgroundColor: colors.accent,

                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                          padding: const EdgeInsets.symmetric(vertical: 14),

                          elevation: 0,

                        ),

                        onPressed: _save,

                        child: Text(

                          _t.get('simpan'),

                          style: GoogleFonts.outfit(

                            color: Colors.white,

                            fontWeight: FontWeight.bold,

                          ),

                        ),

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

}





// =====================================================================

// RESTORED SCREENS - appended to main.dart

// Restored from build cache and transcript reconstruction

// =====================================================================



// =====================================================================

// KELOLA AKUN SCREENS

// =====================================================================



class _KelolaAkunTranslation {

  final String lang;

  _KelolaAkunTranslation(this.lang);



  String get(String key, {Map<String, String>? args}) {

    if (key == 'saldo_awal') {

      return lang == 'en' ? 'Current Balance ($globalAppCurrency)' : 'Saldo Saat Ini ($globalAppCurrency)';

    }

    final map = _strings[lang] ?? _strings['id']!;

    String val = map[key] ?? key;

    if (args != null) {

      args.forEach((k, v) {

        val = val.replaceAll('{$k}', v);

      });

    }

    return val;

  }



  static const _strings = {

    'id': {

      'title': 'Kelola Akun',

      'tutup_buku_title': 'Tutup Buku & Verifikasi Saldo',

      'tutup_buku_desc': 'Verifikasi saldo bulan lalu untuk memulai awal yang baru...',

      'edit': 'Ubah Saldo & Nama',

      'hapus': 'Hapus Akun',

      'batal': 'Batal',

      'simpan': 'Simpan',

      'tambah_akun_ketiga': 'Tambah akun ketiga dan seterusnya',

      'tambah_akun_default': 'Tambah Akun Baru',

      'hapus_title': 'Hapus Akun?',

      'hapus_desc': 'Apakah Anda yakin ingin menghapus akun "{name}"? Transaksi yang terkait dengan akun ini tidak akan ikut terhapus.',

      'edit_title': 'Ubah Saldo & Nama Akun',

      'nama_akun': 'Nama Akun',

      'saldo_awal': 'Saldo Saat Ini (IDR)',

      'tambah_title': 'Tambah Akun Baru',

      'error_empty_name': 'Nama akun tidak boleh kosong',

      'error_invalid_balance': 'Nilai saldo tidak valid',

      'sukses_tambah': 'Akun baru berhasil ditambahkan',

      'sukses_edit': 'Informasi akun berhasil diperbarui',

      'sukses_hapus': 'Akun berhasil dihapus',

      'tutup_buku_modal_title': 'Verifikasi Saldo Akhir',

      'tutup_buku_modal_desc': 'Silakan periksa saldo akun Anda di bawah ini dan pastikan sudah sesuai dengan saldo rekening/dompet fisik Anda.',

      'tutup_buku_confirm': 'Verifikasi & Tutup Buku',

      'tutup_buku_sukses': 'Berhasil tutup buku dan memverifikasi saldo akhir!',

      'income': 'Kas Masuk',

      'expense': 'Kas Keluar',

      'net': 'Kas Bersih',

      'ikon_kustom': 'Ikon Kustom',

      'ikon_kustom_dipilih': 'Ikon Kustom Dipilih',

      'unggah_ikon_kustom': 'Unggah Ikon Kustom',

      'pilih_ikon': 'Pilih Ikon:',

    },

    'en': {

      'title': 'Manage Accounts',

      'tutup_buku_title': 'Closing Books & Balance Verification',

      'tutup_buku_desc': 'Verify last month\'s balance to start fresh...',

      'edit': 'Edit Name & Balance',

      'hapus': 'Delete Account',

      'batal': 'Cancel',

      'simpan': 'Save',

      'tambah_akun_ketiga': 'Add a third account and so on',

      'tambah_akun_default': 'Add New Account',

      'hapus_title': 'Delete Account?',

      'hapus_desc': 'Are you sure you want to delete account "{name}"? Recorded transactions with this account won\'t be deleted.',

      'edit_title': 'Edit Account Balance & Name',

      'nama_akun': 'Account Name',

      'saldo_awal': 'Current Balance (IDR)',

      'tambah_title': 'Add New Account',

      'error_empty_name': 'Account name cannot be empty',

      'error_invalid_balance': 'Invalid balance value',

      'sukses_tambah': 'New account successfully added',

      'sukses_edit': 'Account info successfully updated',

      'sukses_hapus': 'Account successfully deleted',

      'tutup_buku_modal_title': 'Verify End Balance',

      'tutup_buku_modal_desc': 'Please check your account balances below and make sure they match your actual bank statements or physical wallets.',

      'tutup_buku_confirm': 'Verify & Close Books',

      'tutup_buku_sukses': 'Successfully closed books and verified end balances!',

      'income': 'Total Income',

      'expense': 'Total Expenses',

      'net': 'Net Income',

      'ikon_kustom': 'Custom Icon',

      'ikon_kustom_dipilih': 'Custom Icon Selected',

      'unggah_ikon_kustom': 'Upload Custom Icon',

      'pilih_ikon': 'Select Icon:',

    }

  };

}



class KelolaAkunScreen extends StatefulWidget {

  final List<FinAccount> userAccounts;

  final bool isDark;

  final String appLanguage;

  final List<Transaction> transactions;

  final Function(List<FinAccount>) onAccountsChanged;



  const KelolaAkunScreen({

    super.key,

    required this.userAccounts,

    required this.isDark,

    required this.appLanguage,

    required this.transactions,

    required this.onAccountsChanged,

  });



  @override

  State<KelolaAkunScreen> createState() => _KelolaAkunScreenState();

}



class _KelolaAkunScreenState extends State<KelolaAkunScreen> {

  late List<FinAccount> _localAccounts;



  @override

  void initState() {

    super.initState();

    _localAccounts = List<FinAccount>.from(widget.userAccounts);

  }



  _KelolaAkunTranslation get _t => _KelolaAkunTranslation(widget.appLanguage);



  void _triggerUpdate() {

    widget.onAccountsChanged(_localAccounts);

  }



  String _getTxAccountIdLocal(Transaction tx) {

    if (tx.accountId != null) {

      if (_localAccounts.any((a) => a.id == tx.accountId)) {

        return tx.accountId!;

      }

    }

    return _localAccounts.isNotEmpty ? _localAccounts.first.id : 'bank';

  }



  double _getAccountBalanceInScreen(String accountId) {

    final account = _localAccounts.firstWhere(

      (a) => a.id == accountId,

      orElse: () => FinAccount(id: 'temp', name: 'temp', balance: 0, emoji: ''),

    );

    double txDiff = 0;

    for (var tx in widget.transactions) {

      if (tx.type == 'transfer') {

        if (tx.accountId == accountId) {

          txDiff -= tx.amount;

        } else if (tx.transferToAccountId == accountId) {

          txDiff += tx.amount;

        }

      } else {

        final txAccId = _getTxAccountIdLocal(tx);

        if (txAccId == accountId) {

          if (tx.type == 'income') {

            txDiff += tx.amount;

          } else {

            txDiff -= tx.amount;

          }

        }

      }

    }

    return account.balance + txDiff;

  }



  double _getTxDiff(String accountId) {

    double txDiff = 0;

    for (var tx in widget.transactions) {

      if (tx.type == 'transfer') {

        if (tx.accountId == accountId) {

          txDiff -= tx.amount;

        } else if (tx.transferToAccountId == accountId) {

          txDiff += tx.amount;

        }

      } else {

        final txAccId = _getTxAccountIdLocal(tx);

        if (txAccId == accountId) {

          if (tx.type == 'income') {

            txDiff += tx.amount;

          } else {

            txDiff -= tx.amount;

          }

        }

      }

    }

    return txDiff;

  }



  void _showAddAccountDialog() async {

    final result = await showDialog<Map<String, dynamic>>(

      context: context,

      builder: (ctx) => TambahEditAkunDialog(

        isDark: widget.isDark,

        appLanguage: widget.appLanguage,

        currentCalculatedBalance: 0,

      ),

    );



    if (result != null) {

      setState(() {

        final newId = 'acc-${DateTime.now().millisecondsSinceEpoch}';

        _localAccounts.add(

          FinAccount(

            id: newId,

            name: result['name'] as String,

            balance: result['balance'] as double,

            iconCodePoint: result['iconCodePoint'] as int?,

            iconFontFamily: result['iconFontFamily'] as String?,

            emoji: result['emoji'] as String?,

            customIconBase64: result['customIconBase64'] as String?,

          ),

        );

      });

      _triggerUpdate();

      if (mounted) {

        ScaffoldMessenger.of(context).showSnackBar(

          SnackBar(content: Text(_t.get('sukses_tambah'))),

        );

      }

    }

  }



  void _showEditAccountDialog(FinAccount acc, double currentCalculatedBalance) async {

    final result = await showDialog<Map<String, dynamic>>(

      context: context,

      builder: (ctx) => TambahEditAkunDialog(

        accountToEdit: acc,

        isDark: widget.isDark,

        appLanguage: widget.appLanguage,

        currentCalculatedBalance: currentCalculatedBalance,

      ),

    );



    if (result != null) {

      setState(() {

        acc.name = result['name'] as String;

        final targetBalance = result['balance'] as double;

        final txDiff = _getTxDiff(acc.id);

        acc.balance = targetBalance - txDiff;

        acc.iconCodePoint = result['iconCodePoint'] as int?;

        acc.iconFontFamily = result['iconFontFamily'] as String?;

        acc.emoji = result['emoji'] as String?;

        acc.customIconBase64 = result['customIconBase64'] as String?;

      });

      _triggerUpdate();

      if (mounted) {

        ScaffoldMessenger.of(context).showSnackBar(

          SnackBar(content: Text(_t.get('sukses_edit'))),

        );

      }

    }

  }



  void _showDeleteAccountConfirm(FinAccount acc) {

    final colors = NectarTheme(widget.isDark);

    showDialog(

      context: context,

      builder: (ctx) => AlertDialog(

        backgroundColor: colors.card,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

        title: Text(

          _t.get('hapus_title'),

          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),

        ),

        content: Text(

          _t.get('hapus_desc', args: {'name': acc.name}),

          style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),

        ),

        actions: [

          TextButton(

            onPressed: () => Navigator.pop(ctx),

            child: Text(_t.get('batal'), style: GoogleFonts.outfit(color: colors.textMuted)),

          ),

          ElevatedButton(

            style: ElevatedButton.styleFrom(

              backgroundColor: colors.red,

              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),

              elevation: 0,

            ),

            onPressed: () {

              setState(() {

                _localAccounts.removeWhere((a) => a.id == acc.id);

              });

              _triggerUpdate();

              Navigator.pop(ctx);

              ScaffoldMessenger.of(context).showSnackBar(

                SnackBar(content: Text(_t.get('sukses_hapus'))),

              );

            },

            child: Text(_t.get('hapus'), style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),

          ),

        ],

      ),

    );

  }



  void _showTutupBukuDetails(BuildContext context, NectarTheme colors) {

    double totalIncome = 0;

    double totalExpense = 0;

    for (var tx in widget.transactions) {

      if (tx.type == 'income') {

        totalIncome += tx.amount;

      } else {

        totalExpense += tx.amount;

      }

    }

    double netSavings = totalIncome - totalExpense;



    showModalBottomSheet(

      context: context,

      backgroundColor: Colors.transparent,

      isScrollControlled: true,

      builder: (ctx) => Container(

        decoration: BoxDecoration(

          color: colors.card,

          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),

        ),

        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),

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

              _t.get('tutup_buku_modal_title'),

              style: GoogleFonts.outfit(color: colors.text, fontSize: 18, fontWeight: FontWeight.bold),

            ),

            const SizedBox(height: 8),

            Text(

              _t.get('tutup_buku_modal_desc'),

              style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),

            ),

            const SizedBox(height: 20),

            Container(

              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(

                color: colors.bg,

                borderRadius: BorderRadius.circular(16),

                border: Border.all(color: colors.border.withOpacity(0.5)),

              ),

              child: Column(

                children: [

                  _buildSummaryRow(colors, _t.get('income'), totalIncome, colors.green),

                  const SizedBox(height: 8),

                  _buildSummaryRow(colors, _t.get('expense'), totalExpense, colors.red),

                  const Divider(height: 20, thickness: 1),

                  _buildSummaryRow(

                    colors,

                    _t.get('net'),

                    netSavings,

                    netSavings >= 0 ? colors.green : colors.red,

                    isBold: true,

                  ),

                ],

              ),

            ),

            const SizedBox(height: 20),

            ..._localAccounts.map((acc) {

              final balance = _getAccountBalanceInScreen(acc.id);

              return Container(

                margin: const EdgeInsets.only(bottom: 8),

                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),

                decoration: BoxDecoration(

                  color: colors.bg,

                  borderRadius: BorderRadius.circular(12),

                  border: Border.all(color: colors.border.withValues(alpha: 0.5)),

                ),

                child: Row(

                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [

                    Row(

                      children: [

                        _buildAccountIconHelper(acc, colors: colors),

                        const SizedBox(width: 8),

                        Text(acc.name, style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600, fontSize: 13)),

                      ],

                    ),

                    Row(

                      children: [

                        Text(

                          formatFullRupiah(balance),

                          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600, fontSize: 13),

                        ),

                        const SizedBox(width: 8),

                        Icon(Icons.check_circle_rounded, color: colors.green, size: 18),

                      ],

                    ),

                  ],

                ),

              );

            }),

            const SizedBox(height: 24),

            SizedBox(

              width: double.infinity,

              height: 50,

              child: ElevatedButton(

                style: ElevatedButton.styleFrom(

                  backgroundColor: colors.accent,

                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                  elevation: 0,

                ),

                onPressed: () {

                  Navigator.pop(ctx);

                  ScaffoldMessenger.of(context).showSnackBar(

                    SnackBar(

                      content: Text(_t.get('tutup_buku_sukses')),

                      backgroundColor: colors.green,

                    ),

                  );

                },

                child: Text(

                  _t.get('tutup_buku_confirm'),

                  style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),

                ),

              ),

            ),

          ],

        ),

      ),

    );

  }



  Widget _buildSummaryRow(NectarTheme colors, String label, double val, Color valColor, {bool isBold = false}) {

    return Row(

      mainAxisAlignment: MainAxisAlignment.spaceBetween,

      children: [

        Text(

          label,

          style: GoogleFonts.outfit(

            color: colors.textSub,

            fontSize: 12,

            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,

          ),

        ),

        Text(

          formatFullRupiah(val),

          style: GoogleFonts.outfit(

            color: valColor,

            fontSize: 12,

            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,

          ),

        ),

      ],

    );

  }



  Widget _buildAccountItem(NectarTheme colors, FinAccount acc, double balance) {

    return Container(

      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(

        color: colors.card,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(

          color: colors.border.withOpacity(0.5),

        ),

      ),

      child: Row(

        children: [

          Container(

            width: 44,

            height: 44,

            decoration: BoxDecoration(

              color: widget.isDark

                  ? Colors.white.withValues(alpha: 0.08)

                  : const Color(0xFFF1F3F5),

              borderRadius: BorderRadius.circular(12),

            ),

            alignment: Alignment.center,

            child: _buildAccountIconHelper(acc, colors: colors),

          ),

          const SizedBox(width: 12),

          Expanded(

            child: Column(

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                Text(

                  acc.name,

                  style: GoogleFonts.outfit(

                    color: colors.text,

                    fontSize: 14,

                    fontWeight: FontWeight.w600,

                  ),

                ),

                const SizedBox(height: 4),

                Text(

                  formatFullRupiah(balance),

                  style: GoogleFonts.outfit(

                    color: colors.textMuted,

                    fontSize: 13,

                    fontWeight: FontWeight.w500,

                  ),

                ),

              ],

            ),

          ),

          PopupMenuButton<String>(

            icon: Icon(Icons.more_vert_rounded, color: colors.textMuted),

            color: colors.card,

            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

            onSelected: (val) {

              if (val == 'edit') {

                _showEditAccountDialog(acc, balance);

              } else if (val == 'delete') {

                _showDeleteAccountConfirm(acc);

              }

            },

            itemBuilder: (ctx) => [

              PopupMenuItem(

                value: 'edit',

                child: Row(

                  children: [

                    Icon(Icons.edit_rounded, color: colors.text, size: 18),

                    const SizedBox(width: 8),

                    Text(_t.get('edit'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),

                  ],

                ),

              ),

              if (_localAccounts.length > 2)

                PopupMenuItem(

                  value: 'delete',

                  child: Row(

                    children: [

                      Icon(Icons.delete_rounded, color: colors.red, size: 18),

                      const SizedBox(width: 8),

                      Text(_t.get('hapus'), style: GoogleFonts.outfit(color: colors.red, fontSize: 13)),

                    ],

                  ),

                ),

            ],

          ),

        ],

      ),

    );

  }



  Widget _buildAddButton(NectarTheme colors) {

    String buttonText = _t.get('tambah_akun_default');

    if (_localAccounts.length == 2) {

      buttonText = _t.get('tambah_akun_ketiga');

    }



    return Container(

      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),

      width: double.infinity,

      height: 52,

      child: OutlinedButton(

        style: OutlinedButton.styleFrom(

          side: BorderSide(

            color: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),

            width: 1.2,

          ),

          shape: RoundedRectangleBorder(

            borderRadius: BorderRadius.circular(12),

          ),

        ),

        onPressed: _showAddAccountDialog,

        child: Row(

          mainAxisAlignment: MainAxisAlignment.center,

          children: [

            Container(

              width: 24,

              height: 24,

              decoration: BoxDecoration(

                color: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),

                shape: BoxShape.circle,

              ),

              child: const Icon(

                Icons.add_rounded,

                color: Colors.white,

                size: 16,

              ),

            ),

            const SizedBox(width: 10),

            Text(

              buttonText,

              style: GoogleFonts.outfit(

                color: widget.isDark ? const Color(0xFF8B85FF) : const Color(0xFF1A3B8B),

                fontWeight: FontWeight.w600,

                fontSize: 14,

              ),

            ),

          ],

        ),

      ),

    );

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(widget.isDark);



    final mainWidget = Scaffold(

      backgroundColor: colors.bg,

      appBar: PreferredSize(

        preferredSize: const Size.fromHeight(60),

        child: SafeArea(

          child: Padding(

            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),

            child: Row(

              children: [

                IconButton(

                  icon: Icon(Icons.arrow_back_rounded, color: colors.text),

                  onPressed: () => Navigator.pop(context),

                ),

                const SizedBox(width: 4),

                Text(

                  _t.get('title'),

                  style: GoogleFonts.outfit(

                    color: colors.text,

                    fontSize: 20,

                    fontWeight: FontWeight.bold,

                  ),

                ),

              ],

            ),

          ),

        ),

      ),

      body: SingleChildScrollView(

        child: Column(

          children: [

            GestureDetector(

              onTap: () => _showTutupBukuDetails(context, colors),

              child: Container(

                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),

                padding: const EdgeInsets.all(16),

                decoration: BoxDecoration(

                  color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFFEBF1FA),

                  borderRadius: BorderRadius.circular(16),

                  border: Border.all(

                    color: widget.isDark

                        ? const Color(0xFF334155)

                        : const Color(0xFFD3E2F4),

                  ),

                ),

                child: Row(

                  children: [

                    Container(

                      width: 48,

                      height: 48,

                      decoration: BoxDecoration(

                        color: widget.isDark

                            ? Colors.white.withOpacity(0.05)

                            : Colors.white,

                        borderRadius: BorderRadius.circular(12),

                      ),

                      child: Icon(

                        Icons.event_available_rounded,

                        color: widget.isDark ? const Color(0xFF8B85FF) : const Color(0xFF1A3B8B),

                        size: 24,

                      ),

                    ),

                    const SizedBox(width: 12),

                    Expanded(

                      child: Column(

                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [

                          Text(

                            _t.get('tutup_buku_title'),

                            style: GoogleFonts.outfit(

                              color: widget.isDark ? Colors.white : const Color(0xFF1A3B8B),

                              fontSize: 14,

                              fontWeight: FontWeight.bold,

                            ),

                          ),

                          const SizedBox(height: 4),

                          Text(

                            _t.get('tutup_buku_desc'),

                            style: GoogleFonts.outfit(

                              color: widget.isDark

                                  ? Colors.white.withOpacity(0.6)

                                  : const Color(0xFF1A3B8B).withOpacity(0.7),

                              fontSize: 11,

                            ),

                            maxLines: 1,

                            overflow: TextOverflow.ellipsis,

                          ),

                        ],

                      ),

                    ),

                    const SizedBox(width: 8),

                    Container(

                      width: 28,

                      height: 28,

                      decoration: BoxDecoration(

                        color: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),

                        shape: BoxShape.circle,

                      ),

                      child: const Icon(

                        Icons.arrow_forward_rounded,

                        color: Colors.white,

                        size: 14,

                      ),

                    ),

                  ],

                ),

              ),

            ),

            ListView.builder(

              shrinkWrap: true,

              physics: const NeverScrollableScrollPhysics(),

              itemCount: _localAccounts.length,

              itemBuilder: (context, index) {

                final acc = _localAccounts[index];

                final balance = _getAccountBalanceInScreen(acc.id);

                return _buildAccountItem(colors, acc, balance);

              },

            ),

            _buildAddButton(colors),

          ],

        ),

      ),

    );



    return Container(

      color: colors.bg,

      child: Center(

        child: ClipRect(

          child: ConstrainedBox(

            constraints: const BoxConstraints(maxWidth: 480),

            child: mainWidget,

          ),

        ),

      ),

    );

  }

}



class TambahEditAkunDialog extends StatefulWidget {

  final FinAccount? accountToEdit;

  final bool isDark;

  final String appLanguage;

  final double currentCalculatedBalance;



  const TambahEditAkunDialog({

    super.key,

    this.accountToEdit,

    required this.isDark,

    required this.appLanguage,

    required this.currentCalculatedBalance,

  });



  @override

  State<TambahEditAkunDialog> createState() => _TambahEditAkunDialogState();

}



class _TambahEditAkunDialogState extends State<TambahEditAkunDialog> {

  final TextEditingController _nameController = TextEditingController();

  final TextEditingController _balanceController = TextEditingController();

  String? customIconBase64;

  IconData? selectedIcon;

  String? selectedEmoji;

  String activeTab = 'icons';



  final List<IconData> iconList = [

    Icons.account_balance_wallet_rounded,

    Icons.credit_card_rounded,

    Icons.account_balance_rounded,

    Icons.payments_rounded,

    Icons.monetization_on_rounded,

    Icons.savings_rounded,

    Icons.currency_lira_rounded,

    Icons.currency_yen_rounded,

    Icons.paid_rounded,

    Icons.wallet_rounded,

    Icons.storefront_rounded,

    Icons.attach_money_rounded,

    Icons.home_rounded,

    Icons.work_rounded,

    Icons.stars_rounded,

  ];



  final List<String> emojiList = [

    '🏦', '💵', '💳', '📱', '💰', '👛', '🐷', '🛍️', '💼', '🏡', '🪙', '📊', '📈', '🔑', '💎'

  ];



  @override

  void initState() {

    super.initState();

    if (widget.accountToEdit != null) {

      final acc = widget.accountToEdit!;

      _nameController.text = acc.name;

      _balanceController.text = widget.currentCalculatedBalance.toInt().toString();

      customIconBase64 = acc.customIconBase64;

      if (acc.iconCodePoint != null) {

        selectedIcon = IconData(

          acc.iconCodePoint!,

          fontFamily: acc.iconFontFamily ?? 'MaterialIcons',

        );

      }

      selectedEmoji = acc.emoji;

      if (selectedEmoji != null && selectedIcon == null && customIconBase64 == null) {

        activeTab = 'emoji';

      }

    } else {

      selectedIcon = Icons.account_balance_wallet_rounded;

      _balanceController.text = '0';

    }

  }



  @override

  void dispose() {

    _nameController.dispose();

    _balanceController.dispose();

    super.dispose();

  }



  _KelolaAkunTranslation get _t => _KelolaAkunTranslation(widget.appLanguage);



  void _save() {

    final name = _nameController.text.trim();

    final balStr = _balanceController.text.trim();

    if (name.isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(content: Text(_t.get('error_empty_name'))),

      );

      return;

    }

    final bal = double.tryParse(balStr);

    if (bal == null) {

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(content: Text(_t.get('error_invalid_balance'))),

      );

      return;

    }



    Navigator.pop(context, {

      'name': name,

      'balance': bal,

      'iconCodePoint': selectedIcon?.codePoint,

      'iconFontFamily': selectedIcon?.fontFamily,

      'emoji': selectedEmoji,

      'customIconBase64': customIconBase64,

    });

  }



  Widget _buildTabItem(NectarTheme colors, String key, String label) {

    final isSelected = activeTab == key;

    return GestureDetector(

      onTap: () => setState(() => activeTab = key),

      child: Container(

        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),

        decoration: BoxDecoration(

          color: isSelected ? colors.accent : Colors.transparent,

          borderRadius: BorderRadius.circular(20),

          border: Border.all(

            color: isSelected ? colors.accent : colors.border,

          ),

        ),

        child: Text(

          label,

          style: GoogleFonts.outfit(

            color: isSelected ? Colors.white : colors.textSub,

            fontWeight: FontWeight.bold,

            fontSize: 13,

          ),

        ),

      ),

    );

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(widget.isDark);



    return Dialog(

      backgroundColor: Colors.transparent,

      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),

      child: Container(

        decoration: BoxDecoration(

          color: colors.card,

          borderRadius: BorderRadius.circular(24),

        ),

        width: 400,

        child: ClipRRect(

          borderRadius: BorderRadius.circular(24),

          child: SingleChildScrollView(

            child: Column(

              mainAxisSize: MainAxisSize.min,

              children: [

                Container(

                  decoration: BoxDecoration(

                    gradient: LinearGradient(

                      colors: [colors.accent, colors.accentLight],

                      begin: Alignment.topLeft,

                      end: Alignment.bottomRight,

                    ),

                  ),

                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),

                  child: Row(

                    children: [

                      Container(

                        padding: const EdgeInsets.all(6),

                        decoration: BoxDecoration(

                          color: Colors.white,

                          borderRadius: BorderRadius.circular(8),

                        ),

                        child: Icon(Icons.account_balance_wallet_rounded, color: colors.accent, size: 20),

                      ),

                      const SizedBox(width: 14),

                      Text(

                        widget.accountToEdit != null ? _t.get('edit_title') : _t.get('tambah_title'),

                        style: GoogleFonts.outfit(

                          color: Colors.white,

                          fontSize: 16,

                          fontWeight: FontWeight.bold,

                        ),

                      ),

                    ],

                  ),

                ),

                Padding(

                  padding: const EdgeInsets.all(20),

                  child: Column(

                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [

                      Text(_t.get('nama_akun'), style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12)),

                      const SizedBox(height: 8),

                      TextField(

                        controller: _nameController,

                        style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600),

                        decoration: InputDecoration(

                          hintText: widget.appLanguage == 'en' ? 'e.g. BCA, GoPay, Cash' : 'cth. BCA, GoPay, Kas',

                          hintStyle: GoogleFonts.outfit(color: colors.textMuted),

                          filled: true,

                          fillColor: colors.bg,

                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),

                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

                        ),

                      ),

                      const SizedBox(height: 16),

                      Text(_t.get('saldo_awal'), style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12)),

                      const SizedBox(height: 8),

                      TextField(

                        controller: _balanceController,

                        keyboardType: TextInputType.number,

                        style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600),

                        decoration: InputDecoration(

                          prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',

                          prefixStyle: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.w600),

                          filled: true,

                          fillColor: colors.bg,

                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),

                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

                        ),

                      ),

                      const SizedBox(height: 20),

                      Text(_t.get('pilih_ikon'), style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12)),

                      const SizedBox(height: 10),

                      Row(

                        children: [

                          _buildTabItem(colors, 'icons', widget.appLanguage == 'en' ? 'Icons' : 'Ikon'),

                          const SizedBox(width: 8),

                          _buildTabItem(colors, 'emoji', 'Emoji'),

                        ],

                      ),

                      const SizedBox(height: 12),

                      if (activeTab == 'icons')

                        Wrap(

                          spacing: 8,

                          runSpacing: 8,

                          children: iconList.map((icon) {

                            final isSelected = selectedIcon == icon && selectedEmoji == null;

                            return GestureDetector(

                              onTap: () => setState(() {

                                selectedIcon = icon;

                                selectedEmoji = null;

                                customIconBase64 = null;

                              }),

                              child: Container(

                                width: 44,

                                height: 44,

                                decoration: BoxDecoration(

                                  color: isSelected ? colors.accent : colors.bg,

                                  borderRadius: BorderRadius.circular(10),

                                  border: Border.all(color: isSelected ? colors.accent : colors.border),

                                ),

                                child: Icon(

                                  icon,

                                  color: isSelected ? Colors.white : colors.textSub,

                                  size: 20,

                                ),

                              ),

                            );

                          }).toList(),

                        ),

                      if (activeTab == 'emoji')

                        Wrap(

                          spacing: 8,

                          runSpacing: 8,

                          children: emojiList.map((emoji) {

                            final isSelected = selectedEmoji == emoji;

                            return GestureDetector(

                              onTap: () => setState(() {

                                selectedEmoji = emoji;

                                selectedIcon = null;

                                customIconBase64 = null;

                              }),

                              child: Container(

                                width: 44,

                                height: 44,

                                decoration: BoxDecoration(

                                  color: isSelected ? colors.accent.withOpacity(0.15) : colors.bg,

                                  borderRadius: BorderRadius.circular(10),

                                  border: Border.all(color: isSelected ? colors.accent : colors.border),

                                ),

                                alignment: Alignment.center,

                                child: Text(emoji, style: const TextStyle(fontSize: 22)),

                              ),

                            );

                          }).toList(),

                        ),

                      const SizedBox(height: 24),

                      Row(

                        children: [

                          Expanded(

                            child: OutlinedButton(

                              style: OutlinedButton.styleFrom(

                                side: BorderSide(color: colors.border),

                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                                padding: const EdgeInsets.symmetric(vertical: 14),

                              ),

                              onPressed: () => Navigator.pop(context),

                              child: Text(

                                _t.get('batal'),

                                style: GoogleFonts.outfit(

                                  color: colors.textSub,

                                  fontWeight: FontWeight.bold,

                                ),

                              ),

                            ),

                          ),

                          const SizedBox(width: 12),

                          Expanded(

                            child: ElevatedButton(

                              style: ElevatedButton.styleFrom(

                                backgroundColor: colors.accent,

                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                                padding: const EdgeInsets.symmetric(vertical: 14),

                                elevation: 0,

                              ),

                              onPressed: _save,

                              child: Text(

                                _t.get('simpan'),

                                style: GoogleFonts.outfit(

                                  color: Colors.white,

                                  fontWeight: FontWeight.bold,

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

}



// =====================================================================

// TARGET TABUNGAN SCREENS

// =====================================================================



class TargetTabunganScreen extends StatefulWidget {

  final bool isDark;

  final String appLanguage;

  final List<FinAccount> userAccounts;

  final Function(List<FinAccount>) onAccountsChanged;



  const TargetTabunganScreen({

    super.key,

    required this.isDark,

    required this.appLanguage,

    required this.userAccounts,

    required this.onAccountsChanged,

  });



  @override

  State<TargetTabunganScreen> createState() => _TargetTabunganScreenState();

}



class _TargetTabunganScreenState extends State<TargetTabunganScreen> {

  List<SavingsGoal> _goals = [];



  @override

  void initState() {

    super.initState();

    _loadGoals();

  }



  Future<void> _loadGoals() async {

    final prefs = await SharedPreferences.getInstance();

    final goalsJson = prefs.getString('finpal_savings_goals');

    if (goalsJson != null) {

      try {

        final List<dynamic> list = jsonDecode(goalsJson);

        setState(() {

          _goals = list.map((item) => SavingsGoal.fromJson(item)).toList();

        });

      } catch (_) {}

    }

  }



  Future<void> _saveGoals() async {

    final prefs = await SharedPreferences.getInstance();

    final list = _goals.map((g) => g.toJson()).toList();

    await prefs.setString('finpal_savings_goals', jsonEncode(list));

  }



  void _addSavingsGoal() async {

    final result = await Navigator.push<SavingsGoal>(

      context,

      MaterialPageRoute(

        builder: (context) => TambahEditTabunganScreen(

          isDark: widget.isDark,

          appLanguage: widget.appLanguage,

        ),

      ),

    );



    if (result != null) {

      setState(() {

        _goals.add(result);

      });

      _saveGoals();

    }

  }



  void _editSavingsGoal(SavingsGoal goal) async {

    final result = await Navigator.push<SavingsGoal>(

      context,

      MaterialPageRoute(

        builder: (context) => TambahEditTabunganScreen(

          isDark: widget.isDark,

          appLanguage: widget.appLanguage,

          goalToEdit: goal,

        ),

      ),

    );



    if (result != null) {

      setState(() {

        final idx = _goals.indexWhere((g) => g.id == result.id);

        if (idx != -1) _goals[idx] = result;

      });

      _saveGoals();

    }

  }



  void _openDetailTabungan(SavingsGoal goal) async {

    await Navigator.push(

      context,

      MaterialPageRoute(

        builder: (context) => DetailTabunganScreen(

          isDark: widget.isDark,

          appLanguage: widget.appLanguage,

          goal: goal,

          userAccounts: widget.userAccounts,

          onAccountsChanged: widget.onAccountsChanged,

          onGoalUpdated: (updated) {

            setState(() {

              final idx = _goals.indexWhere((g) => g.id == updated.id);

              if (idx != -1) _goals[idx] = updated;

            });

            _saveGoals();

          },

          onGoalDeleted: (deleted) {

            setState(() {

              _goals.removeWhere((g) => g.id == deleted.id);

            });

            _saveGoals();

          },

        ),

      ),

    );

    _loadGoals(); // refresh after returning

  }



  Widget _buildGoalIconHelper(SavingsGoal goal, NectarTheme colors) {

    if (goal.emoji != null && goal.emoji!.isNotEmpty) {

      return Text(goal.emoji!, style: const TextStyle(fontSize: 22));

    }

    return Icon(

      goal.iconCodePoint != null

          ? IconData(goal.iconCodePoint!, fontFamily: goal.iconFontFamily ?? 'MaterialIcons')

          : Icons.savings_rounded,

      color: colors.accent,

      size: 22,

    );

  }



  Widget _buildGoalCard(SavingsGoal goal, NectarTheme colors) {

    final pct = goal.targetAmount > 0 ? (goal.currentAmount / goal.targetAmount) : 0.0;

    final pctInt = (pct * 100).toInt().clamp(0, 100);



    return GestureDetector(

      onTap: () => _openDetailTabungan(goal),

      child: Container(

        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),

        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(

          color: colors.card,

          borderRadius: BorderRadius.circular(16),

          border: Border.all(color: colors.border.withOpacity(0.5)),

        ),

        child: Column(

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            Row(

              children: [

                Container(

                  width: 46,

                  height: 46,

                  decoration: BoxDecoration(

                    color: widget.isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFF1F5F9),

                    borderRadius: BorderRadius.circular(12),

                  ),

                  alignment: Alignment.center,

                  child: _buildGoalIconHelper(goal, colors),

                ),

                const SizedBox(width: 12),

                Expanded(

                  child: Column(

                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [

                      Text(

                        goal.name,

                        style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 14),

                      ),

                      const SizedBox(height: 2),

                      Text(

                        '$pctInt% dari ${formatFullRupiah(goal.targetAmount)}',

                        style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),

                      ),

                    ],

                  ),

                ),

                PopupMenuButton<String>(

                  icon: Icon(Icons.more_vert_rounded, color: colors.textMuted),

                  color: colors.card,

                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                  onSelected: (val) {

                    if (val == 'edit') _editSavingsGoal(goal);

                    if (val == 'delete') {

                      setState(() => _goals.removeWhere((g) => g.id == goal.id));

                      _saveGoals();

                    }

                  },

                  itemBuilder: (ctx) => [

                    PopupMenuItem(

                      value: 'edit',

                      child: Row(children: [

                        Icon(Icons.edit_rounded, color: colors.text, size: 18),

                        const SizedBox(width: 8),

                        Text(widget.appLanguage == 'en' ? 'Edit' : 'Ubah', style: GoogleFonts.outfit(color: colors.text)),

                      ]),

                    ),

                    PopupMenuItem(

                      value: 'delete',

                      child: Row(children: [

                        Icon(Icons.delete_rounded, color: colors.red, size: 18),

                        const SizedBox(width: 8),

                        Text(widget.appLanguage == 'en' ? 'Delete' : 'Hapus', style: GoogleFonts.outfit(color: colors.red)),

                      ]),

                    ),

                  ],

                ),

              ],

            ),

            const SizedBox(height: 12),

            ClipRRect(

              borderRadius: BorderRadius.circular(8),

              child: LinearProgressIndicator(

                value: pct.clamp(0.0, 1.0),

                backgroundColor: widget.isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFF1F5F9),

                valueColor: AlwaysStoppedAnimation<Color>(

                  pct >= 1.0 ? colors.green : colors.accent,

                ),

                minHeight: 8,

              ),

            ),

            const SizedBox(height: 8),

            Row(

              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [

                Text(

                  formatFullRupiah(goal.currentAmount),

                  style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600, fontSize: 12),

                ),

                Text(

                  formatFullRupiah(goal.targetAmount),

                  style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),

                ),

              ],

            ),

          ],

        ),

      ),

    );

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(widget.isDark);

    double totalCurrent = _goals.fold(0.0, (sum, g) => sum + g.currentAmount);

    double totalTarget = _goals.fold(0.0, (sum, g) => sum + g.targetAmount);



    final mainWidget = Scaffold(

      backgroundColor: colors.bg,

      appBar: PreferredSize(

        preferredSize: const Size.fromHeight(60),

        child: SafeArea(

          child: Container(

            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),

            decoration: BoxDecoration(

              color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFF1A3B8B),

            ),

            child: Row(

              children: [

                IconButton(

                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),

                  onPressed: () => Navigator.pop(context),

                ),

                const SizedBox(width: 4),

                Text(

                  widget.appLanguage == 'en' ? 'Savings Target' : 'Target Tabungan',

                  style: GoogleFonts.outfit(

                    color: Colors.white,

                    fontSize: 18,

                    fontWeight: FontWeight.bold,

                  ),

                ),

              ],

            ),

          ),

        ),

      ),

      body: _goals.isEmpty

          ? Center(

              child: Column(

                mainAxisAlignment: MainAxisAlignment.center,

                children: [

                  Container(

                    width: 140,

                    height: 140,

                    decoration: BoxDecoration(

                      color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F3F9),

                      shape: BoxShape.circle,

                    ),

                    alignment: Alignment.center,

                    child: Icon(

                      Icons.account_balance_wallet_rounded,

                      color: widget.isDark

                          ? const Color(0xFF8B85FF).withOpacity(0.4)

                          : const Color(0xFF1A3B8B).withOpacity(0.4),

                      size: 60,

                    ),

                  ),

                  const SizedBox(height: 20),

                  Text(

                    widget.appLanguage == 'en' ? 'No Savings Target Yet' : 'Belum Ada Tabungan',

                    style: GoogleFonts.outfit(

                      color: colors.text,

                      fontSize: 16,

                      fontWeight: FontWeight.bold,

                    ),

                  ),

                  const SizedBox(height: 8),

                  Text(

                    widget.appLanguage == 'en'

                        ? 'Tap the + button to create your first goal.'

                        : 'Ketuk tombol + untuk membuat tabungan pertama Anda',

                    style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),

                    textAlign: TextAlign.center,

                  ),

                ],

              ),

            )

          : SingleChildScrollView(

              child: Column(

                children: [

                  // Summary card

                  Container(

                    margin: const EdgeInsets.all(16),

                    padding: const EdgeInsets.all(20),

                    decoration: BoxDecoration(

                      borderRadius: BorderRadius.circular(24),

                      gradient: const LinearGradient(

                        begin: Alignment.topLeft,

                        end: Alignment.bottomRight,

                        colors: [Color(0xFF1A3B8B), Color(0xFF1E293B)],

                      ),

                    ),

                    child: Column(

                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [

                        Row(

                          children: [

                            Container(

                              width: 44,

                              height: 44,

                              decoration: BoxDecoration(

                                color: Colors.white.withOpacity(0.12),

                                borderRadius: BorderRadius.circular(12),

                              ),

                              alignment: Alignment.center,

                              child: const Icon(Icons.savings_rounded, color: Colors.white, size: 22),

                            ),

                            const SizedBox(width: 12),

                            Column(

                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [

                                Text(

                                  widget.appLanguage == 'en' ? 'Total Savings' : 'Total Tabungan',

                                  style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.6), fontSize: 11),

                                ),

                                const SizedBox(height: 2),

                                Text(

                                  formatFullRupiah(totalCurrent),

                                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),

                                ),

                              ],

                            ),

                            const Spacer(),

                            Column(

                              crossAxisAlignment: CrossAxisAlignment.end,

                              children: [

                                Text(

                                  widget.appLanguage == 'en' ? 'Target' : 'Target',

                                  style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.6), fontSize: 11),

                                ),

                                const SizedBox(height: 2),

                                Text(

                                  formatFullRupiah(totalTarget),

                                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),

                                ),

                              ],

                            ),

                          ],

                        ),

                        const SizedBox(height: 16),

                        ClipRRect(

                          borderRadius: BorderRadius.circular(6),

                          child: LinearProgressIndicator(

                            value: totalTarget > 0 ? (totalCurrent / totalTarget).clamp(0.0, 1.0) : 0,

                            backgroundColor: Colors.white.withOpacity(0.15),

                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF4ADE80)),

                            minHeight: 6,

                          ),

                        ),

                      ],

                    ),

                  ),

                  ListView.builder(

                    shrinkWrap: true,

                    physics: const NeverScrollableScrollPhysics(),

                    padding: const EdgeInsets.only(bottom: 80),

                    itemCount: _goals.length,

                    itemBuilder: (context, index) {

                      return _buildGoalCard(_goals[index], colors);

                    },

                  ),

                ],

              ),

            ),

      floatingActionButton: FloatingActionButton(

        backgroundColor: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),

        elevation: 6,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

        onPressed: _addSavingsGoal,

        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),

      ),

    );



    return Container(

      color: colors.bg,

      child: Center(

        child: ClipRect(

          child: ConstrainedBox(

            constraints: const BoxConstraints(maxWidth: 480),

            child: mainWidget,

          ),

        ),

      ),

    );

  }

}



class TambahEditTabunganScreen extends StatefulWidget {

  final bool isDark;

  final String appLanguage;

  final SavingsGoal? goalToEdit;



  const TambahEditTabunganScreen({

    super.key,

    required this.isDark,

    required this.appLanguage,

    this.goalToEdit,

  });



  @override

  State<TambahEditTabunganScreen> createState() => _TambahEditTabunganScreenState();

}



class _TambahEditTabunganScreenState extends State<TambahEditTabunganScreen> {

  final TextEditingController _nameCtrl = TextEditingController();

  final TextEditingController _amountCtrl = TextEditingController();

  final TextEditingController _noteCtrl = TextEditingController();

  DateTime? _selectedDate;

  IconData? _selectedIcon;

  String? _selectedEmoji;

  String _namePreview = '';

  String _selectedTab = 'icons';



  final List<IconData> iconList = [

    Icons.flight_rounded,

    Icons.beach_access_rounded,

    Icons.home_rounded,

    Icons.directions_car_rounded,

    Icons.sports_esports_rounded,

    Icons.computer_rounded,

    Icons.school_rounded,

    Icons.favorite_rounded,

    Icons.child_care_rounded,

    Icons.fitness_center_rounded,

    Icons.restaurant_rounded,

    Icons.motorcycle_rounded,

    Icons.phone_android_rounded,

    Icons.savings_rounded,

    Icons.credit_card_rounded,

    Icons.wallet_rounded,

    Icons.local_mall_rounded,

    Icons.menu_book_rounded,

    Icons.apartment_rounded,

    Icons.airplane_ticket_rounded,

  ];



  final List<String> emojiList = [

    '✈️', '🏝️', '🏠', '🚗', '🎮', '💻', '🎓', '💍', '🎁', '📱', '🚲', '👟', '🍕', '🏋️', '📚', '💰'

  ];



  @override

  void initState() {

    super.initState();

    _nameCtrl.addListener(() {

      setState(() { _namePreview = _nameCtrl.text; });

    });

    _amountCtrl.addListener(() {

      setState(() {});

    });

    if (widget.goalToEdit != null) {

      final g = widget.goalToEdit!;

      _nameCtrl.text = g.name;

      _amountCtrl.text = g.targetAmount.toInt().toString();

      _noteCtrl.text = g.note ?? '';

      _selectedDate = g.targetDate;

      if (g.iconCodePoint != null) {

        _selectedIcon = IconData(g.iconCodePoint!, fontFamily: g.iconFontFamily ?? 'MaterialIcons');

      }

      _selectedEmoji = g.emoji;

      _namePreview = g.name;

      if (g.emoji != null) {

        _selectedTab = 'emojis';

      }

    } else {

      _selectedIcon = Icons.wallet_rounded;

    }

  }



  @override

  void dispose() {

    _nameCtrl.dispose();

    _amountCtrl.dispose();

    _noteCtrl.dispose();

    super.dispose();

  }



  Widget _buildBannerIconHelper() {

    if (_selectedEmoji != null && _selectedEmoji!.isNotEmpty) {

      return Text(_selectedEmoji!, style: const TextStyle(fontSize: 28));

    }

    return Icon(_selectedIcon ?? Icons.savings_rounded, color: Colors.white, size: 28);

  }



  void _pickDate() async {
    final now = DateTime.now();
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (context) => CustomDatePickerDialog(
        initialDate: _selectedDate ?? now,
        firstDate: now,
        lastDate: DateTime(now.year + 20),
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
      ),
    );
    if (picked != null) {
      setState(() { _selectedDate = picked; });
    }
  }



  void _save() {

    final name = _nameCtrl.text.trim();

    final amtStr = _amountCtrl.text.trim();

    if (name.isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(

          content: Text(widget.appLanguage == 'en' ? 'Goal name cannot be empty' : 'Nama tujuan tidak boleh kosong'),

        ),

      );

      return;

    }

    final amt = double.tryParse(amtStr) ?? 0.0;

    if (amt <= 0) {

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(

          content: Text(widget.appLanguage == 'en' ? 'Target amount must be greater than 0' : 'Target harus lebih dari 0'),

        ),

      );

      return;

    }



    final goal = SavingsGoal(

      id: widget.goalToEdit?.id ?? 'goal-${DateTime.now().millisecondsSinceEpoch}',

      name: name,

      targetAmount: amt,

      currentAmount: widget.goalToEdit?.currentAmount ?? 0,

      targetDate: _selectedDate,

      iconCodePoint: _selectedIcon?.codePoint,

      iconFontFamily: _selectedIcon?.fontFamily,

      emoji: _selectedEmoji,

      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),

      history: widget.goalToEdit?.history ?? [],

    );



    Navigator.pop(context, goal);

  }



  String _getMonthName(int month) {

    const idMonths = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];

    if (month >= 1 && month <= 12) return idMonths[month - 1];

    return '';

  }



  String _formatSavingsTargetRate(double value) {

    if (value >= 1000000) {

      double val = value / 1000000;

      if (val >= 10) {

        return '${val.toStringAsFixed(val % 1 == 0 ? 0 : 1)}M';

      } else {

        return '${val.toStringAsFixed(val % 1 == 0 ? 0 : 2)}M';

      }

    } else if (value >= 1000) {

      double val = value / 1000;

      if (val >= 100) {

        return '${val.toStringAsFixed(0)}K';

      } else if (val >= 10) {

        return '${val.toStringAsFixed(val % 1 == 0 ? 0 : 1)}K';

      } else {

        return '${val.toStringAsFixed(val % 1 == 0 ? 0 : 2)}K';

      }

    } else {

      return value.toStringAsFixed(0);

    }

  }



  Widget _buildFormLabel({

    required NectarTheme colors,

    required String text,

    required IconData icon,

  }) {

    return Row(

      children: [

        Container(

          padding: const EdgeInsets.all(4),

          decoration: BoxDecoration(

            color: colors.accent.withValues(alpha: 0.1),

            borderRadius: BorderRadius.circular(6),

          ),

          child: Icon(

            icon,

            color: colors.accent,

            size: 16,

          ),

        ),

        const SizedBox(width: 8),

        Text(

          text,

          style: GoogleFonts.outfit(

            color: colors.accent,

            fontWeight: FontWeight.w700,

            fontSize: 13,

          ),

        ),

      ],

    );

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(widget.isDark);



    double targetAmt = double.tryParse(_amountCtrl.text) ?? 0.0;

    int daysRemaining = 0;

    if (_selectedDate != null) {

      final now = DateTime.now();

      final todayMidnight = DateTime(now.year, now.month, now.day);

      final targetMidnight = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day);

      daysRemaining = targetMidnight.difference(todayMidnight).inDays;

      if (daysRemaining < 0) {

        daysRemaining = 0;

      }

    }



    Widget? targetVibesCard;

    if (_selectedDate != null && targetAmt > 0 && daysRemaining > 0) {

      final dailyRate = targetAmt / daysRemaining;

      final weeklyRate = dailyRate * 7;

      final monthlyRate = dailyRate * 30;



      final dailyStr = _formatSavingsTargetRate(dailyRate);

      final weeklyStr = _formatSavingsTargetRate(weeklyRate);

      final monthlyDisplayStr = _formatSavingsTargetRate(monthlyRate > targetAmt ? targetAmt : monthlyRate);



      targetVibesCard = Container(

        margin: const EdgeInsets.only(top: 16, bottom: 20),

        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(

          color: colors.elevatedCard,

          borderRadius: BorderRadius.circular(16),

          border: Border.all(color: colors.border),

        ),

        child: Column(

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            Row(

              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [

                Row(

                  children: [

                    Icon(Icons.wallet_rounded, color: colors.accent, size: 18),

                    const SizedBox(width: 8),

                    Text(

                      widget.appLanguage == 'en' ? 'To reach target' : 'Untuk mencapai target',

                      style: GoogleFonts.outfit(

                        color: colors.accent,

                        fontWeight: FontWeight.w700,

                        fontSize: 13,

                      ),

                    ),

                  ],

                ),

                Text(

                  widget.appLanguage == 'en' ? '$daysRemaining days' : '$daysRemaining hari',

                  style: GoogleFonts.outfit(

                    color: colors.textMuted,

                    fontSize: 11,

                    fontWeight: FontWeight.w500,

                  ),

                ),

              ],

            ),

            const SizedBox(height: 16),

            Row(

              children: [

                // Per Hari

                Expanded(

                  child: Container(

                    padding: const EdgeInsets.symmetric(vertical: 12),

                    decoration: BoxDecoration(

                      color: const Color(0xFFE6F4EA),

                      borderRadius: BorderRadius.circular(12),

                      border: Border.all(color: const Color(0xFF1E8E3E).withOpacity(0.3)),

                    ),

                    child: Column(

                      children: [

                        const Icon(Icons.wb_sunny_rounded, color: Color(0xFF1E8E3E), size: 16),

                        const SizedBox(height: 8),

                        Text(

                          dailyStr,

                          style: GoogleFonts.outfit(

                            color: const Color(0xFF1E8E3E),

                            fontWeight: FontWeight.w800,

                            fontSize: 15,

                          ),

                        ),

                        const SizedBox(height: 2),

                        Text(

                          widget.appLanguage == 'en' ? 'per day' : 'per hari',

                          style: GoogleFonts.outfit(

                            color: const Color(0xFF1E8E3E).withOpacity(0.7),

                            fontSize: 9,

                            fontWeight: FontWeight.w500,

                          ),

                        ),

                      ],

                    ),

                  ),

                ),

                const SizedBox(width: 8),

                // Per Minggu

                Expanded(

                  child: Container(

                    padding: const EdgeInsets.symmetric(vertical: 12),

                    decoration: BoxDecoration(

                      color: const Color(0xFFE8F0FE),

                      borderRadius: BorderRadius.circular(12),

                      border: Border.all(color: const Color(0xFF1A73E8).withOpacity(0.3)),

                    ),

                    child: Column(

                      children: [

                        const Icon(Icons.date_range_rounded, color: Color(0xFF1A73E8), size: 16),

                        const SizedBox(height: 8),

                        Text(

                          weeklyStr,

                          style: GoogleFonts.outfit(

                            color: const Color(0xFF1A73E8),

                            fontWeight: FontWeight.w800,

                            fontSize: 15,

                          ),

                        ),

                        const SizedBox(height: 2),

                        Text(

                          widget.appLanguage == 'en' ? 'per week' : 'per minggu',

                          style: GoogleFonts.outfit(

                            color: const Color(0xFF1A73E8).withOpacity(0.7),

                            fontSize: 9,

                            fontWeight: FontWeight.w500,

                          ),

                        ),

                      ],

                    ),

                  ),

                ),

                const SizedBox(width: 8),

                // Per Bulan

                Expanded(

                  child: Container(

                    padding: const EdgeInsets.symmetric(vertical: 12),

                    decoration: BoxDecoration(

                      color: const Color(0xFFFEF7E0),

                      borderRadius: BorderRadius.circular(12),

                      border: Border.all(color: const Color(0xFFF9AB00).withOpacity(0.3)),

                    ),

                    child: Column(

                      children: [

                        const Icon(Icons.calendar_today_rounded, color: Color(0xFFF9AB00), size: 16),

                        const SizedBox(height: 8),

                        Text(

                          monthlyDisplayStr,

                          style: GoogleFonts.outfit(

                            color: const Color(0xFFF9AB00),

                            fontWeight: FontWeight.w800,

                            fontSize: 15,

                          ),

                        ),

                        const SizedBox(height: 2),

                        Text(

                          widget.appLanguage == 'en' ? 'per month' : 'per bulan',

                          style: GoogleFonts.outfit(

                            color: const Color(0xFFF9AB00).withOpacity(0.7),

                            fontSize: 9,

                            fontWeight: FontWeight.w500,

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



    final mainWidget = Scaffold(

      backgroundColor: colors.bg,

      appBar: PreferredSize(

        preferredSize: const Size.fromHeight(60),

        child: SafeArea(

          child: Container(

            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),

            decoration: BoxDecoration(

              color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFF1A3B8B),

            ),

            child: Row(

              children: [

                IconButton(

                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),

                  onPressed: () => Navigator.pop(context),

                ),

                const SizedBox(width: 4),

                Text(

                  widget.goalToEdit == null

                      ? (widget.appLanguage == 'en' ? 'New Savings Goal' : 'Tambah Target Tabungan')

                      : (widget.appLanguage == 'en' ? 'Edit Goal' : 'Ubah Target Tabungan'),

                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),

                ),

              ],

            ),

          ),

        ),

      ),

      body: SingleChildScrollView(

        child: Column(

          children: [

            // Banner preview

            Container(

              width: double.infinity,

              margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),

              padding: const EdgeInsets.all(24),

              decoration: BoxDecoration(

                color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFF1A3B8B),

                borderRadius: BorderRadius.circular(20),

              ),

              child: Row(

                children: [

                  Container(

                    width: 56,

                    height: 56,

                    decoration: BoxDecoration(

                      color: Colors.white.withOpacity(0.12),

                      borderRadius: BorderRadius.circular(16),

                    ),

                    alignment: Alignment.center,

                    child: _buildBannerIconHelper(),

                  ),

                  const SizedBox(width: 16),

                  Expanded(

                    child: Column(

                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [

                        Text(

                          widget.appLanguage == 'en' ? 'New Savings' : 'Tabungan Baru',

                          style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.6), fontSize: 11),

                        ),

                        const SizedBox(height: 4),

                        Text(

                          _namePreview.isEmpty

                              ? (widget.appLanguage == 'en' ? 'Example: Liburan Bali' : 'Contoh: Liburan Bali')

                              : _namePreview,

                          style: GoogleFonts.outfit(

                            color: Colors.white,

                            fontSize: 16,

                            fontWeight: FontWeight.bold,

                          ),

                        ),

                      ],

                    ),

                  ),

                ],

              ),

            ),

            Padding(

              padding: const EdgeInsets.all(20),

              child: Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  _buildFormLabel(

                    colors: colors,

                    text: widget.appLanguage == 'en' ? 'Goal Name' : 'Nama Tujuan',

                    icon: Icons.title_rounded,

                  ),

                  const SizedBox(height: 8),

                  TextField(

                    controller: _nameCtrl,

                    style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600),

                    decoration: InputDecoration(

                      hintText: widget.appLanguage == 'en' ? 'Example: Liburan Bali' : 'Contoh: Liburan Bali',

                      hintStyle: GoogleFonts.outfit(color: colors.textMuted),

                      prefixIcon: Icon(Icons.mode_edit_outline_rounded, color: colors.textMuted, size: 20),

                      filled: true,

                      fillColor: colors.elevatedCard,

                      border: OutlineInputBorder(

                        borderRadius: BorderRadius.circular(16),

                        borderSide: BorderSide(color: colors.border),

                      ),

                      enabledBorder: OutlineInputBorder(

                        borderRadius: BorderRadius.circular(16),

                        borderSide: BorderSide(color: colors.border),

                      ),

                      focusedBorder: OutlineInputBorder(

                        borderRadius: BorderRadius.circular(16),

                        borderSide: BorderSide(color: colors.accent, width: 1.5),

                      ),

                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

                    ),

                  ),

                  const SizedBox(height: 16),

                  _buildFormLabel(

                    colors: colors,

                    text: widget.appLanguage == 'en' ? 'Target Amount' : 'Target Nominal',

                    icon: Icons.account_balance_wallet_rounded,

                  ),

                  const SizedBox(height: 8),

                  TextField(

                    controller: _amountCtrl,

                    keyboardType: TextInputType.number,

                    style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600),

                    decoration: InputDecoration(

                      hintText: '0',

                      hintStyle: GoogleFonts.outfit(color: colors.textMuted),

                      prefixIcon: Icon(Icons.payments_rounded, color: colors.textMuted, size: 20),

                      filled: true,

                      fillColor: colors.elevatedCard,

                      border: OutlineInputBorder(

                        borderRadius: BorderRadius.circular(16),

                        borderSide: BorderSide(color: colors.border),

                      ),

                      enabledBorder: OutlineInputBorder(

                        borderRadius: BorderRadius.circular(16),

                        borderSide: BorderSide(color: colors.border),

                      ),

                      focusedBorder: OutlineInputBorder(

                        borderRadius: BorderRadius.circular(16),

                        borderSide: BorderSide(color: colors.accent, width: 1.5),

                      ),

                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

                    ),

                  ),

                  const SizedBox(height: 16),

                  _buildFormLabel(

                    colors: colors,

                    text: widget.appLanguage == 'en' ? 'Target Date' : 'Target Tanggal',

                    icon: Icons.calendar_month_rounded,

                  ),

                  const SizedBox(height: 8),

                  GestureDetector(

                    onTap: _pickDate,

                    child: Container(

                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

                      decoration: BoxDecoration(

                        color: colors.elevatedCard,

                        borderRadius: BorderRadius.circular(16),

                        border: Border.all(color: colors.border),

                      ),

                      child: Row(

                        children: [

                          Icon(Icons.calendar_today_rounded, color: colors.textMuted, size: 20),

                          const SizedBox(width: 12),

                          Expanded(

                            child: Text(

                              _selectedDate == null

                                  ? (widget.appLanguage == 'en' ? 'Date not set yet' : 'Tanggal belum diatur')

                                  : '${_selectedDate!.day} ${_getMonthName(_selectedDate!.month)} ${_selectedDate!.year}',

                              style: GoogleFonts.outfit(

                                color: _selectedDate == null ? colors.textMuted : colors.text,

                                fontWeight: FontWeight.w600,

                              ),

                            ),

                          ),

                          if (_selectedDate != null)

                            GestureDetector(

                              onTap: () {

                                setState(() {

                                  _selectedDate = null;

                                });

                              },

                              child: Icon(Icons.close_rounded, color: colors.textMuted, size: 18),

                            )

                          else

                            Container(

                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),

                              decoration: BoxDecoration(

                                color: colors.border.withValues(alpha: 0.5),

                                borderRadius: BorderRadius.circular(8),

                              ),

                              child: Text(

                                widget.appLanguage == 'en' ? 'Optional' : 'Opsional',

                                style: GoogleFonts.outfit(

                                  color: colors.textMuted,

                                  fontSize: 10,

                                  fontWeight: FontWeight.bold,

                                ),

                              ),

                            ),

                        ],

                      ),

                    ),

                  ),

                  if (targetVibesCard != null) targetVibesCard,

                  const SizedBox(height: 20),

                  _buildFormLabel(

                    colors: colors,

                    text: widget.appLanguage == 'en' ? 'Select Icon' : 'Pilih Ikon:',

                    icon: Icons.emoji_emotions_rounded,

                  ),

                  const SizedBox(height: 12),

                  Row(

                    children: [

                      // Icons Tab

                      GestureDetector(

                        onTap: () => setState(() => _selectedTab = 'icons'),

                        child: Container(

                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),

                          decoration: BoxDecoration(

                            color: _selectedTab == 'icons' ? colors.accent : colors.card,

                            borderRadius: BorderRadius.circular(20),

                            border: Border.all(

                              color: _selectedTab == 'icons' ? colors.accent : colors.border,

                            ),

                          ),

                          child: Text(

                            'Icons',

                            style: GoogleFonts.outfit(

                              color: _selectedTab == 'icons' ? Colors.white : colors.textMuted,

                              fontWeight: FontWeight.bold,

                              fontSize: 13,

                            ),

                          ),

                        ),

                      ),

                      const SizedBox(width: 8),

                      // Emoji Tab

                      GestureDetector(

                        onTap: () => setState(() => _selectedTab = 'emojis'),

                        child: Container(

                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),

                          decoration: BoxDecoration(

                            color: _selectedTab == 'emojis' ? colors.accent : colors.card,

                            borderRadius: BorderRadius.circular(20),

                            border: Border.all(

                              color: _selectedTab == 'emojis' ? colors.accent : colors.border,

                            ),

                          ),

                          child: Text(

                            'Emoji',

                            style: GoogleFonts.outfit(

                              color: _selectedTab == 'emojis' ? Colors.white : colors.textMuted,

                              fontWeight: FontWeight.bold,

                              fontSize: 13,

                            ),

                          ),

                        ),

                      ),

                    ],

                  ),

                  const SizedBox(height: 16),

                  if (_selectedTab == 'icons')

                    Wrap(

                      spacing: 12,

                      runSpacing: 12,

                      children: iconList.map((icon) {

                        final isSelected = _selectedIcon == icon && _selectedEmoji == null;

                        return GestureDetector(

                          onTap: () => setState(() {

                            _selectedIcon = icon;

                            _selectedEmoji = null;

                          }),

                          child: Container(

                            width: 52,

                            height: 52,

                            decoration: BoxDecoration(

                              color: isSelected ? colors.accent : colors.elevatedCard,

                              borderRadius: BorderRadius.circular(16),

                              border: Border.all(color: isSelected ? colors.accent : colors.border),

                            ),

                            child: Icon(

                              icon,

                              color: isSelected ? Colors.white : colors.textSub,

                              size: 24,

                            ),

                          ),

                        );

                      }).toList(),

                    )

                  else

                    Wrap(

                      spacing: 12,

                      runSpacing: 12,

                      children: emojiList.map((emoji) {

                        final isSelected = _selectedEmoji == emoji;

                        return GestureDetector(

                          onTap: () => setState(() {

                            _selectedEmoji = emoji;

                            _selectedIcon = null;

                          }),

                          child: Container(

                            width: 52,

                            height: 52,

                            decoration: BoxDecoration(

                              color: isSelected ? colors.accent : colors.elevatedCard,

                              borderRadius: BorderRadius.circular(16),

                              border: Border.all(color: isSelected ? colors.accent : colors.border),

                            ),

                            alignment: Alignment.center,

                            child: Text(

                              emoji,

                              style: const TextStyle(fontSize: 24),

                            ),

                          ),

                        );

                      }).toList(),

                    ),

                  const SizedBox(height: 24),

                  _buildFormLabel(

                    colors: colors,

                    text: widget.appLanguage == 'en' ? 'Note' : 'Catatan',

                    icon: Icons.event_note_rounded,

                  ),

                  const SizedBox(height: 8),

                  TextField(

                    controller: _noteCtrl,

                    maxLines: 2,

                    style: GoogleFonts.outfit(color: colors.text),

                    decoration: InputDecoration(

                      hintText: widget.appLanguage == 'en' ? 'Optional' : 'Opsional',

                      hintStyle: GoogleFonts.outfit(color: colors.textMuted),

                      prefixIcon: Padding(

                        padding: const EdgeInsets.only(bottom: 12.0),

                        child: Icon(Icons.event_note_rounded, color: colors.textMuted, size: 20),

                      ),

                      filled: true,

                      fillColor: colors.elevatedCard,

                      border: OutlineInputBorder(

                        borderRadius: BorderRadius.circular(16),

                        borderSide: BorderSide(color: colors.border),

                      ),

                      enabledBorder: OutlineInputBorder(

                        borderRadius: BorderRadius.circular(16),

                        borderSide: BorderSide(color: colors.border),

                      ),

                      focusedBorder: OutlineInputBorder(

                        borderRadius: BorderRadius.circular(16),

                        borderSide: BorderSide(color: colors.accent, width: 1.5),

                      ),

                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

                    ),

                  ),

                  const SizedBox(height: 24),

                  SizedBox(

                    width: double.infinity,

                    height: 50,

                    child: ElevatedButton(

                      style: ElevatedButton.styleFrom(

                        backgroundColor: colors.accent,

                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                        elevation: 0,

                      ),

                      onPressed: _save,

                      child: Row(

                        mainAxisAlignment: MainAxisAlignment.center,

                        children: [

                          Icon(

                            widget.goalToEdit == null ? Icons.add_circle_outline_rounded : Icons.save_rounded,

                            color: Colors.white,

                            size: 18,

                          ),

                          const SizedBox(width: 8),

                          Text(

                            widget.goalToEdit == null

                                ? (widget.appLanguage == 'en' ? 'Create' : 'Buat')

                                : (widget.appLanguage == 'en' ? 'Save' : 'Simpan'),

                            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),

                          ),

                        ],

                      ),

                    ),

                  ),

                  const SizedBox(height: 32),

                ],

              ),

            ),

          ],

        ),

      ),

    );



    return Container(

      color: colors.bg,

      child: Center(

        child: ClipRect(

          child: ConstrainedBox(

            constraints: const BoxConstraints(maxWidth: 480),

            child: mainWidget,

          ),

        ),

      ),

    );

  }

}



// =====================================================================

// DETAIL TABUNGAN SCREEN

// =====================================================================



class DetailTabunganScreen extends StatefulWidget {

  final bool isDark;

  final String appLanguage;

  final SavingsGoal goal;

  final List<FinAccount> userAccounts;

  final Function(List<FinAccount>) onAccountsChanged;

  final Function(SavingsGoal) onGoalUpdated;

  final Function(SavingsGoal) onGoalDeleted;



  const DetailTabunganScreen({

    super.key,

    required this.isDark,

    required this.appLanguage,

    required this.goal,

    required this.userAccounts,

    required this.onAccountsChanged,

    required this.onGoalUpdated,

    required this.onGoalDeleted,

  });



  @override

  State<DetailTabunganScreen> createState() => _DetailTabunganScreenState();

}



class _DetailTabunganScreenState extends State<DetailTabunganScreen> {

  late SavingsGoal _goal;

  bool _isFabMenuOpen = false;



  @override

  void initState() {

    super.initState();

    _goal = widget.goal;

  }



  void _editSavingsGoal() async {

    final result = await Navigator.push<SavingsGoal>(

      context,

      MaterialPageRoute(

        builder: (context) => TambahEditTabunganScreen(

          isDark: widget.isDark,

          appLanguage: widget.appLanguage,

          goalToEdit: _goal,

        ),

      ),

    );

    if (result != null) {

      setState(() { _goal = result; });

      widget.onGoalUpdated(result);

    }

  }



  void _deleteSavingsGoal() {

    showDialog(

      context: context,

      builder: (ctx) {

        final colors = NectarTheme(widget.isDark);

        return AlertDialog(

          backgroundColor: colors.card,

          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

          title: Text(

            widget.appLanguage == 'en' ? 'Delete Goal?' : 'Hapus Tabungan?',

            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),

          ),

          content: Text(

            widget.appLanguage == 'en'

                ? 'This action cannot be undone.'

                : 'Tindakan ini tidak dapat dibatalkan.',

            style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),

          ),

          actions: [

            TextButton(

              onPressed: () => Navigator.pop(ctx),

              child: Text(

                widget.appLanguage == 'en' ? 'Cancel' : 'Batal',

                style: GoogleFonts.outfit(color: colors.textMuted),

              ),

            ),

            ElevatedButton(

              style: ElevatedButton.styleFrom(

                backgroundColor: colors.red,

                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),

                elevation: 0,

              ),

              onPressed: () {

                Navigator.pop(ctx);

                widget.onGoalDeleted(_goal);

                Navigator.pop(context);

              },

              child: Text(

                widget.appLanguage == 'en' ? 'Delete' : 'Hapus',

                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),

              ),

            ),

          ],

        );

      },

    );

  }



  void _addSavingsBalance() {

    final colors = NectarTheme(widget.isDark);

    final TextEditingController amountCtrl = TextEditingController();

    String? selectedAccId = widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : null;



    showModalBottomSheet(

      context: context,

      backgroundColor: Colors.transparent,

      isScrollControlled: true,

      builder: (ctx) {

        return StatefulBuilder(

          builder: (sheetCtx, setSheetState) {

            return Padding(

              padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),

              child: Container(

                decoration: BoxDecoration(

                  color: colors.card,

                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),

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

                      widget.appLanguage == 'en' ? 'Add to Savings' : 'Tambah Tabungan',

                      style: GoogleFonts.outfit(color: colors.text, fontSize: 18, fontWeight: FontWeight.bold),

                    ),

                    const SizedBox(height: 4),

                    Text(

                      _goal.name,

                      style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),

                    ),

                    const SizedBox(height: 20),

                    Text(

                      widget.appLanguage == 'en' ? 'Amount' : 'Jumlah',

                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12, fontWeight: FontWeight.w600),

                    ),

                    const SizedBox(height: 8),

                    TextField(

                      controller: amountCtrl,

                      autofocus: true,

                      keyboardType: TextInputType.number,

                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 18),

                      decoration: InputDecoration(

                        prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',

                        prefixStyle: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.w600),

                        filled: true,

                        fillColor: colors.bg,

                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),

                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

                      ),

                    ),

                    if (widget.userAccounts.isNotEmpty) ...[

                      const SizedBox(height: 16),

                      Text(

                        widget.appLanguage == 'en' ? 'From Account' : 'Dari Akun',

                        style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12, fontWeight: FontWeight.w600),

                      ),

                      const SizedBox(height: 8),

                      ...widget.userAccounts.map((acc) {

                        return GestureDetector(

                          onTap: () => setSheetState(() => selectedAccId = acc.id),

                          child: Container(

                            margin: const EdgeInsets.only(bottom: 6),

                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),

                            decoration: BoxDecoration(

                              color: selectedAccId == acc.id ? colors.accent.withOpacity(0.1) : colors.bg,

                              borderRadius: BorderRadius.circular(10),

                              border: Border.all(

                                color: selectedAccId == acc.id ? colors.accent : colors.border,

                              ),

                            ),

                            child: Row(

                              children: [

                                _buildAccountIconHelper(acc, colors: colors),

                                const SizedBox(width: 10),

                                Text(acc.name, style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600)),

                                const Spacer(),

                                if (selectedAccId == acc.id)

                                  Icon(Icons.check_circle_rounded, color: colors.accent, size: 18),

                              ],

                            ),

                          ),

                        );

                      }),

                    ],

                    const SizedBox(height: 20),

                    SizedBox(

                      width: double.infinity,

                      height: 50,

                      child: ElevatedButton(

                        style: ElevatedButton.styleFrom(

                          backgroundColor: colors.accent,

                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                          elevation: 0,

                        ),

                        onPressed: () {

                          final amt = double.tryParse(amountCtrl.text.trim());

                          if (amt == null || amt <= 0) {

                            ScaffoldMessenger.of(context).showSnackBar(

                              SnackBar(content: Text(widget.appLanguage == 'en' ? 'Invalid amount' : 'Jumlah tidak valid')),

                            );

                            return;

                          }

                          if (selectedAccId != null) {

                            final accIdx = widget.userAccounts.indexWhere((a) => a.id == selectedAccId);

                            if (accIdx != -1) {

                              widget.userAccounts[accIdx].balance -= amt;

                              widget.onAccountsChanged(widget.userAccounts);

                            }

                          }

                          setState(() {

                            _goal.currentAmount += amt;

                            _goal.history.insert(0, SavingsHistoryLog(

                              id: 'log-${DateTime.now().millisecondsSinceEpoch}',

                              amount: amt,

                              date: DateTime.now(),

                              note: widget.appLanguage == 'en' ? 'Added to savings' : 'Ditambahkan ke tabungan',

                            ));

                          });

                          widget.onGoalUpdated(_goal);

                          Navigator.pop(sheetCtx);

                          ScaffoldMessenger.of(context).showSnackBar(

                            SnackBar(

                              content: Text(

                                widget.appLanguage == 'en'

                                    ? 'Added ${formatFullRupiah(amt)} to ${_goal.name}'

                                    : 'Berhasil menambahkan ${formatFullRupiah(amt)} ke ${_goal.name}',

                              ),

                              backgroundColor: colors.green,

                            ),

                          );

                        },

                        child: Text(

                          widget.appLanguage == 'en' ? 'Save' : 'Simpan',

                          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),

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



  void _withdrawSavingsBalance() {

    final colors = NectarTheme(widget.isDark);

    final TextEditingController amountCtrl = TextEditingController();

    String? selectedAccId = widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : null;



    showModalBottomSheet(

      context: context,

      backgroundColor: Colors.transparent,

      isScrollControlled: true,

      builder: (ctx) {

        return StatefulBuilder(

          builder: (sheetCtx, setSheetState) {

            return Padding(

              padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),

              child: Container(

                decoration: BoxDecoration(

                  color: colors.card,

                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),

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

                      widget.appLanguage == 'en' ? 'Withdraw Savings' : 'Tarik Tabungan',

                      style: GoogleFonts.outfit(color: colors.text, fontSize: 18, fontWeight: FontWeight.bold),

                    ),

                    const SizedBox(height: 4),

                    Text(

                      _goal.name,

                      style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),

                    ),

                    const SizedBox(height: 20),

                    Text(

                      widget.appLanguage == 'en' ? 'Amount' : 'Jumlah',

                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12, fontWeight: FontWeight.w600),

                    ),

                    const SizedBox(height: 8),

                    TextField(

                      controller: amountCtrl,

                      autofocus: true,

                      keyboardType: TextInputType.number,

                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 18),

                      decoration: InputDecoration(

                        prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',

                        prefixStyle: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.w600),

                        filled: true,

                        fillColor: colors.bg,

                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),

                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

                      ),

                    ),

                    if (widget.userAccounts.isNotEmpty) ...[

                      const SizedBox(height: 16),

                      Text(

                        widget.appLanguage == 'en' ? 'To Account' : 'Ke Akun',

                        style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12, fontWeight: FontWeight.w600),

                      ),

                      const SizedBox(height: 8),

                      ...widget.userAccounts.map((acc) {

                        return GestureDetector(

                          onTap: () => setSheetState(() => selectedAccId = acc.id),

                          child: Container(

                            margin: const EdgeInsets.only(bottom: 6),

                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),

                            decoration: BoxDecoration(

                              color: selectedAccId == acc.id ? colors.accent.withOpacity(0.1) : colors.bg,

                              borderRadius: BorderRadius.circular(10),

                              border: Border.all(

                                color: selectedAccId == acc.id ? colors.accent : colors.border,

                              ),

                            ),

                            child: Row(

                              children: [

                                _buildAccountIconHelper(acc, colors: colors),

                                const SizedBox(width: 10),

                                Text(acc.name, style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600)),

                                const Spacer(),

                                if (selectedAccId == acc.id)

                                  Icon(Icons.check_circle_rounded, color: colors.accent, size: 18),

                              ],

                            ),

                          ),

                        );

                      }),

                    ],

                    const SizedBox(height: 20),

                    SizedBox(

                      width: double.infinity,

                      height: 50,

                      child: ElevatedButton(

                        style: ElevatedButton.styleFrom(

                          backgroundColor: const Color(0xFFF9AB00),

                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                          elevation: 0,

                        ),

                        onPressed: () {

                          final amt = double.tryParse(amountCtrl.text.trim());

                          if (amt == null || amt <= 0) {

                            ScaffoldMessenger.of(context).showSnackBar(

                              SnackBar(content: Text(widget.appLanguage == 'en' ? 'Invalid amount' : 'Jumlah tidak valid')),

                            );

                            return;

                          }

                          if (amt > _goal.currentAmount) {

                            ScaffoldMessenger.of(context).showSnackBar(

                              SnackBar(content: Text(widget.appLanguage == 'en' ? 'Insufficient savings' : 'Tabungan tidak mencukupi')),

                            );

                            return;

                          }

                          if (selectedAccId != null) {

                            final accIdx = widget.userAccounts.indexWhere((a) => a.id == selectedAccId);

                            if (accIdx != -1) {

                              widget.userAccounts[accIdx].balance += amt;

                              widget.onAccountsChanged(widget.userAccounts);

                            }

                          }

                          setState(() {

                            _goal.currentAmount -= amt;

                            _goal.history.insert(0, SavingsHistoryLog(

                              id: 'log-${DateTime.now().millisecondsSinceEpoch}',

                              amount: -amt, // negative for withdrawal!

                              date: DateTime.now(),

                              note: widget.appLanguage == 'en' ? 'Withdrawn from savings' : 'Ditarik dari tabungan',

                            ));

                          });

                          widget.onGoalUpdated(_goal);

                          Navigator.pop(sheetCtx);

                          ScaffoldMessenger.of(context).showSnackBar(

                            SnackBar(

                              content: Text(

                                widget.appLanguage == 'en'

                                    ? 'Withdrawn ${formatFullRupiah(amt)} from ${_goal.name}'

                                    : 'Berhasil menarik ${formatFullRupiah(amt)} dari ${_goal.name}',

                              ),

                              backgroundColor: const Color(0xFFF9AB00),

                            ),

                          );

                        },

                        child: Text(

                          widget.appLanguage == 'en' ? 'Withdraw' : 'Tarik',

                          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),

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



  Widget _buildGoalIconHelper(NectarTheme colors) {

    if (_goal.emoji != null && _goal.emoji!.isNotEmpty) {

      return Text(_goal.emoji!, style: const TextStyle(fontSize: 32));

    }

    return Icon(

      _goal.iconCodePoint != null

          ? IconData(_goal.iconCodePoint!, fontFamily: _goal.iconFontFamily ?? 'MaterialIcons')

          : Icons.wallet_rounded,

      color: Colors.white,

      size: 32,

    );

  }



  String _getMonthName(int month) {

    const idMonths = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];

    if (month >= 1 && month <= 12) return idMonths[month - 1];

    return '';

  }



  Widget _buildDetailRowItem({

    required NectarTheme colors,

    required String label,

    required String value,

    required IconData icon,

    required Color iconBgColor,

    required Color iconColor,

  }) {

    return Container(

      margin: const EdgeInsets.only(bottom: 12),

      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

      decoration: BoxDecoration(

        color: colors.card,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: colors.border),

        boxShadow: [

          BoxShadow(

            color: Colors.black.withOpacity(0.02),

            blurRadius: 10,

            offset: const Offset(0, 4),

          ),

        ],

      ),

      child: Row(

        children: [

          Container(

            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(

              color: iconBgColor,

              borderRadius: BorderRadius.circular(12),

            ),

            child: Icon(

              icon,

              color: iconColor,

              size: 20,

            ),

          ),

          const SizedBox(width: 16),

          Column(

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              Text(

                label,

                style: GoogleFonts.outfit(

                  color: colors.textMuted,

                  fontSize: 11,

                  fontWeight: FontWeight.w500,

                ),

              ),

              const SizedBox(height: 4),

              Text(

                value,

                style: GoogleFonts.outfit(

                  color: colors.text,

                  fontWeight: FontWeight.bold,

                  fontSize: 14,

                ),

              ),

            ],

          ),

        ],

      ),

    );

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(widget.isDark);

    final pct = _goal.targetAmount > 0 ? (_goal.currentAmount / _goal.targetAmount) : 0.0;

    final remaining = _goal.targetAmount - _goal.currentAmount;



    double targetAmt = _goal.targetAmount;

    int daysRemaining = 0;

    if (_goal.targetDate != null) {

      final now = DateTime.now();

      final todayMidnight = DateTime(now.year, now.month, now.day);

      final targetMidnight = DateTime(_goal.targetDate!.year, _goal.targetDate!.month, _goal.targetDate!.day);

      daysRemaining = targetMidnight.difference(todayMidnight).inDays;

      if (daysRemaining < 0) {

        daysRemaining = 0;

      }

    }



    String dailyStr = '-';

    String weeklyStr = '-';

    String monthlyDisplayStr = '-';

    if (_goal.targetDate != null && daysRemaining > 0) {

      final dailyRate = targetAmt / daysRemaining;

      final weeklyRate = dailyRate * 7;

      final monthlyRate = dailyRate * 30;



      dailyStr = formatFullRupiah(dailyRate.roundToDouble());

      weeklyStr = formatFullRupiah(weeklyRate.roundToDouble());

      monthlyDisplayStr = formatFullRupiah((monthlyRate > targetAmt ? targetAmt : monthlyRate).roundToDouble());

    }



    final mainWidget = Scaffold(

      backgroundColor: colors.bg,

      body: Stack(

        children: [

          SingleChildScrollView(

            child: Column(

          children: [

            // Header Card with Blue Gradient

            Container(

              width: double.infinity,

              padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),

              decoration: BoxDecoration(

                gradient: LinearGradient(

                  colors: widget.isDark

                      ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]

                      : [const Color(0xFF1A3B8B), const Color(0xFF2E5BBA)],

                  begin: Alignment.topLeft,

                  end: Alignment.bottomRight,

                ),

              ),

              child: Column(

                children: [

                  Row(

                    children: [

                      IconButton(

                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),

                        onPressed: () => Navigator.pop(context),

                      ),

                      const SizedBox(width: 8),

                      Column(

                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [

                          Text(

                            _goal.name,

                            style: GoogleFonts.outfit(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),

                          ),

                          const SizedBox(height: 2),

                          Text(

                            '${(pct * 100).toStringAsFixed(1)}% · ${formatFullRupiah(_goal.currentAmount)}',

                            style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.7), fontSize: 11),

                          ),

                        ],

                      ),

                      const Spacer(),

                      Theme(

                        data: Theme.of(context).copyWith(

                          cardColor: colors.card,

                        ),

                        child: PopupMenuButton<String>(

                          icon: Container(

                            padding: const EdgeInsets.all(8),

                            decoration: BoxDecoration(

                              color: Colors.white.withOpacity(0.12),

                              shape: BoxShape.circle,

                            ),

                            child: const Icon(Icons.more_vert_rounded, color: Colors.white, size: 20),

                          ),

                          onSelected: (val) {

                            if (val == 'edit') {

                              _editSavingsGoal();

                            } else if (val == 'delete') {

                              _deleteSavingsGoal();

                            }

                          },

                          itemBuilder: (ctx) => [

                            PopupMenuItem(

                              value: 'edit',

                              child: Row(

                                children: [

                                  Icon(Icons.edit_rounded, color: colors.text, size: 18),

                                  const SizedBox(width: 8),

                                  Text(

                                    widget.appLanguage == 'en' ? 'Edit' : 'Ubah',

                                    style: GoogleFonts.outfit(color: colors.text),

                                  ),

                                ],

                              ),

                            ),

                            PopupMenuItem(

                              value: 'delete',

                              child: Row(

                                children: [

                                  Icon(Icons.delete_rounded, color: colors.red, size: 18),

                                  const SizedBox(width: 8),

                                  Text(

                                    widget.appLanguage == 'en' ? 'Delete' : 'Hapus',

                                    style: GoogleFonts.outfit(color: colors.red),

                                  ),

                                ],

                              ),

                            ),

                          ],

                        ),

                      ),

                    ],

                  ),

                  const SizedBox(height: 24),

                  Row(

                    children: [

                      // Double ring circle avatar

                      Container(

                        width: 90,

                        height: 90,

                        decoration: BoxDecoration(

                          color: Colors.white.withOpacity(0.08),

                          shape: BoxShape.circle,

                          border: Border.all(color: Colors.white.withOpacity(0.12), width: 6),

                        ),

                        alignment: Alignment.center,

                        child: Container(

                          width: 66,

                          height: 66,

                          decoration: BoxDecoration(

                            color: Colors.white.withOpacity(0.15),

                            shape: BoxShape.circle,

                          ),

                          alignment: Alignment.center,

                          child: _buildGoalIconHelper(colors),

                        ),

                      ),

                      const SizedBox(width: 20),

                      Expanded(

                        child: Column(

                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [

                            // Progress Pill

                            Container(

                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),

                              decoration: BoxDecoration(

                                color: Colors.white.withOpacity(0.12),

                                borderRadius: BorderRadius.circular(20),

                              ),

                              child: Text(

                                widget.appLanguage == 'en' ? '${(pct * 100).toStringAsFixed(1)}% Completed' : '${(pct * 100).toStringAsFixed(1)}% Selesai',

                                style: GoogleFonts.outfit(

                                  color: Colors.white,

                                  fontWeight: FontWeight.bold,

                                  fontSize: 12,

                                ),

                              ),

                            ),

                            const SizedBox(height: 10),

                            Text(

                              formatFullRupiah(_goal.currentAmount),

                              style: GoogleFonts.outfit(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),

                            ),

                            const SizedBox(height: 2),

                            Text(

                              'dari ${formatFullRupiah(_goal.targetAmount)}',

                              style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.7), fontSize: 12),

                            ),

                            const SizedBox(height: 12),

                            ClipRRect(

                              borderRadius: BorderRadius.circular(4),

                              child: LinearProgressIndicator(

                                value: pct.clamp(0.0, 1.0),

                                backgroundColor: Colors.white.withOpacity(0.2),

                                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),

                                minHeight: 6,

                              ),

                            ),

                          ],

                        ),

                      ),

                    ],

                  ),

                  Container(

                    margin: const EdgeInsets.only(top: 24),

                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),

                    decoration: BoxDecoration(

                      color: Colors.white.withOpacity(0.08),

                      borderRadius: BorderRadius.circular(16),

                    ),

                    child: Row(

                      children: [

                        Expanded(

                          child: Column(

                            children: [

                              Row(

                                mainAxisAlignment: MainAxisAlignment.center,

                                children: [

                                  Icon(Icons.wb_sunny_rounded, color: Colors.white.withOpacity(0.7), size: 12),

                                  const SizedBox(width: 4),

                                  Text(

                                    widget.appLanguage == 'en' ? 'per day' : 'per hari',

                                    style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.7), fontSize: 10),

                                  ),

                                ],

                              ),

                              const SizedBox(height: 6),

                              Text(

                                dailyStr,

                                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),

                              ),

                            ],

                          ),

                        ),

                        Container(width: 1, height: 32, color: Colors.white.withOpacity(0.15)),

                        Expanded(

                          child: Column(

                            children: [

                              Row(

                                mainAxisAlignment: MainAxisAlignment.center,

                                children: [

                                  Icon(Icons.date_range_rounded, color: Colors.white.withOpacity(0.7), size: 12),

                                  const SizedBox(width: 4),

                                  Text(

                                    widget.appLanguage == 'en' ? 'per week' : 'per minggu',

                                    style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.7), fontSize: 10),

                                  ),

                                ],

                              ),

                              const SizedBox(height: 6),

                              Text(

                                weeklyStr,

                                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),

                              ),

                            ],

                          ),

                        ),

                        Container(width: 1, height: 32, color: Colors.white.withOpacity(0.15)),

                        Expanded(

                          child: Column(

                            children: [

                              Row(

                                mainAxisAlignment: MainAxisAlignment.center,

                                children: [

                                  Icon(Icons.calendar_today_rounded, color: Colors.white.withOpacity(0.7), size: 12),

                                  const SizedBox(width: 4),

                                  Text(

                                    widget.appLanguage == 'en' ? 'per month' : 'per bulan',

                                    style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.7), fontSize: 10),

                                  ),

                                ],

                              ),

                              const SizedBox(height: 6),

                              Text(

                                monthlyDisplayStr,

                                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),

                              ),

                            ],

                          ),

                        ),

                      ],

                    ),

                  ),

                ],

              ),

            ),

            Padding(

              padding: const EdgeInsets.all(20.0),

              child: Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  _buildDetailRowItem(

                    colors: colors,

                    label: widget.appLanguage == 'en' ? 'Remaining' : 'Sisa',

                    value: formatFullRupiah(remaining > 0 ? remaining : 0),

                    icon: Icons.payments_rounded,

                    iconBgColor: const Color(0xFFFEF7E0),

                    iconColor: const Color(0xFFF9AB00),

                  ),

                  _buildDetailRowItem(

                    colors: colors,

                    label: widget.appLanguage == 'en' ? 'Target Date' : 'Target Tanggal',

                    value: _goal.targetDate == null

                        ? (widget.appLanguage == 'en' ? 'Not set' : 'Belum diatur')

                        : '${_goal.targetDate!.day} ${_getMonthName(_goal.targetDate!.month)} ${_goal.targetDate!.year}',

                    icon: Icons.calendar_today_rounded,

                    iconBgColor: const Color(0xFFE8F0FE),

                    iconColor: const Color(0xFF1A73E8),

                  ),

                  _buildDetailRowItem(

                    colors: colors,

                    label: widget.appLanguage == 'en' ? 'Days Remaining' : 'Hari Tersisa',

                    value: _goal.targetDate == null

                        ? (widget.appLanguage == 'en' ? 'No deadline' : 'Tanpa tenggat waktu')

                        : (widget.appLanguage == 'en' ? '$daysRemaining days' : '$daysRemaining hari'),

                    icon: Icons.access_time_filled_rounded,

                    iconBgColor: const Color(0xFFE6F4EA),

                    iconColor: const Color(0xFF1E8E3E),

                  ),

                  const SizedBox(height: 24),

                  Row(

                    children: [

                      Container(

                        width: 4,

                        height: 18,

                        decoration: BoxDecoration(

                          color: colors.accent,

                          borderRadius: BorderRadius.circular(2),

                        ),

                      ),

                      const SizedBox(width: 8),

                      Text(

                        widget.appLanguage == 'en' ? 'Deposit History' : 'Riwayat Setoran',

                        style: GoogleFonts.outfit(

                          color: colors.text,

                          fontWeight: FontWeight.bold,

                          fontSize: 15,

                        ),

                      ),

                    ],

                  ),

                  const SizedBox(height: 16),

                  if (_goal.history.isEmpty)

                    Center(

                      child: Padding(

                        padding: const EdgeInsets.symmetric(vertical: 40.0),

                        child: Text(

                          widget.appLanguage == 'en' ? 'No history yet' : 'Belum ada setoran',

                          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),

                        ),

                      ),

                    )

                  else

                    ...(_goal.history.take(20).map((log) {

                      final isWithdrawal = log.amount < 0;

                      return Container(

                        margin: const EdgeInsets.only(bottom: 8),

                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),

                        decoration: BoxDecoration(

                          color: colors.card,

                          borderRadius: BorderRadius.circular(16),

                          border: Border.all(color: colors.border),

                          boxShadow: [

                            BoxShadow(

                              color: Colors.black.withOpacity(0.02),

                              blurRadius: 8,

                              offset: const Offset(0, 2),

                            ),

                          ],

                        ),

                        child: Row(

                          children: [

                            Container(

                              width: 36,

                              height: 36,

                              decoration: BoxDecoration(

                                color: isWithdrawal ? const Color(0xFFFEF7E0) : const Color(0xFFE6F4EA),

                                borderRadius: BorderRadius.circular(10),

                              ),

                              alignment: Alignment.center,

                              child: Icon(

                                isWithdrawal ? Icons.remove_rounded : Icons.add_rounded,

                                color: isWithdrawal ? const Color(0xFFF9AB00) : const Color(0xFF1E8E3E),

                                size: 18,

                              ),

                            ),

                            const SizedBox(width: 12),

                            Expanded(

                              child: Column(

                                crossAxisAlignment: CrossAxisAlignment.start,

                                children: [

                                  Text(

                                    log.note ?? (isWithdrawal 

                                        ? (widget.appLanguage == 'en' ? 'Withdrawn' : 'Ditarik')

                                        : (widget.appLanguage == 'en' ? 'Deposited' : 'Disetor')),

                                    style: GoogleFonts.outfit(

                                      color: colors.text,

                                      fontWeight: FontWeight.w600,

                                      fontSize: 13,

                                    ),

                                  ),

                                  const SizedBox(height: 2),

                                  Text(

                                    '${log.date.day} ${_getMonthName(log.date.month)} ${log.date.year}',

                                    style: GoogleFonts.outfit(

                                      color: colors.textMuted,

                                      fontSize: 11,

                                    ),

                                  ),

                                ],

                              ),

                            ),

                            Text(

                              isWithdrawal 

                                  ? '-${formatFullRupiah(log.amount.abs())}'

                                  : '+${formatFullRupiah(log.amount)}',

                              style: GoogleFonts.outfit(

                                color: isWithdrawal ? const Color(0xFFF9AB00) : const Color(0xFF1E8E3E),

                                fontWeight: FontWeight.bold,

                                fontSize: 13,

                              ),

                            ),

                          ],

                        ),

                      );

                    })),

                  const SizedBox(height: 100),

                ],

              ),

            ),

          ],

        ),

      ),

      if (_isFabMenuOpen)

        Positioned.fill(

          child: GestureDetector(

            onTap: () {

              setState(() {

                _isFabMenuOpen = false;

              });

            },

            child: Container(

              color: Colors.black.withOpacity(0.4),

            ),

          ),

        ),

    ],),

      floatingActionButton: Column(

        mainAxisSize: MainAxisSize.min,

        crossAxisAlignment: CrossAxisAlignment.end,

        children: [

          if (_isFabMenuOpen) ...[

            // Tarik Option

            Row(

              mainAxisSize: MainAxisSize.min,

              children: [

                GestureDetector(

                  onTap: () {

                    setState(() => _isFabMenuOpen = false);

                    _withdrawSavingsBalance();

                  },

                  child: Container(

                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),

                    decoration: BoxDecoration(

                      color: const Color(0xFFF9AB00),

                      borderRadius: BorderRadius.circular(10),

                      boxShadow: [

                        BoxShadow(

                          color: Colors.black.withOpacity(0.1),

                          blurRadius: 4,

                          offset: const Offset(0, 2),

                        )

                      ],

                    ),

                    child: Text(

                      widget.appLanguage == 'en' ? 'Withdraw' : 'Tarik',

                      style: GoogleFonts.outfit(

                        color: Colors.white,

                        fontWeight: FontWeight.bold,

                        fontSize: 12,

                      ),

                    ),

                  ),

                ),

                const SizedBox(width: 12),

                FloatingActionButton(

                  heroTag: 'fab_withdraw',

                  mini: true,

                  backgroundColor: const Color(0xFFF9AB00),

                  onPressed: () {

                    setState(() => _isFabMenuOpen = false);

                    _withdrawSavingsBalance();

                  },

                  child: const Icon(Icons.remove_rounded, color: Colors.white),

                ),

              ],

            ),

            const SizedBox(height: 12),

            // Tambah Option

            Row(

              mainAxisSize: MainAxisSize.min,

              children: [

                GestureDetector(

                  onTap: () {

                    setState(() => _isFabMenuOpen = false);

                    _addSavingsBalance();

                  },

                  child: Container(

                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),

                    decoration: BoxDecoration(

                      color: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),

                      borderRadius: BorderRadius.circular(10),

                      boxShadow: [

                        BoxShadow(

                          color: Colors.black.withOpacity(0.1),

                          blurRadius: 4,

                          offset: const Offset(0, 2),

                        )

                      ],

                    ),

                    child: Text(

                      widget.appLanguage == 'en' ? 'Deposit' : 'Tambah',

                      style: GoogleFonts.outfit(

                        color: Colors.white,

                        fontWeight: FontWeight.bold,

                        fontSize: 12,

                      ),

                    ),

                  ),

                ),

                const SizedBox(width: 12),

                FloatingActionButton(

                  heroTag: 'fab_deposit',

                  mini: true,

                  backgroundColor: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),

                  onPressed: () {

                    setState(() => _isFabMenuOpen = false);

                    _addSavingsBalance();

                  },

                  child: const Icon(Icons.add_rounded, color: Colors.white),

                ),

              ],

            ),

            const SizedBox(height: 12),

          ],

          // Main FAB Toggle

          FloatingActionButton(

            heroTag: 'fab_main',

            backgroundColor: widget.isDark ? const Color(0xFF334155) : const Color(0xFF1C3A70),

            onPressed: () {

              setState(() {

                _isFabMenuOpen = !_isFabMenuOpen;

              });

            },

            child: Icon(

              _isFabMenuOpen ? Icons.close_rounded : Icons.add_rounded,

              color: Colors.white,

            ),

          ),

        ],

      ),

    );



    return Container(

      color: colors.bg,

      child: Center(

        child: ClipRect(

          child: ConstrainedBox(

            constraints: const BoxConstraints(maxWidth: 480),

            child: mainWidget,

          ),

        ),

      ),

    );

  }

}



// =====================================================================

// HUTANG PIUTANG SCREEN

// =====================================================================



class HutangPiutangScreen extends StatefulWidget {

  final bool isDark;

  final String appLanguage;

  final List<Map<String, dynamic>> initialList;

  final Function(List<Map<String, dynamic>>) onListChanged;



  const HutangPiutangScreen({

    super.key,

    required this.isDark,

    required this.appLanguage,

    required this.initialList,

    required this.onListChanged,

  });



  @override

  State<HutangPiutangScreen> createState() => _HutangPiutangScreenState();

}



class _HutangPiutangScreenState extends State<HutangPiutangScreen> {

  late List<Map<String, dynamic>> _list;

  String _searchQuery = '';

  String _filterType = 'all'; // 'all', 'hutang', 'piutang'

  final TextEditingController _searchCtrl = TextEditingController();



  @override

  void initState() {

    super.initState();

    _list = List.from(widget.initialList);

    _searchCtrl.addListener(() {

      setState(() { _searchQuery = _searchCtrl.text.trim(); });

    });

  }



  @override

  void dispose() {

    _searchCtrl.dispose();

    super.dispose();

  }



  void _showAddDialog() {

    final colors = NectarTheme(widget.isDark);

    String type = 'piutang';

    final nameCtrl = TextEditingController();

    final amountCtrl = TextEditingController();

    final noteCtrl = TextEditingController();



    showDialog(

      context: context,

      builder: (ctx) {

        return StatefulBuilder(

          builder: (context, setDialogState) {

            return AlertDialog(

              backgroundColor: colors.card,

              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

              title: Text(

                widget.appLanguage == 'en' ? 'Add Debt/Receivable' : 'Catat Hutang/Piutang',

                style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w700),

              ),

              content: SingleChildScrollView(

                child: Column(

                  mainAxisSize: MainAxisSize.min,

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    Row(

                      children: [

                        Expanded(

                          child: GestureDetector(

                            onTap: () => setDialogState(() => type = 'piutang'),

                            child: Container(

                              padding: const EdgeInsets.symmetric(vertical: 10),

                              decoration: BoxDecoration(

                                color: type == 'piutang' ? colors.green : colors.bg,

                                borderRadius: BorderRadius.circular(10),

                                border: Border.all(color: type == 'piutang' ? colors.green : colors.border),

                              ),

                              alignment: Alignment.center,

                              child: Text(

                                widget.appLanguage == 'en' ? 'Receivable' : 'Piutang',

                                style: GoogleFonts.outfit(

                                  color: type == 'piutang' ? Colors.white : colors.textMuted,

                                  fontWeight: FontWeight.bold,

                                  fontSize: 12,

                                ),

                              ),

                            ),

                          ),

                        ),

                        const SizedBox(width: 8),

                        Expanded(

                          child: GestureDetector(

                            onTap: () => setDialogState(() => type = 'hutang'),

                            child: Container(

                              padding: const EdgeInsets.symmetric(vertical: 10),

                              decoration: BoxDecoration(

                                color: type == 'hutang' ? colors.red : colors.bg,

                                borderRadius: BorderRadius.circular(10),

                                border: Border.all(color: type == 'hutang' ? colors.red : colors.border),

                              ),

                              alignment: Alignment.center,

                              child: Text(

                                widget.appLanguage == 'en' ? 'Debt' : 'Hutang',

                                style: GoogleFonts.outfit(

                                  color: type == 'hutang' ? Colors.white : colors.textMuted,

                                  fontWeight: FontWeight.bold,

                                  fontSize: 12,

                                ),

                              ),

                            ),

                          ),

                        ),

                      ],

                    ),

                    const SizedBox(height: 16),

                    Text(

                      widget.appLanguage == 'en' ? 'Person Name' : 'Nama Orang',

                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),

                    ),

                    const SizedBox(height: 6),

                    TextField(

                      controller: nameCtrl,

                      style: GoogleFonts.outfit(color: colors.text),

                      decoration: InputDecoration(

                        hintText: widget.appLanguage == 'en' ? 'e.g. Budi, Siti' : 'cth. Budi, Siti',

                        hintStyle: GoogleFonts.outfit(color: colors.textMuted),

                        filled: true,

                        fillColor: colors.bg,

                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),

                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

                      ),

                    ),

                    const SizedBox(height: 12),

                    Text(

                      widget.appLanguage == 'en' ? 'Amount ($globalAppCurrency)' : 'Jumlah ($globalAppCurrency)',

                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),

                    ),

                    const SizedBox(height: 6),

                    TextField(

                      controller: amountCtrl,

                      keyboardType: TextInputType.number,

                      style: GoogleFonts.outfit(color: colors.text),

                      decoration: InputDecoration(

                        prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',

                        prefixStyle: GoogleFonts.outfit(color: colors.textSub),

                        filled: true,

                        fillColor: colors.bg,

                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),

                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

                      ),

                    ),

                    const SizedBox(height: 12),

                    Text(

                      widget.appLanguage == 'en' ? 'Note' : 'Keterangan',

                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),

                    ),

                    const SizedBox(height: 6),

                    TextField(

                      controller: noteCtrl,

                      style: GoogleFonts.outfit(color: colors.text),

                      maxLines: 2,

                      decoration: InputDecoration(

                        hintText: widget.appLanguage == 'en' ? 'e.g. for rent, birthday' : 'cth. untuk bayar kos, ulang tahun',

                        hintStyle: GoogleFonts.outfit(color: colors.textMuted),

                        filled: true,

                        fillColor: colors.bg,

                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),

                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

                      ),

                    ),

                  ],

                ),

              ),

              actions: [

                TextButton(

                  onPressed: () => Navigator.pop(ctx),

                  child: Text(

                    widget.appLanguage == 'en' ? 'Cancel' : 'Batal',

                    style: GoogleFonts.outfit(color: colors.textMuted),

                  ),

                ),

                ElevatedButton(

                  style: ElevatedButton.styleFrom(

                    backgroundColor: type == 'piutang' ? colors.green : colors.red,

                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),

                    elevation: 0,

                  ),

                  onPressed: () {

                    final name = nameCtrl.text.trim();

                    final amt = double.tryParse(amountCtrl.text.trim());

                    if (name.isEmpty || amt == null || amt <= 0) {

                      ScaffoldMessenger.of(context).showSnackBar(

                        SnackBar(content: Text(widget.appLanguage == 'en' ? 'Please fill all fields correctly' : 'Harap isi semua kolom dengan benar')),

                      );

                      return;

                    }

                    final newItem = {

                      'id': 'hp-${DateTime.now().millisecondsSinceEpoch}',

                      'friend': name,

                      'amount': amt,

                      'type': type,

                      'note': noteCtrl.text.trim(),

                      'date': DateTime.now().toIso8601String(),

                      'lunas': false,

                    };

                    setState(() { _list.add(newItem); });

                    widget.onListChanged(_list);

                    Navigator.pop(ctx);

                    ScaffoldMessenger.of(context).showSnackBar(

                      SnackBar(

                        content: Text(widget.appLanguage == 'en' ? 'Record added' : 'Catatan berhasil ditambahkan'),

                        backgroundColor: type == 'piutang' ? colors.green : colors.red,

                      ),

                    );

                  },

                  child: Text(

                    widget.appLanguage == 'en' ? 'Save' : 'Simpan',

                    style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),

                  ),

                ),

              ],

            );

          },

        );

      },

    );

  }



  void _markLunas(Map<String, dynamic> item) {

    setState(() {

      item['lunas'] = !(item['lunas'] as bool? ?? false);

    });

    widget.onListChanged(_list);

  }



  void _deleteItem(Map<String, dynamic> item) {

    setState(() { _list.removeWhere((e) => e['id'] == item['id']); });

    widget.onListChanged(_list);

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(widget.isDark);



    // Filter and search

    final filtered = _list.where((item) {

      final friend = (item['friend'] as String? ?? '').toLowerCase();

      final note = (item['note'] as String? ?? '').toLowerCase();

      final matchSearch = _searchQuery.isEmpty || friend.contains(_searchQuery.toLowerCase()) || note.contains(_searchQuery.toLowerCase());

      final matchFilter = _filterType == 'all' || item['type'] == _filterType;

      return matchSearch && matchFilter;

    }).toList();



    final totalPiutang = _list.where((e) => e['type'] == 'piutang' && !(e['lunas'] as bool? ?? false))

        .fold(0.0, (sum, e) => sum + (e['amount'] as num).toDouble());

    final totalHutang = _list.where((e) => e['type'] == 'hutang' && !(e['lunas'] as bool? ?? false))

        .fold(0.0, (sum, e) => sum + (e['amount'] as num).toDouble());



    final mainWidget = Scaffold(

      backgroundColor: colors.bg,

      appBar: PreferredSize(

        preferredSize: const Size.fromHeight(60),

        child: SafeArea(

          child: Container(

            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),

            color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFF1A3B8B),

            child: Row(

              children: [

                IconButton(

                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),

                  onPressed: () => Navigator.pop(context),

                ),

                const SizedBox(width: 4),

                Text(

                  widget.appLanguage == 'en' ? 'Debt & Receivable' : 'Hutang Piutang',

                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),

                ),

              ],

            ),

          ),

        ),

      ),

      body: Column(

        children: [

          // Summary cards

          Padding(

            padding: const EdgeInsets.all(16),

            child: Row(

              children: [

                Expanded(

                  child: Container(

                    padding: const EdgeInsets.all(16),

                    decoration: BoxDecoration(

                      color: colors.green.withOpacity(widget.isDark ? 0.15 : 0.08),

                      borderRadius: BorderRadius.circular(16),

                      border: Border.all(color: colors.green.withOpacity(0.3)),

                    ),

                    child: Column(

                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [

                        Row(

                          children: [

                            Icon(Icons.arrow_downward_rounded, color: colors.green, size: 16),

                            const SizedBox(width: 4),

                            Text(

                              widget.appLanguage == 'en' ? 'Receivable' : 'Piutang',

                              style: GoogleFonts.outfit(color: colors.green, fontWeight: FontWeight.w600, fontSize: 12),

                            ),

                          ],

                        ),

                        const SizedBox(height: 6),

                        Text(

                          formatFullRupiah(totalPiutang),

                          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 14),

                        ),

                        Text(

                          widget.appLanguage == 'en' ? 'Money owed to you' : 'Orang berhutang ke kamu',

                          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 10),

                        ),

                      ],

                    ),

                  ),

                ),

                const SizedBox(width: 12),

                Expanded(

                  child: Container(

                    padding: const EdgeInsets.all(16),

                    decoration: BoxDecoration(

                      color: colors.red.withOpacity(widget.isDark ? 0.15 : 0.08),

                      borderRadius: BorderRadius.circular(16),

                      border: Border.all(color: colors.red.withOpacity(0.3)),

                    ),

                    child: Column(

                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [

                        Row(

                          children: [

                            Icon(Icons.arrow_upward_rounded, color: colors.red, size: 16),

                            const SizedBox(width: 4),

                            Text(

                              widget.appLanguage == 'en' ? 'Debt' : 'Hutang',

                              style: GoogleFonts.outfit(color: colors.red, fontWeight: FontWeight.w600, fontSize: 12),

                            ),

                          ],

                        ),

                        const SizedBox(height: 6),

                        Text(

                          formatFullRupiah(totalHutang),

                          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 14),

                        ),

                        Text(

                          widget.appLanguage == 'en' ? 'You owe others' : 'Kamu berhutang ke orang',

                          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 10),

                        ),

                      ],

                    ),

                  ),

                ),

              ],

            ),

          ),

          // Search bar

          Padding(

            padding: const EdgeInsets.symmetric(horizontal: 16),

            child: TextField(

              controller: _searchCtrl,

              style: GoogleFonts.outfit(color: colors.text),

              decoration: InputDecoration(

                hintText: widget.appLanguage == 'en' ? 'Search by name or note...' : 'Cari nama atau keterangan...',

                hintStyle: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),

                prefixIcon: Icon(Icons.search_rounded, color: colors.textMuted, size: 20),

                filled: true,

                fillColor: colors.card,

                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),

                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),

              ),

            ),

          ),

          const SizedBox(height: 10),

          // Filter chips

          Padding(

            padding: const EdgeInsets.symmetric(horizontal: 16),

            child: Row(

              children: [

                _buildFilterChip(colors, 'all', widget.appLanguage == 'en' ? 'All' : 'Semua'),

                const SizedBox(width: 8),

                _buildFilterChip(colors, 'piutang', widget.appLanguage == 'en' ? 'Receivable' : 'Piutang'),

                const SizedBox(width: 8),

                _buildFilterChip(colors, 'hutang', widget.appLanguage == 'en' ? 'Debt' : 'Hutang'),

              ],

            ),

          ),

          const SizedBox(height: 10),

          // List

          Expanded(

            child: filtered.isEmpty

                ? Center(

                    child: Column(

                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [

                        Icon(Icons.people_alt_rounded, color: colors.textMuted, size: 56),

                        const SizedBox(height: 12),

                        Text(

                          widget.appLanguage == 'en' ? 'No records found' : 'Tidak ada catatan',

                          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 14),

                        ),

                      ],

                    ),

                  )

                : ListView.builder(

                    padding: const EdgeInsets.symmetric(horizontal: 16),

                    itemCount: filtered.length,

                    itemBuilder: (context, index) {

                      return _buildItemCard(filtered[index], colors);

                    },

                  ),

          ),

        ],

      ),

      floatingActionButton: FloatingActionButton(

        backgroundColor: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),

        elevation: 6,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

        onPressed: _showAddDialog,

        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),

      ),

    );



    return Container(

      color: colors.bg,

      child: Center(

        child: ClipRect(

          child: ConstrainedBox(

            constraints: const BoxConstraints(maxWidth: 480),

            child: mainWidget,

          ),

        ),

      ),

    );

  }



  Widget _buildFilterChip(NectarTheme colors, String type, String label) {

    final isSelected = _filterType == type;

    return GestureDetector(

      onTap: () => setState(() => _filterType = type),

      child: Container(

        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),

        decoration: BoxDecoration(

          color: isSelected ? colors.accent : Colors.transparent,

          borderRadius: BorderRadius.circular(20),

          border: Border.all(color: isSelected ? colors.accent : colors.border),

        ),

        child: Text(

          label,

          style: GoogleFonts.outfit(

            color: isSelected ? Colors.white : colors.textSub,

            fontWeight: FontWeight.bold,

            fontSize: 12,

          ),

        ),

      ),

    );

  }



  Widget _buildItemCard(Map<String, dynamic> item, NectarTheme colors) {

    final isPiutang = item['type'] == 'piutang';

    final isLunas = item['lunas'] as bool? ?? false;

    final accentColor = isPiutang ? colors.green : colors.red;



    return Container(

      margin: const EdgeInsets.only(bottom: 8),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(

        color: colors.card,

        borderRadius: BorderRadius.circular(14),

        border: Border.all(

          color: isLunas ? colors.border.withOpacity(0.3) : accentColor.withOpacity(0.3),

        ),

      ),

      child: Row(

        children: [

          Container(

            width: 44,

            height: 44,

            decoration: BoxDecoration(

              color: isLunas ? colors.bg : accentColor.withOpacity(0.15),

              borderRadius: BorderRadius.circular(12),

            ),

            alignment: Alignment.center,

            child: isLunas

                ? Icon(Icons.check_circle_rounded, color: colors.textMuted, size: 22)

                : Icon(

                    isPiutang ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,

                    color: accentColor,

                    size: 22,

                  ),

          ),

          const SizedBox(width: 12),

          Expanded(

            child: Column(

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                Row(

                  children: [

                    Text(

                      item['friend'] as String? ?? '',

                      style: GoogleFonts.outfit(

                        color: isLunas ? colors.textMuted : colors.text,

                        fontWeight: FontWeight.bold,

                        fontSize: 14,

                        decoration: isLunas ? TextDecoration.lineThrough : null,

                      ),

                    ),

                    const SizedBox(width: 8),

                    Container(

                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),

                      decoration: BoxDecoration(

                        color: isLunas ? colors.bg : accentColor.withOpacity(0.1),

                        borderRadius: BorderRadius.circular(6),

                      ),

                      child: Text(

                        isLunas

                            ? (widget.appLanguage == 'en' ? 'Settled' : 'Lunas')

                            : (isPiutang

                                ? (widget.appLanguage == 'en' ? 'Receivable' : 'Piutang')

                                : (widget.appLanguage == 'en' ? 'Debt' : 'Hutang')),

                        style: GoogleFonts.outfit(

                          color: isLunas ? colors.textMuted : accentColor,

                          fontSize: 10,

                          fontWeight: FontWeight.bold,

                        ),

                      ),

                    ),

                  ],

                ),

                if (item['note'] != null && (item['note'] as String).isNotEmpty) ...[

                  const SizedBox(height: 2),

                  Text(

                    item['note'] as String,

                    style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),

                    maxLines: 1,

                    overflow: TextOverflow.ellipsis,

                  ),

                ],

                const SizedBox(height: 2),

                Text(

                  formatFullRupiah((item['amount'] as num).toDouble()),

                  style: GoogleFonts.outfit(

                    color: isLunas ? colors.textMuted : accentColor,

                    fontWeight: FontWeight.bold,

                    fontSize: 13,

                    decoration: isLunas ? TextDecoration.lineThrough : null,

                  ),

                ),

              ],

            ),

          ),

          PopupMenuButton<String>(

            icon: Icon(Icons.more_vert_rounded, color: colors.textMuted, size: 20),

            color: colors.card,

            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

            onSelected: (val) {

              if (val == 'lunas') _markLunas(item);

              if (val == 'delete') _deleteItem(item);

            },

            itemBuilder: (ctx) => [

              PopupMenuItem(

                value: 'lunas',

                child: Row(children: [

                  Icon(

                    isLunas ? Icons.remove_circle_outline_rounded : Icons.check_circle_outline_rounded,

                    color: isLunas ? colors.red : colors.green,

                    size: 18,

                  ),

                  const SizedBox(width: 8),

                  Text(

                    isLunas

                        ? (widget.appLanguage == 'en' ? 'Mark Unpaid' : 'Batal Lunas')

                        : (widget.appLanguage == 'en' ? 'Mark Settled' : 'Tandai Lunas'),

                    style: GoogleFonts.outfit(color: colors.text, fontSize: 13),

                  ),

                ]),

              ),

              PopupMenuItem(

                value: 'delete',

                child: Row(children: [

                  Icon(Icons.delete_rounded, color: colors.red, size: 18),

                  const SizedBox(width: 8),

                  Text(

                    widget.appLanguage == 'en' ? 'Delete' : 'Hapus',

                    style: GoogleFonts.outfit(color: colors.red, fontSize: 13),

                  ),

                ]),

              ),

            ],

          ),

        ],

      ),

    );

  }

}



class TambahTransaksiScreen extends StatefulWidget {

  final List<FinAccount> userAccounts;

  final List<Map<String, dynamic>> userCategories;

  final bool isDark;

  final String appLanguage;

  final String initialType;

  final String? activeAccountId;

  final Function(Transaction) onSave;

  final Transaction? initialTransaction; // if set, we are in EDIT mode



  const TambahTransaksiScreen({

    super.key,

    required this.userAccounts,

    required this.userCategories,

    required this.isDark,

    required this.appLanguage,

    required this.initialType,

    this.activeAccountId,

    required this.onSave,

    this.initialTransaction,

  });



  @override

  State<TambahTransaksiScreen> createState() => _TambahTransaksiScreenState();

}



class _TambahTransaksiScreenState extends State<TambahTransaksiScreen> {

  late String _type;

  late double _amount;

  final TextEditingController _amountCtrl = TextEditingController(text: '0');

  final TextEditingController _descriptionCtrl = TextEditingController();

  late String _category;

  late String _accountId;

  late String _transferToAccountId;

  late DateTime _selectedDateTime;

  late bool _excludeFromReports;



  String? _attachedImageBase64;

  String? _attachedImageMime;

  // ignore: unused_field
  XFile? _attachedImage; // lifecycle pair for _attachedImageBase64/_attachedImageMime



  @override

  void initState() {

    super.initState();

    _type = widget.initialType;

    _amount = 0;



    // ── EDIT MODE: pre-fill all fields from the existing transaction
    if (widget.initialTransaction != null) {
      final tx = widget.initialTransaction!;
      _type = tx.type;
      _amount = tx.amount;
      _amountCtrl.text = tx.amount == tx.amount.truncateToDouble()
          ? tx.amount.toInt().toString()
          : tx.amount.toString();
      _descriptionCtrl.text = tx.description;
      _category = tx.category;
      _accountId = tx.accountId ?? (widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : 'bank');
      _transferToAccountId = tx.transferToAccountId ?? 'ewallet';
      _excludeFromReports = tx.excludeFromReports;
      // parse date from tx.date string
      try {
        _selectedDateTime = DateTime.parse(tx.date);
      } catch (_) {
        _selectedDateTime = DateTime.now();
      }
      return; // skip normal init below
    }

    final initialCats = _getFilteredCats(_type);

    _category = initialCats.isNotEmpty ? (initialCats[0]['key'] as String) : 'Food';

    if (_type == 'transfer') {

      _category = 'Transfer';

    }



    if (widget.activeAccountId != null && widget.activeAccountId != 'all') {

      _accountId = widget.activeAccountId!;

    } else {

      _accountId = widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : 'bank';

    }



    if (widget.userAccounts.length > 1) {

      final otherAcc = widget.userAccounts.firstWhere((a) => a.id != _accountId, orElse: () => widget.userAccounts.first);

      _transferToAccountId = otherAcc.id;

    } else {

      _transferToAccountId = 'ewallet';

    }



    _selectedDateTime = DateTime.now();

    _excludeFromReports = false;

  }



  List<Map<String, dynamic>> _getFilteredCats(String currentType) {

    if (currentType == 'transfer') {

      return widget.userCategories.where((c) => c['key'] == 'Transfer').toList();

    }

    return widget.userCategories.where((c) {

      final cType = c['type'] as String;

      if (currentType == 'expense') {

        return cType == 'expense' || cType == 'both';

      } else {

        return cType == 'income' || cType == 'both';

      }

    }).toList();

  }



  Widget _buildTransferFlow(NectarTheme colors, bool isEn) {

    final fromAcc = widget.userAccounts.firstWhere(

      (a) => a.id == _accountId,

      orElse: () => FinAccount(id: 'temp', name: 'Unknown', balance: 0, emoji: '💳'),

    );

    final toAcc = widget.userAccounts.firstWhere(

      (a) => a.id == _transferToAccountId,

      orElse: () => FinAccount(id: 'temp', name: 'Unknown', balance: 0, emoji: '💳'),

    );



    return Column(

      crossAxisAlignment: CrossAxisAlignment.start,

      children: [

        Text(

          isEn ? 'TRANSFER FLOW' : 'ALUR TRANSFER',

          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),

        ),

        const SizedBox(height: 8),

        Stack(

          alignment: Alignment.center,

          children: [

            Column(

              children: [

                _buildTransferAccountItemCard(colors, isEn, isSource: true, account: fromAcc),

                const SizedBox(height: 12),

                _buildTransferAccountItemCard(colors, isEn, isSource: false, account: toAcc),

              ],

            ),

            GestureDetector(

              onTap: () {

                setState(() {

                  final temp = _accountId;

                  _accountId = _transferToAccountId;

                  _transferToAccountId = temp;

                });

              },

              child: Container(

                padding: const EdgeInsets.all(10),

                decoration: BoxDecoration(

                  color: colors.accent,

                  shape: BoxShape.circle,

                  border: Border.all(color: colors.bg, width: 3),

                  boxShadow: [

                    BoxShadow(

                      color: Colors.black.withOpacity(0.15),

                      blurRadius: 6,

                      offset: const Offset(0, 3),

                    )

                  ],

                ),

                child: const Icon(

                  Icons.swap_vert_rounded,

                  color: Colors.white,

                  size: 20,

                ),

              ),

            ),

          ],

        ),

        const SizedBox(height: 16),

        Text(

          isEn ? 'DATE & TIME' : 'TANGGAL & WAKTU',

          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),

        ),

        const SizedBox(height: 8),

        Container(

          decoration: BoxDecoration(

            color: colors.card,

            borderRadius: BorderRadius.circular(16),

            border: Border.all(color: colors.border),

          ),

          child: _buildTanggalWaktuRow(colors),

        ),

      ],

    );

  }



  Widget _buildTransferAccountItemCard(NectarTheme colors, bool isEn, {required bool isSource, required FinAccount account}) {

    return Container(

      decoration: BoxDecoration(

        color: colors.card,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: colors.border),

      ),

      child: Material(

        color: Colors.transparent,

        child: InkWell(

          borderRadius: BorderRadius.circular(16),

          onTap: () => _showAccountPicker(colors, isSource: isSource),

          child: Padding(

            padding: const EdgeInsets.all(16),

            child: Row(

              children: [

                Container(

                  width: 44,

                  height: 44,

                  decoration: BoxDecoration(

                    color: colors.isDark ? Colors.white.withOpacity(0.06) : colors.accent.withOpacity(0.06),

                    borderRadius: BorderRadius.circular(12),

                  ),

                  alignment: Alignment.center,

                  child: _buildAccountIconHelper(account, colors: colors, size: 20),

                ),

                const SizedBox(width: 16),

                Expanded(

                  child: Column(

                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [

                      Text(

                        isSource

                            ? (isEn ? 'From Account' : 'Dari Akun')

                            : (isEn ? 'To Account' : 'Ke Akun'),

                        style: GoogleFonts.outfit(

                          color: colors.textSub,

                          fontSize: 10,

                          fontWeight: FontWeight.w500,

                        ),

                      ),

                      const SizedBox(height: 4),

                      Row(

                        crossAxisAlignment: CrossAxisAlignment.center,

                        children: [

                          Flexible(

                            child: Text(

                              account.name,

                              maxLines: 1,

                              overflow: TextOverflow.ellipsis,

                              style: GoogleFonts.outfit(

                                color: colors.text,

                                fontWeight: FontWeight.bold,

                                fontSize: 13,

                              ),

                            ),

                          ),

                          const SizedBox(width: 8),

                          Text(

                            '•  ${formatFullRupiah(account.balance)}',

                            style: GoogleFonts.outfit(

                              color: colors.textSub,

                              fontSize: 11,

                            ),

                          ),

                        ],

                      ),

                    ],

                  ),

                ),

                const SizedBox(width: 8),

                Icon(

                  Icons.keyboard_arrow_down_rounded,

                  color: colors.textSub,

                  size: 18,

                ),

              ],

            ),

          ),

        ),

      ),

    );

  }



  void _changeType(String newType) {

    setState(() {

      _type = newType;

      final cats = _getFilteredCats(newType);

      if (newType == 'transfer') {

        _category = 'Transfer';

      } else {

        final isValid = cats.any((c) => c['key'] == _category);

        if (!isValid) {

          _category = cats.isNotEmpty ? (cats[0]['key'] as String) : 'Food';

        }

      }

    });

  }



  @override

  Widget build(BuildContext context) {

    final colors = NectarTheme(widget.isDark);

    final isEn = widget.appLanguage == 'en';



    Color typeColor;

    if (_type == 'income') {

      typeColor = colors.green;

    } else if (_type == 'expense') {

      typeColor = colors.red;

    } else {

      typeColor = Colors.blue;

    }



    final tabItems = [

      {'type': 'expense', 'label': isEn ? 'Expense' : 'Pengeluaran', 'icon': Icons.arrow_drop_up_rounded},

      {'type': 'income', 'label': isEn ? 'Income' : 'Pemasukan', 'icon': Icons.arrow_circle_down_rounded},

      {'type': 'transfer', 'label': isEn ? 'Transfer' : 'Transfer', 'icon': Icons.upload_rounded},

    ];



    return Scaffold(

      backgroundColor: colors.bg,

      appBar: AppBar(

        backgroundColor: colors.bg,

        elevation: 0,

        leading: IconButton(

          icon: Icon(Icons.arrow_back_rounded, color: colors.text),

          onPressed: () => Navigator.pop(context),

        ),

        title: Text(

          widget.initialTransaction != null
              ? (isEn ? 'Edit Transaction' : 'Edit Transaksi')
              : (isEn ? 'Add Transaction' : 'Tambah Transaksi'),

          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 18),

        ),

      ),

      body: SingleChildScrollView(

        padding: const EdgeInsets.all(20),

        child: Column(

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            // Segmented tabs

            Container(

              padding: const EdgeInsets.all(4),

              decoration: BoxDecoration(

                color: colors.card,

                borderRadius: BorderRadius.circular(16),

                border: Border.all(color: colors.border),

              ),

              child: Row(

                children: tabItems.map((item) {

                  return _buildTabItem(colors, item);

                }).toList(),

              ),

            ),

            const SizedBox(height: 16),



            Container(

              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(

                color: colors.card,

                borderRadius: BorderRadius.circular(16),

                border: Border.all(color: colors.border),

              ),

              child: Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  Text(

                    _type == 'transfer'

                        ? (isEn ? 'Transfer Amount' : 'Jumlah Transfer')

                        : (isEn ? 'Amount' : 'Jumlah'),

                    style: GoogleFonts.outfit(

                      color: colors.textSub,

                      fontSize: 11,

                      fontWeight: FontWeight.w500,

                    ),

                  ),

                  const SizedBox(height: 8),

                  Row(

                    crossAxisAlignment: CrossAxisAlignment.center,

                    children: [

                      Text(

                        globalAppCurrency == 'USD' ? '\$' : 'Rp',

                        style: GoogleFonts.outfit(

                          color: colors.text,

                          fontSize: 28,

                          fontWeight: FontWeight.w700,

                        ),

                      ),

                      const SizedBox(width: 8),

                      Expanded(

                        child: TextField(

                          controller: _amountCtrl,

                          keyboardType: const TextInputType.numberWithOptions(decimal: false),

                          inputFormatters: [

                            FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),

                            CurrencyInputFormatter(currency: globalAppCurrency),

                          ],

                          textAlign: TextAlign.right,

                          style: GoogleFonts.outfit(

                            color: colors.text,

                            fontSize: 36,

                            fontWeight: FontWeight.w700,

                          ),

                          decoration: InputDecoration(

                            border: InputBorder.none,

                            hintText: '0',

                            hintStyle: GoogleFonts.outfit(

                              color: colors.textSub.withOpacity(0.4),

                              fontSize: 36,

                              fontWeight: FontWeight.w700,

                            ),

                            isDense: true,

                            contentPadding: EdgeInsets.zero,

                          ),

                          onChanged: (val) {

                            setState(() {

                              final clean = val.replaceAll(RegExp(r'[^\d]'), '');

                              _amount = double.tryParse(clean) ?? 0;

                            });

                          },

                        ),

                      ),

                      if (_type != 'transfer') ...[

                        const SizedBox(width: 12),

                        GestureDetector(

                          onTap: () => _showCalculatorSheet(colors),

                          child: Container(

                            padding: const EdgeInsets.all(10),

                            decoration: BoxDecoration(

                              color: colors.isDark ? Colors.white.withOpacity(0.08) : colors.accent.withValues(alpha: 0.1),

                              borderRadius: BorderRadius.circular(12),

                            ),

                            child: Icon(

                              Icons.calculate_rounded,

                              color: colors.accent,

                              size: 24,

                            ),

                          ),

                        ),

                      ],

                    ],

                  ),

                ],

              ),

            ),

            const SizedBox(height: 16),



            if (_type == 'transfer') ...[

              _buildTransferFlow(colors, isEn),

            ] else ...[

              // DETAIL TRANSAKSI

              Text(

                isEn ? 'TRANSACTION DETAILS' : 'DETAIL TRANSAKSI',

                style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),

              ),

              const SizedBox(height: 8),

              Container(

                decoration: BoxDecoration(

                  color: colors.card,

                  borderRadius: BorderRadius.circular(16),

                  border: Border.all(color: colors.border),

                ),

                child: AnimatedSize(

                  duration: const Duration(milliseconds: 250),

                  curve: Curves.easeInOut,

                  alignment: Alignment.topCenter,

                  child: Column(

                    children: [

                      _buildTitleTextField(colors),

                      const Divider(height: 1),

                      _buildKategoriRow(colors),

                      const Divider(height: 1),

                      _buildAkunRow(colors, isSource: true),

                      const Divider(height: 1),

                      _buildTanggalWaktuRow(colors),

                    ],

                  ),

                ),

              ),

            ],

            const SizedBox(height: 16),



            if (_type != 'transfer') ...[

              // PENGATURAN

              Text(

                isEn ? 'SETTINGS' : 'PENGATURAN',

                style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),

              ),

              const SizedBox(height: 8),

              Container(

                padding: const EdgeInsets.symmetric(vertical: 8),

                decoration: BoxDecoration(

                  color: colors.card,

                  borderRadius: BorderRadius.circular(16),

                  border: Border.all(color: colors.border),

                ),

                child: Column(

                  children: [

                    SwitchListTile(

                      value: _excludeFromReports,

                      onChanged: (val) {

                        setState(() {

                          _excludeFromReports = val;

                        });

                      },

                      activeColor: colors.accent,

                      title: Text(

                        isEn ? 'Do not include in reports' : 'Jangan masukkan ke laporan',

                        style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600, fontSize: 13),

                      ),

                      subtitle: Text(

                        isEn

                            ? 'This transaction won\'t appear in reports, budgets, and exports'

                            : 'Transaksi ini tidak akan muncul di laporan, anggaran, dan ekspor',

                        style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),

                      ),

                    ),

                    const Divider(height: 1),

                    _buildPhotoAttachmentTile(colors),

                  ],

                ),

              ),

              const SizedBox(height: 24),

            ] else ...[

              const SizedBox(height: 16),

            ],



            // Confirm button

            SizedBox(

              width: double.infinity,

              height: 52,

              child: ElevatedButton(

                style: ElevatedButton.styleFrom(

                  backgroundColor: typeColor,

                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),

                  elevation: 0,

                ),

                onPressed: () {

                  if (_amount <= 0) {

                    ScaffoldMessenger.of(context).showSnackBar(

                      SnackBar(

                        content: Text(isEn ? 'Please enter a valid amount' : 'Harap masukkan jumlah saldo yang valid'),

                      ),

                    );

                    return;

                  }



                  if (_type != 'transfer' && _descriptionCtrl.text.trim().isEmpty) {

                    ScaffoldMessenger.of(context).showSnackBar(

                      SnackBar(

                        content: Text(isEn ? 'Please enter a transaction title' : 'Harap masukkan judul transaksi'),

                      ),

                    );

                    return;

                  }



                  final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDateTime);

                  // In edit mode, keep original ID so _updateTransaction can find it
                  final txId = widget.initialTransaction?.id ?? 'tx-fab-${DateTime.now().millisecondsSinceEpoch}';

                  // Preserve existing receipt URL if no new image attached
                  final receiptUrl = _attachedImageBase64 != null
                      ? 'data:$_attachedImageMime;base64,$_attachedImageBase64'
                      : widget.initialTransaction?.receiptUrl;

                  // Preserve existing slangComment in edit mode
                  final slangComment = widget.initialTransaction != null
                      ? widget.initialTransaction!.slangComment
                      : 'Added via screen';

                  final tx = Transaction(

                    id: txId,

                    date: dateStr,

                    category: _category,

                    amount: _amount,

                    description: _type == 'transfer' ? 'Transfer' : _descriptionCtrl.text.trim(),

                    type: _type,

                    accountId: _accountId,

                    transferToAccountId: _type == 'transfer' ? _transferToAccountId : null,

                    excludeFromReports: _excludeFromReports,

                    receiptUrl: receiptUrl,

                    slangComment: slangComment,

                    time: DateFormat('HH:mm').format(_selectedDateTime),

                  );



                  widget.onSave(tx);

                  Navigator.pop(context);

                },

                child: Row(

                  mainAxisAlignment: MainAxisAlignment.center,

                  children: [

                    if (_type == 'transfer') ...[

                      const Icon(Icons.send_rounded, size: 18, color: Colors.white),

                      const SizedBox(width: 8),

                    ],

                    Text(

                      _type == 'transfer'

                          ? (isEn ? 'Save Transfer' : 'Simpan Transfer')

                          : (isEn ? 'Save Transaction' : 'Simpan Transaksi'),

                      style: GoogleFonts.outfit(

                        fontWeight: FontWeight.w700,

                        fontSize: 16,

                        color: Colors.white,

                      ),

                    ),

                  ],

                ),

              ),

            ),

          ],

        ),

      ),

    );

  }



  Widget _buildTabItem(NectarTheme colors, Map<String, dynamic> item) {

    final isSelected = _type == item['type'];

    Color activeColor;

    if (item['type'] == 'income') {

      activeColor = colors.green;

    } else if (item['type'] == 'expense') {

      activeColor = colors.red;

    } else {

      activeColor = Colors.blue;

    }

    return Expanded(

      child: GestureDetector(

        onTap: () => _changeType(item['type'] as String),

        child: AnimatedContainer(

          duration: const Duration(milliseconds: 200),

          padding: const EdgeInsets.symmetric(vertical: 12),

          decoration: BoxDecoration(

            color: isSelected ? activeColor : Colors.transparent,

            borderRadius: BorderRadius.circular(12),

          ),

          alignment: Alignment.center,

          child: Row(

            mainAxisAlignment: MainAxisAlignment.center,

            children: [

              Icon(

                item['icon'] as IconData,

                color: isSelected ? Colors.white : colors.textSub,

                size: 16,

              ),

              const SizedBox(width: 6),

              Text(

                item['label'] as String,

                style: GoogleFonts.outfit(

                  color: isSelected ? Colors.white : colors.textSub,

                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.bold,

                  fontSize: 13,

                ),

              ),

            ],

          ),

        ),

      ),

    );

  }



  Widget _buildTitleTextField(NectarTheme colors) {

    return Padding(

      padding: const EdgeInsets.all(16),

      child: Row(

        children: [

          Icon(Icons.notes_rounded, color: colors.accent, size: 20),

          const SizedBox(width: 16),

          Expanded(

            child: TextField(

              controller: _descriptionCtrl,

              style: GoogleFonts.outfit(

                color: colors.text,

                fontWeight: FontWeight.bold,

                fontSize: 13,

              ),

              decoration: InputDecoration(

                hintText: widget.appLanguage == 'en' ? 'Description (e.g. Lunch)' : 'Judul (Contoh: Makan siang)',

                hintStyle: GoogleFonts.outfit(

                  color: colors.textSub.withOpacity(0.5),

                  fontWeight: FontWeight.bold,

                  fontSize: 13,

                ),

                border: InputBorder.none,

                isDense: true,

                contentPadding: EdgeInsets.zero,

              ),

            ),

          ),

        ],

      ),

    );

  }



  Widget _buildKategoriRow(NectarTheme colors) {

    final catMap = widget.userCategories.firstWhere(

      (c) => c['key'].toString().toLowerCase() == _category.toLowerCase() ||

             c['name'].toString().toLowerCase() == _category.toLowerCase(),

      orElse: () => {'name': _category, 'emoji': '📂'},

    );

    final emoji = catMap['emoji'] as String? ?? '📂';

    final name = catMap['name'] as String? ?? _category;



    return Padding(

      padding: const EdgeInsets.all(16),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          GestureDetector(

            onTap: () => _showCategoryPicker(colors),

            child: Row(

              children: [

                Icon(Icons.grid_view_rounded, color: colors.accent, size: 20),

                const SizedBox(width: 16),

                Column(

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    Text(

                      widget.appLanguage == 'en' ? 'Category' : 'Kategori',

                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11, fontWeight: FontWeight.w500),

                    ),

                    const SizedBox(height: 2),

                    Text(

                      '$emoji $name',

                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 13),

                    ),

                  ],

                ),

                const Spacer(),

                Container(

                  padding: const EdgeInsets.all(4),

                  decoration: BoxDecoration(

                    color: colors.isDark ? Colors.white.withOpacity(0.08) : colors.textSub.withOpacity(0.08),

                    shape: BoxShape.circle,

                  ),

                  child: Icon(

                    Icons.arrow_downward_rounded,

                    size: 12,

                    color: colors.textSub,

                  ),

                ),

              ],

            ),

          ),

          const SizedBox(height: 8),

          Padding(

            padding: const EdgeInsets.only(left: 36),

            child: GestureDetector(

              onTap: () => _showTambahKategoriDialog(colors),

              child: Text(

                widget.appLanguage == 'en' ? 'Can\'t find category? Add new' : 'Tidak menemukan kategori? Tambah baru',

                style: GoogleFonts.outfit(color: Colors.blue, fontSize: 11, fontWeight: FontWeight.w500),

              ),

            ),

          ),

        ],

      ),

    );

  }



  void _showCategoryPicker(NectarTheme colors) {

    final cats = _getFilteredCats(_type);

    showModalBottomSheet(

      context: context,

      backgroundColor: Colors.transparent,

      builder: (ctx) {

        return Container(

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

                widget.appLanguage == 'en' ? 'Select Category' : 'Pilih Kategori',

                style: GoogleFonts.outfit(color: colors.text, fontSize: 18, fontWeight: FontWeight.bold),

              ),

              const SizedBox(height: 16),

              Flexible(

                child: ListView.builder(

                  shrinkWrap: true,

                  itemCount: cats.length,

                  itemBuilder: (context, index) {

                    final c = cats[index];

                    final key = c['key'] as String;

                    final name = c['name'] as String;

                    final emoji = c['emoji'] as String? ?? '📂';

                    final isSelected = _category.toLowerCase() == key.toLowerCase();



                    return ListTile(

                      leading: Text(emoji, style: const TextStyle(fontSize: 20)),

                      title: Text(

                        name,

                        style: GoogleFonts.outfit(

                          color: isSelected ? colors.accent : colors.text,

                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,

                        ),

                      ),

                      trailing: isSelected ? Icon(Icons.check_circle_rounded, color: colors.accent) : null,

                      onTap: () {

                        setState(() {

                          _category = key;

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



  void _showTambahKategoriDialog(NectarTheme colors) async {

    final result = await showDialog<Map<String, dynamic>>(

      context: context,

      builder: (ctx) => TambahKategoriDialog(

        isDark: widget.isDark,

        appLanguage: widget.appLanguage,

      ),

    );

    if (result != null) {

      setState(() {

        widget.userCategories.add(result);

        _category = result['key'] as String;

      });

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('finpal_user_categories', jsonEncode(widget.userCategories));

      globalUserCategories = widget.userCategories;

    }

  }



  Widget _buildAkunRow(NectarTheme colors, {required bool isSource}) {

    final accountId = isSource ? _accountId : _transferToAccountId;

    final account = widget.userAccounts.firstWhere(

      (a) => a.id == accountId,

      orElse: () => FinAccount(id: 'temp', name: 'Unknown', balance: 0, emoji: '💳'),

    );



    String label = '';

    if (_type == 'transfer') {

      label = isSource

          ? (widget.appLanguage == 'en' ? 'From Account' : 'Dari Rekening/Dompet')

          : (widget.appLanguage == 'en' ? 'To Account' : 'Ke Rekening/Dompet');

    } else {

      label = _type == 'income'

          ? (widget.appLanguage == 'en' ? 'To Account' : 'Ke Rekening/Dompet')

          : (widget.appLanguage == 'en' ? 'From Account' : 'Dari Rekening/Dompet');

    }



    return Padding(

      padding: const EdgeInsets.all(16),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          GestureDetector(

            onTap: () => _showAccountPicker(colors, isSource: isSource),

            child: Row(

              children: [

                Icon(Icons.account_balance_wallet_rounded, color: colors.accent, size: 20),

                const SizedBox(width: 16),

                Column(

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    Text(

                      label,

                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11, fontWeight: FontWeight.w500),

                    ),

                    const SizedBox(height: 2),

                    Text(

                      account.name,

                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 13),

                    ),

                  ],

                ),

                const Spacer(),

                Container(

                  padding: const EdgeInsets.all(4),

                  decoration: BoxDecoration(

                    color: colors.isDark ? Colors.white.withOpacity(0.08) : colors.textSub.withOpacity(0.08),

                    shape: BoxShape.circle,

                  ),

                  child: Icon(

                    Icons.arrow_downward_rounded,

                    size: 12,

                    color: colors.textSub,

                  ),

                ),

              ],

            ),

          ),

          const SizedBox(height: 8),

          Padding(

            padding: const EdgeInsets.only(left: 36),

            child: GestureDetector(

              onTap: () => _showTambahAkunDialog(colors),

              child: Text(

                widget.appLanguage == 'en' ? 'Need a new account? Add here' : 'Butuh akun baru? Tambah di sini',

                style: GoogleFonts.outfit(color: Colors.blue, fontSize: 11, fontWeight: FontWeight.w500),

              ),

            ),

          ),

        ],

      ),

    );

  }



  void _showAccountPicker(NectarTheme colors, {required bool isSource}) {

    showModalBottomSheet(

      context: context,

      backgroundColor: Colors.transparent,

      builder: (ctx) {

        return Container(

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

                widget.appLanguage == 'en' ? 'Select Account' : 'Pilih Akun/Dompet',

                style: GoogleFonts.outfit(color: colors.text, fontSize: 18, fontWeight: FontWeight.bold),

              ),

              const SizedBox(height: 16),

              Flexible(

                child: ListView.builder(

                  shrinkWrap: true,

                  itemCount: widget.userAccounts.length,

                  itemBuilder: (context, index) {

                    final acc = widget.userAccounts[index];

                    final isSelected = isSource ? _accountId == acc.id : _transferToAccountId == acc.id;



                    return ListTile(

                      leading: Text(acc.emoji ?? '💳', style: const TextStyle(fontSize: 20)),

                      title: Text(

                        acc.name,

                        style: GoogleFonts.outfit(

                          color: isSelected ? colors.accent : colors.text,

                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,

                        ),

                      ),

                      trailing: isSelected ? Icon(Icons.check_circle_rounded, color: colors.accent) : null,

                      onTap: () {

                        setState(() {

                          if (isSource) {

                            _accountId = acc.id;

                            if (_type == 'transfer' && _transferToAccountId == _accountId) {

                              final otherAcc = widget.userAccounts.firstWhere((a) => a.id != _accountId, orElse: () => widget.userAccounts.first);

                              _transferToAccountId = otherAcc.id;

                            }

                          } else {

                            _transferToAccountId = acc.id;

                            if (_type == 'transfer' && _accountId == _transferToAccountId) {

                              final otherAcc = widget.userAccounts.firstWhere((a) => a.id != _transferToAccountId, orElse: () => widget.userAccounts.first);

                              _accountId = otherAcc.id;

                            }

                          }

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



  void _showTambahAkunDialog(NectarTheme colors) async {

    final result = await showDialog<Map<String, dynamic>>(

      context: context,

      builder: (ctx) => TambahEditAkunDialog(

        isDark: widget.isDark,

        appLanguage: widget.appLanguage,

        currentCalculatedBalance: 0,

      ),

    );

    if (result != null) {

      final newId = 'acc-${DateTime.now().millisecondsSinceEpoch}';

      final newAcc = FinAccount(

        id: newId,

        name: result['name'] as String,

        balance: result['balance'] as double,

        iconCodePoint: result['iconCodePoint'] as int?,

        iconFontFamily: result['iconFontFamily'] as String?,

        emoji: result['emoji'] as String?,

        customIconBase64: result['customIconBase64'] as String?,

      );

      setState(() {

        widget.userAccounts.add(newAcc);

        _accountId = newId;

      });

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('finpal_accounts', jsonEncode(widget.userAccounts));

    }

  }



  Widget _buildTanggalWaktuRow(NectarTheme colors) {

    final formattedDate = DateFormat('EEEE, dd MMMM yyyy • HH:mm', widget.appLanguage == 'en' ? 'en_US' : 'id_ID')

        .format(_selectedDateTime);



    return Padding(

      padding: const EdgeInsets.all(16),

      child: GestureDetector(

        onTap: () => _pickDateTime(colors),

        child: Row(

          children: [

            Icon(Icons.calendar_today_rounded, color: colors.accent, size: 20),

            const SizedBox(width: 16),

            Column(

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                Text(

                  widget.appLanguage == 'en' ? 'Date & Time' : 'Tanggal & Waktu',

                  style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11, fontWeight: FontWeight.w500),

                ),

                const SizedBox(height: 2),

                Text(

                  formattedDate,

                  style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 13),

                ),

              ],

            ),

            const Spacer(),

            Container(

              padding: const EdgeInsets.all(4),

              decoration: BoxDecoration(

                color: colors.isDark ? Colors.white.withOpacity(0.08) : colors.textSub.withOpacity(0.08),

                shape: BoxShape.circle,

              ),

              child: Icon(

                Icons.arrow_downward_rounded,

                size: 12,

                color: colors.textSub,

              ),

            ),

          ],

        ),

      ),

    );

  }



  void _pickDateTime(NectarTheme colors) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (context) => CustomDateTimePickerDialog(
        initialDate: _selectedDateTime,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedDateTime = picked;
      });
    }
  }



  Widget _buildPhotoAttachmentTile(NectarTheme colors) {

    final isEn = widget.appLanguage == 'en';

    return Padding(

      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Text(

            isEn ? 'RECEIPT' : 'LAMPIRAN NOTA',

            style: GoogleFonts.outfit(

              color: colors.textSub,

              fontSize: 11,

              fontWeight: FontWeight.w600,

              letterSpacing: 1.0,

            ),

          ),

          const SizedBox(height: 8),

          if (_attachedImageBase64 != null)

            Container(

              padding: const EdgeInsets.all(12),

              decoration: BoxDecoration(

                color: colors.card,

                borderRadius: BorderRadius.circular(16),

                border: Border.all(color: colors.border),

              ),

              child: Row(

                children: [

                  ClipRRect(

                    borderRadius: BorderRadius.circular(12),

                    child: Image.memory(

                      base64Decode(_attachedImageBase64!),

                      width: 56,

                      height: 56,

                      fit: BoxFit.cover,

                    ),

                  ),

                  const SizedBox(width: 16),

                  Expanded(

                    child: Column(

                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [

                        Text(

                          isEn ? 'Photo Attached' : 'Nota Terlampir',

                          style: GoogleFonts.outfit(

                            color: colors.text,

                            fontWeight: FontWeight.w700,

                            fontSize: 14,

                          ),

                        ),

                        const SizedBox(height: 4),

                        Text(

                          isEn ? 'Tap receipt icon to replace' : 'Ketuk nota untuk mengganti',

                          style: GoogleFonts.outfit(

                            color: colors.textSub,

                            fontSize: 12,

                          ),

                        ),

                      ],

                    ),

                  ),

                  IconButton(

                    icon: Icon(Icons.delete_outline_rounded, color: colors.red),

                    onPressed: () {

                      setState(() {

                        _attachedImage = null;

                        _attachedImageBase64 = null;

                        _attachedImageMime = null;

                      });

                    },

                  ),

                ],

              ),

            )

          else

            GestureDetector(

              onTap: _pickImage,

              child: Container(

                width: double.infinity,

                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),

                decoration: BoxDecoration(

                  color: colors.isDark ? Colors.white.withOpacity(0.02) : colors.accent.withOpacity(0.02),

                  borderRadius: BorderRadius.circular(16),

                  border: Border.all(

                    color: colors.accent.withOpacity(0.15),

                    style: BorderStyle.solid,

                  ),

                ),

                child: Column(

                  children: [

                    Container(

                      padding: const EdgeInsets.all(12),

                      decoration: BoxDecoration(

                        color: colors.accent.withOpacity(0.1),

                        shape: BoxShape.circle,

                      ),

                      child: Icon(

                        Icons.add_a_photo_outlined,

                        color: colors.accent,

                        size: 24,

                      ),

                    ),

                    const SizedBox(height: 12),

                    Text(

                      isEn ? 'Add Receipt Photo' : 'Lampirkan Foto Nota',

                      style: GoogleFonts.outfit(

                        color: colors.accent,

                        fontWeight: FontWeight.w700,

                        fontSize: 14,

                      ),

                    ),

                    const SizedBox(height: 4),

                    Text(

                      isEn ? 'Supports camera & gallery (Optional)' : 'Mendukung kamera & galeri (Opsional)',

                      style: GoogleFonts.outfit(

                        color: colors.textSub,

                        fontSize: 11,

                      ),

                    ),

                  ],

                ),

              ),

            ),

        ],

      ),

    );

  }



  Future<void> _pickImage() async {

    final colors = NectarTheme(widget.isDark);

    final picker = ImagePicker();

    final source = await showDialog<ImageSource>(

      context: context,

      builder: (ctx) => AlertDialog(

        backgroundColor: colors.card,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

        title: Text(

          widget.appLanguage == 'en' ? 'Attach Receipt' : 'Lampirkan Nota',

          style: GoogleFonts.outfit(

            color: colors.text,

            fontWeight: FontWeight.bold,

            fontSize: 18,

          ),

        ),

        content: Text(

          widget.appLanguage == 'en'

              ? 'Take a photo or pick from gallery to attach.'

              : 'Ambil foto atau pilih dari galeri untuk melampirkan.',

          style: GoogleFonts.outfit(

            color: colors.textSub,

            fontSize: 14,

          ),

        ),

        actions: [

          TextButton(

            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),

            child: Text(

              widget.appLanguage == 'en' ? 'Gallery' : 'Galeri',

              style: GoogleFonts.outfit(

                color: colors.accent,

                fontWeight: FontWeight.bold,

              ),

            ),

          ),

          TextButton(

            onPressed: () => Navigator.pop(ctx, ImageSource.camera),

            child: Text(

              widget.appLanguage == 'en' ? 'Camera' : 'Kamera',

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
              widget.appLanguage == 'en'
                  ? 'Note: Desktop browsers will open file upload instead of camera.'
                  : 'Catatan: Browser desktop akan membuka unggah berkas sebagai ganti kamera.',
              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }

      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );

      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();

      final base64String = base64Encode(bytes);

      final ext = pickedFile.path.split('.').last.toLowerCase();

      String mime = 'image/jpeg';

      if (ext == 'png') mime = 'image/png';

      if (ext == 'gif') mime = 'image/gif';

      setState(() {

        _attachedImage = pickedFile;

        _attachedImageBase64 = base64String;

        _attachedImageMime = mime;

      });

    } catch (e) {

      debugPrint("Error picking image: $e");

      if (mounted) {

        ScaffoldMessenger.of(context).showSnackBar(

          SnackBar(

            backgroundColor: colors.red,

            content: Text(

              widget.appLanguage == 'en'

                  ? 'Failed to open camera/gallery: $e'

                  : 'Gagal membuka kamera/galeri: $e',

              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),

            ),

          ),

        );

      }

    }

  }



  void _showCalculatorSheet(NectarTheme colors) {

    String expression = '';

    showModalBottomSheet(

      context: context,

      isScrollControlled: true,

      backgroundColor: Colors.transparent,

      builder: (ctx) {

        return Container(

          decoration: BoxDecoration(

            color: colors.card,

            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),

          ),

          padding: const EdgeInsets.only(left: 24, right: 24, top: 12, bottom: 24),

          child: StatefulBuilder(

            builder: (sheetCtx, setSheetState) {

              void pressKey(String key) {

                setSheetState(() {

                  if (key == 'C') {

                    expression = '';

                  } else if (key == '=') {

                    try {

                      final res = _evaluateArithmetic(expression);

                      expression = res.toStringAsFixed(2)

                          .replaceAll(RegExp(r'\.00$'), '')

                          .replaceAll(RegExp(r'0$'), '')

                          .replaceAll(RegExp(r'\.$'), '');

                    } catch (_) {

                      expression = 'Error';

                    }

                  } else if (key == 'Done') {

                    double val = 0;

                    try {

                      val = _evaluateArithmetic(expression);

                    } catch (_) {}

                    final formatted = (globalAppCurrency == 'USD'

                            ? NumberFormat.decimalPattern('en_US')

                            : NumberFormat.decimalPattern('id_ID'))

                        .format(val);

                    setState(() {

                      _amount = val;

                      _amountCtrl.text = formatted;

                    });

                    Navigator.pop(sheetCtx);

                  } else {

                    if (expression == 'Error' || expression == '0') {

                      expression = key;

                    } else {

                      expression += key;

                    }

                  }

                });

              }



              return Column(

                mainAxisSize: MainAxisSize.min,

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

                  Container(

                    width: double.infinity,

                    padding: const EdgeInsets.all(16),

                    decoration: BoxDecoration(

                      color: colors.elevatedCard,

                      borderRadius: BorderRadius.circular(16),

                      border: Border.all(color: colors.border),

                    ),

                    alignment: Alignment.centerRight,

                    child: Text(

                      expression.isEmpty ? '0' : expression,

                      style: GoogleFonts.outfit(

                        color: colors.text,

                        fontSize: 24,

                        fontWeight: FontWeight.w700,

                      ),

                    ),

                  ),

                  const SizedBox(height: 16),

                  GridView.count(

                    shrinkWrap: true,

                    crossAxisCount: 4,

                    mainAxisSpacing: 8,

                    crossAxisSpacing: 8,

                    childAspectRatio: 1.8,

                    physics: const NeverScrollableScrollPhysics(),

                    children: [

                      for (var k in ['7', '8', '9', '/']) _buildCalcButton(k, pressKey, colors),

                      for (var k in ['4', '5', '6', '*']) _buildCalcButton(k, pressKey, colors),

                      for (var k in ['1', '2', '3', '-']) _buildCalcButton(k, pressKey, colors),

                      for (var k in ['C', '0', '=', '+']) _buildCalcButton(k, pressKey, colors),

                    ],

                  ),

                  const SizedBox(height: 16),

                  SizedBox(

                    width: double.infinity,

                    height: 48,

                    child: ElevatedButton(

                      style: ElevatedButton.styleFrom(

                        backgroundColor: colors.accent,

                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                        elevation: 0,

                      ),

                      onPressed: () => pressKey('Done'),

                      child: Text(

                        widget.appLanguage == 'en' ? 'Use Value' : 'Gunakan Nilai',

                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14),

                      ),

                    ),

                  ),

                ],

              );

            },

          ),

        );

      },

    );

  }



  Widget _buildCalcButton(String val, Function(String) onPressed, NectarTheme colors) {

    final isOperator = ['/', '*', '-', '+', '='].contains(val);

    final isClear = val == 'C';

    Color bg = colors.elevatedCard;

    Color fg = colors.text;

    if (isOperator) {

      bg = colors.accent.withOpacity(0.15);

      fg = colors.accent;

    } else if (isClear) {

      bg = colors.red.withOpacity(0.15);

      fg = colors.red;

    }

    return GestureDetector(

      onTap: () => onPressed(val),

      child: Container(

        decoration: BoxDecoration(

          color: bg,

          borderRadius: BorderRadius.circular(12),

        ),

        alignment: Alignment.center,

        child: Text(

          val,

          style: GoogleFonts.outfit(

            color: fg,

            fontSize: 18,

            fontWeight: FontWeight.bold,

          ),

        ),

      ),

    );

  }



  double _evaluateArithmetic(String expr) {

    if (expr.isEmpty) return 0;

    expr = expr.replaceAll(' ', '');

    try {

      return _parseExpression(expr);

    } catch (_) {

      return 0;

    }

  }



  double _parseExpression(String expr) {

    List<String> parts = [];

    List<String> ops = [];

    int start = 0;



    for (int i = 0; i < expr.length; i++) {

      if (expr[i] == '+' || expr[i] == '-') {

        if (i == 0 || expr[i - 1] == '+' || expr[i - 1] == '-' || expr[i - 1] == '*' || expr[i - 1] == '/') {

          continue;

        }

        parts.add(expr.substring(start, i));

        ops.add(expr[i]);

        start = i + 1;

      }

    }

    parts.add(expr.substring(start));



    double result = _parseTerm(parts[0]);

    for (int i = 0; i < ops.length; i++) {

      double term = _parseTerm(parts[i + 1]);

      if (ops[i] == '+') {

        result += term;

      } else {

        result -= term;

      }

    }

    return result;

  }



  double _parseTerm(String term) {

    List<String> parts = [];

    List<String> ops = [];

    int start = 0;

    for (int i = 0; i < term.length; i++) {

      if (term[i] == '*' || term[i] == '/') {

        parts.add(term.substring(start, i));

        ops.add(term[i]);

        start = i + 1;

      }

    }

    parts.add(term.substring(start));



    double result = double.tryParse(parts[0]) ?? 0;

    for (int i = 0; i < ops.length; i++) {

      double val = double.tryParse(parts[i + 1]) ?? 0;

      if (ops[i] == '*') {

        result *= val;

      } else {

        if (val != 0) {

          result /= val;

        } else {

          result = 0;

        }

      }

    }

    return result;

  }

}



class CurrencyInputFormatter extends TextInputFormatter {

  final String currency;



  CurrencyInputFormatter({required this.currency});



  @override

  TextEditingValue formatEditUpdate(

      TextEditingValue oldValue, TextEditingValue newValue) {

    if (newValue.text.isEmpty) {

      return newValue;

    }



    final cleanText = newValue.text.replaceAll(RegExp(r'[^\d]'), '');

    if (cleanText.isEmpty) {

      return newValue.copyWith(

        text: '',

        selection: const TextSelection.collapsed(offset: 0),

      );

    }



    final double value = double.tryParse(cleanText) ?? 0;

    final formatter = currency == 'USD'

        ? NumberFormat.decimalPattern('en_US')

        : NumberFormat.decimalPattern('id_ID');



    final String formattedText = formatter.format(value);



    return newValue.copyWith(

      text: formattedText,

      selection: TextSelection.collapsed(offset: formattedText.length),

    );

  }

}

class DateTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text;
    if (newValue.selection.baseOffset < oldValue.selection.baseOffset) {
      return newValue;
    }
    final clean = text.replaceAll(RegExp(r'[^\d]'), '');
    var formatted = '';
    
    var len = clean.length;
    if (len > 8) len = 8;
    
    for (int i = 0; i < len; i++) {
      if (i == 2 || i == 4) {
        formatted += '/';
      }
      formatted += clean[i];
    }
    
    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class CustomDatePickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool isDark;
  final String appLanguage;

  const CustomDatePickerDialog({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.isDark,
    required this.appLanguage,
  });

  @override
  State<CustomDatePickerDialog> createState() => _CustomDatePickerDialogState();
}

class _CustomDatePickerDialogState extends State<CustomDatePickerDialog> {
  late DateTime _selectedDate;
  late int _currentMonth;
  late int _currentYear;
  bool _isTextInputMode = false;
  late TextEditingController _textCtrl;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    if (_selectedDate.isBefore(widget.firstDate)) _selectedDate = widget.firstDate;
    if (_selectedDate.isAfter(widget.lastDate)) _selectedDate = widget.lastDate;
    _currentMonth = _selectedDate.month;
    _currentYear = _selectedDate.year;
    
    final dayStr = _selectedDate.day.toString().padLeft(2, '0');
    final monthStr = _selectedDate.month.toString().padLeft(2, '0');
    _textCtrl = TextEditingController(text: "$dayStr/$monthStr/${_selectedDate.year}");
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _nextMonth() {
    setState(() {
      if (_currentMonth == 12) {
        _currentMonth = 1;
        _currentYear++;
      } else {
        _currentMonth++;
      }
    });
  }

  void _prevMonth() {
    setState(() {
      if (_currentMonth == 1) {
        _currentMonth = 12;
        _currentYear--;
      } else {
        _currentMonth--;
      }
    });
  }

  DateTime? _parseDate(String val) {
    final parts = val.split('/');
    if (parts.length != 3) return null;
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d == null || m == null || y == null) return null;
    if (m < 1 || m > 12) return null;
    if (d < 1 || d > 31) return null;
    try {
      final dt = DateTime(y, m, d);
      if (dt.year == y && dt.month == m && dt.day == d) {
        return dt;
      }
    } catch (_) {}
    return null;
  }

  void _onOkPressed() {
    if (_isTextInputMode) {
      final dt = _parseDate(_textCtrl.text);
      if (dt == null) {
        setState(() {
          _errorMessage = widget.appLanguage == 'en' 
              ? 'Invalid date format' 
              : 'Format tanggal salah';
        });
        return;
      }
      if (dt.isBefore(widget.firstDate) || dt.isAfter(widget.lastDate)) {
        setState(() {
          _errorMessage = widget.appLanguage == 'en'
              ? 'Date out of allowed range'
              : 'Tanggal di luar batas';
        });
        return;
      }
      Navigator.pop(context, dt);
    } else {
      Navigator.pop(context, _selectedDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final isEn = widget.appLanguage == 'en';
    
    final monthNamesId = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    final monthNamesEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final monthNames = isEn ? monthNamesEn : monthNamesId;

    final weekdayLabelsId = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final weekdayLabelsEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekdayLabels = isEn ? weekdayLabelsEn : weekdayLabelsId;

    final firstDayOfMonth = DateTime(_currentYear, _currentMonth, 1);
    final startOffset = firstDayOfMonth.weekday - 1;
    final daysInMonth = DateTime(_currentYear, _currentMonth + 1, 0).day;

    final yearList = <int>[];
    for (int y = widget.firstDate.year; y <= widget.lastDate.year; y++) {
      yearList.add(y);
    }
    if (!yearList.contains(_currentYear)) {
      yearList.add(_currentYear);
      yearList.sort();
    }

    return Dialog(
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEn ? "SELECT DATE" : "PILIH TANGGAL",
              style: GoogleFonts.outfit(
                color: colors.textSub,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isTextInputMode 
                  ? (isEn ? "Manual Type" : "Ketik Manual")
                  : "${_selectedDate.day} ${monthNames[_selectedDate.month - 1]} ${_selectedDate.year}",
              style: GoogleFonts.outfit(
                color: colors.accent,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 16),

            if (!_isTextInputMode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left_rounded, color: colors.text),
                    onPressed: _prevMonth,
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _currentMonth,
                            dropdownColor: colors.card,
                            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                            items: List.generate(12, (index) {
                              return DropdownMenuItem(
                                value: index + 1,
                                child: Text(monthNames[index]),
                              );
                            }),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _currentMonth = val;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _currentYear,
                            dropdownColor: colors.card,
                            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                            items: yearList.map((y) {
                              return DropdownMenuItem(
                                value: y,
                                child: Text(y.toString()),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _currentYear = val;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right_rounded, color: colors.text),
                    onPressed: _nextMonth,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: weekdayLabels.map((lbl) {
                  return Container(
                    width: 36,
                    alignment: Alignment.center,
                    child: Text(
                      lbl,
                      style: GoogleFonts.outfit(
                        color: colors.textSub,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: startOffset + daysInMonth,
                itemBuilder: (context, index) {
                  if (index < startOffset) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = index - startOffset + 1;
                  final dayDate = DateTime(_currentYear, _currentMonth, dayNum);
                  
                  final isSelected = _selectedDate.year == dayDate.year &&
                      _selectedDate.month == dayDate.month &&
                      _selectedDate.day == dayDate.day;
                  
                  final isAllowed = !dayDate.isBefore(widget.firstDate) && !dayDate.isAfter(widget.lastDate);

                  return GestureDetector(
                    onTap: isAllowed ? () {
                      setState(() {
                        _selectedDate = dayDate;
                        final dayStr = _selectedDate.day.toString().padLeft(2, '0');
                        final monthStr = _selectedDate.month.toString().padLeft(2, '0');
                        _textCtrl.text = "$dayStr/$monthStr/${_selectedDate.year}";
                      });
                    } : null,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? colors.accent 
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        dayNum.toString(),
                        style: GoogleFonts.outfit(
                          color: isSelected 
                              ? Colors.white 
                              : (isAllowed ? colors.text : colors.textMuted),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ] else ...[
              Text(
                isEn ? "Enter Date (DD/MM/YYYY):" : "Masukkan Tanggal (HH/BB/TTTT):",
                style: GoogleFonts.outfit(color: colors.textSub, fontSize: 14),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _textCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [DateTextFormatter()],
                style: GoogleFonts.outfit(color: colors.text),
                decoration: InputDecoration(
                  hintText: "DD/MM/YYYY",
                  hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                  errorText: _errorMessage,
                  errorStyle: GoogleFonts.outfit(color: colors.red),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.accent, width: 2),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.red),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.red, width: 2),
                  ),
                ),
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() {
                      _errorMessage = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
            ],

            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  icon: Icon(
                    _isTextInputMode ? Icons.calendar_month_rounded : Icons.edit_calendar_rounded,
                    color: colors.textSub,
                  ),
                  tooltip: isEn ? "Switch input mode" : "Ubah mode input",
                  onPressed: () {
                    setState(() {
                      _isTextInputMode = !_isTextInputMode;
                      _errorMessage = null;
                    });
                  },
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    isEn ? "Cancel" : "Batal",
                    style: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: _onOkPressed,
                  child: Text(
                    isEn ? "OK" : "Pilih",
                    style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class CustomDateTimePickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool isDark;
  final String appLanguage;

  const CustomDateTimePickerDialog({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.isDark,
    required this.appLanguage,
  });

  @override
  State<CustomDateTimePickerDialog> createState() => _CustomDateTimePickerDialogState();
}

class _CustomDateTimePickerDialogState extends State<CustomDateTimePickerDialog> {
  late DateTime _selectedDateOnly;
  late int _selectedHour;
  late int _selectedMinute;
  late int _currentMonth;
  late int _currentYear;
  bool _isTextInputMode = false;
  late TextEditingController _textCtrl;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final dt = widget.initialDate;
    _selectedDateOnly = DateTime(dt.year, dt.month, dt.day);
    _selectedHour = dt.hour;
    _selectedMinute = dt.minute;
    _currentMonth = _selectedDateOnly.month;
    _currentYear = _selectedDateOnly.year;
    
    final dayStr = _selectedDateOnly.day.toString().padLeft(2, '0');
    final monthStr = _selectedDateOnly.month.toString().padLeft(2, '0');
    _textCtrl = TextEditingController(text: "$dayStr/$monthStr/${_selectedDateOnly.year}");
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _nextMonth() {
    setState(() {
      if (_currentMonth == 12) {
        _currentMonth = 1;
        _currentYear++;
      } else {
        _currentMonth++;
      }
    });
  }

  void _prevMonth() {
    setState(() {
      if (_currentMonth == 1) {
        _currentMonth = 12;
        _currentYear--;
      } else {
        _currentMonth--;
      }
    });
  }

  DateTime? _parseDate(String val) {
    final parts = val.split('/');
    if (parts.length != 3) return null;
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d == null || m == null || y == null) return null;
    if (m < 1 || m > 12) return null;
    if (d < 1 || d > 31) return null;
    try {
      final dt = DateTime(y, m, d);
      if (dt.year == y && dt.month == m && dt.day == d) {
        return dt;
      }
    } catch (_) {}
    return null;
  }

  void _onOkPressed() {
    DateTime finalDate;
    if (_isTextInputMode) {
      final dt = _parseDate(_textCtrl.text);
      if (dt == null) {
        setState(() {
          _errorMessage = widget.appLanguage == 'en' 
              ? 'Invalid date format' 
              : 'Format tanggal salah';
        });
        return;
      }
      if (dt.isBefore(widget.firstDate) || dt.isAfter(widget.lastDate)) {
        setState(() {
          _errorMessage = widget.appLanguage == 'en'
              ? 'Date out of allowed range'
              : 'Tanggal di luar batas';
        });
        return;
      }
      finalDate = DateTime(dt.year, dt.month, dt.day, _selectedHour, _selectedMinute);
    } else {
      finalDate = DateTime(_selectedDateOnly.year, _selectedDateOnly.month, _selectedDateOnly.day, _selectedHour, _selectedMinute);
    }
    Navigator.pop(context, finalDate);
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final isEn = widget.appLanguage == 'en';
    
    final monthNamesId = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    final monthNamesEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final monthNames = isEn ? monthNamesEn : monthNamesId;

    final weekdayLabelsId = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final weekdayLabelsEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekdayLabels = isEn ? weekdayLabelsEn : weekdayLabelsId;

    final firstDayOfMonth = DateTime(_currentYear, _currentMonth, 1);
    final startOffset = firstDayOfMonth.weekday - 1;
    final daysInMonth = DateTime(_currentYear, _currentMonth + 1, 0).day;

    final yearList = <int>[];
    for (int y = widget.firstDate.year; y <= widget.lastDate.year; y++) {
      yearList.add(y);
    }
    if (!yearList.contains(_currentYear)) {
      yearList.add(_currentYear);
      yearList.sort();
    }

    return Dialog(
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEn ? "SELECT DATE & TIME" : "PILIH TANGGAL & WAKTU",
              style: GoogleFonts.outfit(
                color: colors.textSub,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isTextInputMode 
                  ? (isEn ? "Manual Type" : "Ketik Manual")
                  : "${_selectedDateOnly.day} ${monthNames[_selectedDateOnly.month - 1]} ${_selectedDateOnly.year} ${_selectedHour.toString().padLeft(2, '0')}:${_selectedMinute.toString().padLeft(2, '0')}",
              style: GoogleFonts.outfit(
                color: colors.accent,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 12),

            if (!_isTextInputMode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left_rounded, color: colors.text),
                    onPressed: _prevMonth,
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _currentMonth,
                            dropdownColor: colors.card,
                            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                            items: List.generate(12, (index) {
                              return DropdownMenuItem(
                                value: index + 1,
                                child: Text(monthNames[index]),
                              );
                            }),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _currentMonth = val;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _currentYear,
                            dropdownColor: colors.card,
                            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                            items: yearList.map((y) {
                              return DropdownMenuItem(
                                value: y,
                                child: Text(y.toString()),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _currentYear = val;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right_rounded, color: colors.text),
                    onPressed: _nextMonth,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: weekdayLabels.map((lbl) {
                  return Container(
                    width: 36,
                    alignment: Alignment.center,
                    child: Text(
                      lbl,
                      style: GoogleFonts.outfit(
                        color: colors.textSub,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                ),
                itemCount: startOffset + daysInMonth,
                itemBuilder: (context, index) {
                  if (index < startOffset) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = index - startOffset + 1;
                  final dayDate = DateTime(_currentYear, _currentMonth, dayNum);
                  
                  final isSelected = _selectedDateOnly.year == dayDate.year &&
                      _selectedDateOnly.month == dayDate.month &&
                      _selectedDateOnly.day == dayDate.day;
                  
                  final isAllowed = !dayDate.isBefore(widget.firstDate) && !dayDate.isAfter(widget.lastDate);

                  return GestureDetector(
                    onTap: isAllowed ? () {
                      setState(() {
                        _selectedDateOnly = dayDate;
                        final dayStr = _selectedDateOnly.day.toString().padLeft(2, '0');
                        final monthStr = _selectedDateOnly.month.toString().padLeft(2, '0');
                        _textCtrl.text = "$dayStr/$monthStr/${_selectedDateOnly.year}";
                      });
                    } : null,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? colors.accent 
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        dayNum.toString(),
                        style: GoogleFonts.outfit(
                          color: isSelected 
                              ? Colors.white 
                              : (isAllowed ? colors.text : colors.textMuted),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ] else ...[
              Text(
                isEn ? "Enter Date (DD/MM/YYYY):" : "Masukkan Tanggal (HH/BB/TTTT):",
                style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _textCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [DateTextFormatter()],
                style: GoogleFonts.outfit(color: colors.text),
                decoration: InputDecoration(
                  hintText: "DD/MM/YYYY",
                  hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                  errorText: _errorMessage,
                  errorStyle: GoogleFonts.outfit(color: colors.red),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.accent, width: 2),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.red),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.red, width: 2),
                  ),
                ),
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() {
                      _errorMessage = null;
                    });
                  }
                },
              ),
            ],

            const SizedBox(height: 12),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 12),

            Row(
              children: [
                Icon(Icons.access_time_rounded, color: colors.textSub, size: 20),
                const SizedBox(width: 8),
                Text(
                  isEn ? "TIME:" : "WAKTU:",
                  style: GoogleFonts.outfit(
                    color: colors.textSub,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 1.1,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: colors.elevatedCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _selectedHour,
                      dropdownColor: colors.card,
                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                      items: List.generate(24, (index) {
                        return DropdownMenuItem(
                          value: index,
                          child: Text(index.toString().padLeft(2, '0')),
                        );
                      }),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedHour = val;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(":", style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: colors.elevatedCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _selectedMinute,
                      dropdownColor: colors.card,
                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                      items: List.generate(60, (index) {
                        return DropdownMenuItem(
                          value: index,
                          child: Text(index.toString().padLeft(2, '0')),
                        );
                      }),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedMinute = val;
                          });
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  icon: Icon(
                    _isTextInputMode ? Icons.calendar_month_rounded : Icons.edit_calendar_rounded,
                    color: colors.textSub,
                  ),
                  tooltip: isEn ? "Switch input mode" : "Ubah mode input",
                  onPressed: () {
                    setState(() {
                      _isTextInputMode = !_isTextInputMode;
                      _errorMessage = null;
                    });
                  },
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    isEn ? "Cancel" : "Batal",
                    style: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: _onOkPressed,
                  child: Text(
                    isEn ? "OK" : "Pilih",
                    style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}