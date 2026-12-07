import 'dart:math' as math;

import '../models/savings.dart';
import '../models/transaction.dart';

/// Breakdown pillar contributing to the 0–100 Financial Health Score.
class FinancialHealthPillar {
  final String key;
  final String labelId;
  final String labelEn;
  final int score;
  final int maxScore;
  final String detailId;
  final String detailEn;

  const FinancialHealthPillar({
    required this.key,
    required this.labelId,
    required this.labelEn,
    required this.score,
    required this.maxScore,
    required this.detailId,
    required this.detailEn,
  });
}

/// Complete 0–100 Financial Health Score report with safe empty-user defaults.
class FinancialHealthReport {
  final int score;
  final String grade; // 'A' | 'B' | 'C' | 'D' | '-'
  final String statusId;
  final String statusEn;
  final String emoji;
  final String adviceId;
  final String adviceEn;
  final bool hasActivity;
  final double totalIncome;
  final double totalExpense;
  final double netCashFlow;
  final double savingsRatePercent;
  final List<FinancialHealthPillar> pillars;

  const FinancialHealthReport({
    required this.score,
    required this.grade,
    required this.statusId,
    required this.statusEn,
    required this.emoji,
    required this.adviceId,
    required this.adviceEn,
    required this.hasActivity,
    required this.totalIncome,
    required this.totalExpense,
    required this.netCashFlow,
    required this.savingsRatePercent,
    required this.pillars,
  });
}

/// Aggregated Monthly FinPal Wrapped summary for a calendar month.
class MonthlyWrappedReport {
  final int year;
  final int month;
  final String monthLabelId;
  final String monthLabelEn;
  final bool hasData;
  final int totalTransactions;
  final int activeTrackingDays;
  final double totalIncome;
  final double totalExpense;
  final double netSavings;
  final double savingsRatePercent;
  final String topCategory;
  final double topCategoryAmount;
  final double topCategorySharePercent;
  final double biggestExpenseAmount;
  final String biggestExpenseDescription;
  final double dailyAverageExpense;
  final String personaTitleId;
  final String personaTitleEn;
  final String personaEmoji;
  final String personaTaglineId;
  final String personaTaglineEn;
  final FinancialHealthReport healthReport;

  const MonthlyWrappedReport({
    required this.year,
    required this.month,
    required this.monthLabelId,
    required this.monthLabelEn,
    required this.hasData,
    required this.totalTransactions,
    required this.activeTrackingDays,
    required this.totalIncome,
    required this.totalExpense,
    required this.netSavings,
    required this.savingsRatePercent,
    required this.topCategory,
    required this.topCategoryAmount,
    required this.topCategorySharePercent,
    required this.biggestExpenseAmount,
    required this.biggestExpenseDescription,
    required this.dailyAverageExpense,
    required this.personaTitleId,
    required this.personaTitleEn,
    required this.personaEmoji,
    required this.personaTaglineId,
    required this.personaTaglineEn,
    required this.healthReport,
  });
}

/// Pure, division-by-zero-safe calculator for Financial Health Score (0–100) and Monthly FinPal Wrapped.
class FinancialHealthCalculator {
  FinancialHealthCalculator._();

  static const List<String> _monthsId = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String monthPrefix(int year, int month) =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  static FinancialHealthReport computeHealthScore({
    required List<Transaction> transactions,
    List<Budget> budgets = const [],
    List<Map<String, dynamic>> hutangPiutang = const [],
    double totalAssets = 0.0,
    double currentSavings = 0.0,
    DateTime? month,
  }) {
    final String? prefix =
        month != null ? monthPrefix(month.year, month.month) : null;

    final filtered = transactions.where((tx) {
      if (tx.excludeFromReports) return false;
      if (tx.type == 'transfer') return false;
      if (prefix != null && !tx.date.startsWith(prefix)) return false;
      return true;
    }).toList();

    double totalIncome = 0.0;
    double totalExpense = 0.0;
    final Set<String> activeDays = {};
    final Map<String, double> spentByCategoryLower = {};

    for (final tx in filtered) {
      activeDays.add(tx.date);
      if (tx.type == 'income') {
        totalIncome += math.max(0.0, tx.amount);
      } else if (tx.type == 'expense') {
        final amt = math.max(0.0, tx.amount);
        totalExpense += amt;
        final catKey = tx.category.trim().toLowerCase();
        spentByCategoryLower[catKey] =
            (spentByCategoryLower[catKey] ?? 0.0) + amt;
      }
    }

    double unpaidDebt = 0.0;
    for (final item in hutangPiutang) {
      final bool isSettled = item['lunas'] as bool? ?? false;
      if (item['type'] == 'hutang' && !isSettled) {
        unpaidDebt += math.max(0.0, (item['amount'] as num?)?.toDouble() ?? 0.0);
      }
    }

    final double netCashFlow = totalIncome - totalExpense;
    final double savingsRatePercent =
        totalIncome > 0 ? ((netCashFlow / totalIncome) * 100.0).clamp(-100.0, 100.0) : 0.0;

    if (totalIncome == 0 && totalExpense == 0 && unpaidDebt == 0) {
      return const FinancialHealthReport(
        score: 0,
        grade: '-',
        statusId: 'Belum Ada Data',
        statusEn: 'No Data Yet',
        emoji: '🌱',
        adviceId: 'Catat pemasukan & pengeluaran pertamamu untuk melihat skor!',
        adviceEn: 'Record your first income & expense to unlock your score!',
        hasActivity: false,
        totalIncome: 0.0,
        totalExpense: 0.0,
        netCashFlow: 0.0,
        savingsRatePercent: 0.0,
        pillars: [
          FinancialHealthPillar(
            key: 'savings_rate',
            labelId: 'Rasio Tabungan',
            labelEn: 'Savings Rate',
            score: 0,
            maxScore: 35,
            detailId: 'Target ideal ≥ 20–30% dari pemasukan',
            detailEn: 'Ideal target ≥ 20–30% of income',
          ),
          FinancialHealthPillar(
            key: 'budget_discipline',
            labelId: 'Disiplin Anggaran',
            labelEn: 'Budget Discipline',
            score: 0,
            maxScore: 25,
            detailId: 'Belum ada transaksi tercatat',
            detailEn: 'No recorded transactions yet',
          ),
          FinancialHealthPillar(
            key: 'debt_safety',
            labelId: 'Keamanan Hutang',
            labelEn: 'Debt Safety',
            score: 0,
            maxScore: 20,
            detailId: 'Tidak ada hutang aktif',
            detailEn: 'No active debt',
          ),
          FinancialHealthPillar(
            key: 'consistency_cushion',
            labelId: 'Konsistensi & Cadangan',
            labelEn: 'Consistency & Cushion',
            score: 0,
            maxScore: 20,
            detailId: 'Mulai catat rutin untuk bangun streak',
            detailEn: 'Track regularly to build your streak',
          ),
        ],
      );
    }

    // 1. Savings Rate Pillar (0..35)
    final double rawSavingsRatio =
        totalIncome > 0 ? (netCashFlow / totalIncome) : 0.0;
    final int savingsScore = rawSavingsRatio <= 0
        ? 0
        : (math.min(1.0, rawSavingsRatio / 0.30) * 35).round().clamp(0, 35);

    // 2. Budget Discipline Pillar (0..25)
    final activeBudgets = budgets.where((b) => b.amount > 0).toList();
    int budgetScore;
    String budgetDetailId;
    String budgetDetailEn;

    if (activeBudgets.isNotEmpty) {
      int onTrackCount = 0;
      double totalBudgetLimit = 0.0;
      double totalBudgetSpent = 0.0;
      for (final b in activeBudgets) {
        final spent = spentByCategoryLower[b.category.trim().toLowerCase()] ?? 0.0;
        totalBudgetLimit += b.amount;
        totalBudgetSpent += spent;
        if (spent <= b.amount) {
          onTrackCount++;
        }
      }
      final double onTrackRatio = onTrackCount / activeBudgets.length;
      final double utilization =
          totalBudgetLimit > 0 ? (totalBudgetSpent / totalBudgetLimit) : 0.0;
      final double utilizationFactor = utilization <= 1.0
          ? 1.0
          : math.max(0.0, 1.0 - (utilization - 1.0));
      budgetScore = ((onTrackRatio * 0.6 + utilizationFactor * 0.4) * 25)
          .round()
          .clamp(0, 25);
      budgetDetailId =
          '$onTrackCount/${activeBudgets.length} kategori sesuai batas anggaran';
      budgetDetailEn =
          '$onTrackCount/${activeBudgets.length} categories within budget';
    } else {
      final bool healthyFlow = netCashFlow >= 0 && totalIncome > 0;
      budgetScore = healthyFlow ? 15 : 6;
      budgetDetailId = healthyFlow
          ? 'Cashflow positif; atur batas anggaran untuk skor penuh'
          : 'Atur batas anggaran kategori agar pengeluaran terkontrol';
      budgetDetailEn = healthyFlow
          ? 'Positive cashflow; set category budgets for full points'
          : 'Set category budgets to keep spending under control';
    }

    // 3. Debt Safety Pillar (0..20)
    int debtScore;
    String debtDetailId;
    String debtDetailEn;
    if (unpaidDebt <= 0) {
      debtScore = 20;
      debtDetailId = 'Bebas hutang aktif';
      debtDetailEn = 'Zero active unpaid debt';
    } else {
      final double debtBase = math.max(totalIncome, math.max(totalAssets, 0.0));
      final double debtRatio = debtBase > 0 ? (unpaidDebt / debtBase) : 1.0;
      debtScore = ((1.0 - debtRatio.clamp(0.0, 1.0)) * 20).round().clamp(0, 20);
      final int pct = (debtRatio * 100).round().clamp(0, 999);
      debtDetailId = 'Rasio hutang aktif ~$pct% terhadap pendapatan/aset';
      debtDetailEn = 'Active debt ratio ~$pct% of income/assets';
    }

    // 4. Consistency & Emergency Cushion Pillar (0..20)
    final int trackingPts =
        (math.min(1.0, activeDays.length / 10.0) * 10).round().clamp(0, 10);
    final double cushion =
        math.max(0.0, totalAssets) + math.max(0.0, currentSavings);
    final int cushionPts = cushion <= 0
        ? 0
        : (totalExpense > 0
            ? (math.min(1.0, cushion / totalExpense) * 10).round().clamp(1, 10)
            : 10);
    final int consistencyScore = (trackingPts + cushionPts).clamp(0, 20);

    final int totalScore =
        (savingsScore + budgetScore + debtScore + consistencyScore).clamp(0, 100);

    String grade;
    String statusId;
    String statusEn;
    String emoji;
    String adviceId;
    String adviceEn;

    if (totalScore >= 80) {
      grade = 'A';
      statusId = 'Sangat Sehat';
      statusEn = 'Excellent';
      emoji = '💎';
      adviceId = 'Keuanganmu sangat prima! Pertahankan surplus & disiplin anggaranmu.';
      adviceEn = 'Your finances are thriving! Keep up the strong surplus and discipline.';
    } else if (totalScore >= 65) {
      grade = 'B';
      statusId = 'Sehat';
      statusEn = 'Healthy';
      emoji = '💚';
      adviceId = 'Sudah solid! Tingkatkan sedikit porsi tabungan agar tembus skor A.';
      adviceEn = 'Looking solid! Boost your savings rate slightly to reach Grade A.';
    } else if (totalScore >= 45) {
      grade = 'C';
      statusId = 'Cukup';
      statusEn = 'Fair';
      emoji = '🟡';
      adviceId = 'Cukup stabil, tapi masih bisa hemat 10–15% di kategori terbesar.';
      adviceEn = 'Fairly stable—trimming 10–15% from your top category will help.';
    } else {
      grade = 'D';
      statusId = 'Perlu Perhatian';
      statusEn = 'Needs Care';
      emoji = '🔴';
      adviceId = 'Pengeluaran/hutang masih menekan cashflow. Prioritaskan pos wajib dulu.';
      adviceEn = 'Expenses or debt are pressuring cashflow. Focus on essentials first.';
    }

    return FinancialHealthReport(
      score: totalScore,
      grade: grade,
      statusId: statusId,
      statusEn: statusEn,
      emoji: emoji,
      adviceId: adviceId,
      adviceEn: adviceEn,
      hasActivity: true,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      netCashFlow: netCashFlow,
      savingsRatePercent: savingsRatePercent,
      pillars: [
        FinancialHealthPillar(
          key: 'savings_rate',
          labelId: 'Rasio Tabungan',
          labelEn: 'Savings Rate',
          score: savingsScore,
          maxScore: 35,
          detailId: totalIncome > 0
              ? 'Net saving ${savingsRatePercent.toStringAsFixed(0)}% dari pemasukan'
              : 'Belum ada pemasukan tercatat di periode ini',
          detailEn: totalIncome > 0
              ? 'Net saving ${savingsRatePercent.toStringAsFixed(0)}% of income'
              : 'No recorded income in this period',
        ),
        FinancialHealthPillar(
          key: 'budget_discipline',
          labelId: 'Disiplin Anggaran',
          labelEn: 'Budget Discipline',
          score: budgetScore,
          maxScore: 25,
          detailId: budgetDetailId,
          detailEn: budgetDetailEn,
        ),
        FinancialHealthPillar(
          key: 'debt_safety',
          labelId: 'Keamanan Hutang',
          labelEn: 'Debt Safety',
          score: debtScore,
          maxScore: 20,
          detailId: debtDetailId,
          detailEn: debtDetailEn,
        ),
        FinancialHealthPillar(
          key: 'consistency_cushion',
          labelId: 'Konsistensi & Cadangan',
          labelEn: 'Consistency & Cushion',
          score: consistencyScore,
          maxScore: 20,
          detailId: '${activeDays.length} hari aktif mencatat & cadangan saldo',
          detailEn: '${activeDays.length} active tracking days & cash cushion',
        ),
      ],
    );
  }

  static MonthlyWrappedReport computeMonthlyWrapped({
    required List<Transaction> transactions,
    List<Budget> budgets = const [],
    List<Map<String, dynamic>> hutangPiutang = const [],
    double totalAssets = 0.0,
    double currentSavings = 0.0,
    DateTime? targetMonth,
  }) {
    final ref = targetMonth ?? DateTime.now();
    final int year = ref.year;
    final int month = ref.month;
    final String prefix = monthPrefix(year, month);
    final int daysInMonth = DateTime(year, month + 1, 0).day;

    final monthTxs = transactions.where((tx) {
      if (tx.excludeFromReports) return false;
      if (tx.type == 'transfer') return false;
      return tx.date.startsWith(prefix);
    }).toList();

    double totalIncome = 0.0;
    double totalExpense = 0.0;
    final Set<String> activeDays = {};
    final Map<String, double> expenseByCategory = {};
    double biggestExpenseAmount = 0.0;
    String biggestExpenseDesc = '-';

    for (final tx in monthTxs) {
      activeDays.add(tx.date);
      if (tx.type == 'income') {
        totalIncome += math.max(0.0, tx.amount);
      } else if (tx.type == 'expense') {
        final amt = math.max(0.0, tx.amount);
        totalExpense += amt;
        expenseByCategory[tx.category] =
            (expenseByCategory[tx.category] ?? 0.0) + amt;
        if (amt > biggestExpenseAmount) {
          biggestExpenseAmount = amt;
          biggestExpenseDesc =
              tx.description.trim().isNotEmpty ? tx.description.trim() : tx.category;
        }
      }
    }

    String topCategory = '-';
    double topCategoryAmount = 0.0;
    expenseByCategory.forEach((cat, val) {
      if (val > topCategoryAmount) {
        topCategory = cat;
        topCategoryAmount = val;
      }
    });

    final double netSavings = totalIncome - totalExpense;
    final double savingsRatePercent =
        totalIncome > 0 ? ((netSavings / totalIncome) * 100.0).clamp(-100.0, 100.0) : 0.0;
    final double topCategorySharePercent =
        totalExpense > 0 ? ((topCategoryAmount / totalExpense) * 100.0).clamp(0.0, 100.0) : 0.0;
    final double dailyAverageExpense =
        daysInMonth > 0 ? (totalExpense / daysInMonth) : 0.0;

    final healthReport = computeHealthScore(
      transactions: transactions,
      budgets: budgets,
      hutangPiutang: hutangPiutang,
      totalAssets: totalAssets,
      currentSavings: currentSavings,
      month: DateTime(year, month, 1),
    );

    final bool hasData = monthTxs.isNotEmpty;
    String personaTitleId;
    String personaTitleEn;
    String personaEmoji;
    String personaTaglineId;
    String personaTaglineEn;

    if (!hasData) {
      personaTitleId = 'Fresh Starter';
      personaTitleEn = 'Fresh Starter';
      personaEmoji = '🌱';
      personaTaglineId = 'Bulan baru, lembaran finansial bersih! Siap catat transaksi pertamamu.';
      personaTaglineEn = 'New month, clean slate! Ready to record your first transaction.';
    } else if (savingsRatePercent >= 25.0) {
      personaTitleId = 'Master Saver';
      personaTitleEn = 'Master Saver';
      personaEmoji = '💎';
      personaTaglineId = 'Kamu berhasil menyisihkan lebih dari seperempat pemasukanmu bulan ini!';
      personaTaglineEn = 'You saved over a quarter of your income this month!';
    } else if (netSavings < 0) {
      personaTitleId = 'Comeback Challenger';
      personaTitleEn = 'Comeback Challenger';
      personaEmoji = '🔥';
      personaTaglineId = 'Bulan ini pengeluaran lebih tinggi, waktunya reset ritme bulan depan!';
      personaTaglineEn = 'Spending ran high this month—time for a strong comeback next month!';
    } else if (topCategory.toLowerCase() == 'food') {
      personaTitleId = 'Culinary Explorer';
      personaTitleEn = 'Culinary Explorer';
      personaEmoji = '🍜';
      personaTaglineId = 'Pos terbesar ada di kulineran sambil tetap menjaga cashflow aman.';
      personaTaglineEn = 'Food led your spending chart while keeping cashflow in check.';
    } else if (topCategory.toLowerCase() == 'shopping' ||
        topCategory.toLowerCase() == 'fashion') {
      personaTitleId = 'Style & Cart Curator';
      personaTitleEn = 'Style & Cart Curator';
      personaEmoji = '🛍️';
      personaTaglineId = 'Checkout tertata dan tetap sadar batas dompet!';
      personaTaglineEn = 'Curated your cart while staying mindful of your wallet!';
    } else if (topCategory.toLowerCase() == 'entertainment') {
      personaTitleId = 'Vibe Seeker';
      personaTitleEn = 'Vibe Seeker';
      personaEmoji = '🎮';
      personaTaglineId = 'Kerja jalan terus, self-reward & hiburan juga tetap terukur.';
      personaTaglineEn = 'Balanced hard work with mindful self-reward & fun.';
    } else {
      personaTitleId = 'Balanced Planner';
      personaTitleEn = 'Balanced Planner';
      personaEmoji = '⚖️';
      personaTaglineId = 'Pemasukan dan pengeluaranmu terjaga rapi sepanjang bulan!';
      personaTaglineEn = 'Your cashflow stayed well-balanced throughout the month!';
    }

    final int mIdx = (month - 1).clamp(0, 11);
    return MonthlyWrappedReport(
      year: year,
      month: month,
      monthLabelId: '${_monthsId[mIdx]} $year',
      monthLabelEn: '${_monthsEn[mIdx]} $year',
      hasData: hasData,
      totalTransactions: monthTxs.length,
      activeTrackingDays: activeDays.length,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      netSavings: netSavings,
      savingsRatePercent: savingsRatePercent,
      topCategory: topCategory,
      topCategoryAmount: topCategoryAmount,
      topCategorySharePercent: topCategorySharePercent,
      biggestExpenseAmount: biggestExpenseAmount,
      biggestExpenseDescription: biggestExpenseDesc,
      dailyAverageExpense: dailyAverageExpense,
      personaTitleId: personaTitleId,
      personaTitleEn: personaTitleEn,
      personaEmoji: personaEmoji,
      personaTaglineId: personaTaglineId,
      personaTaglineEn: personaTaglineEn,
      healthReport: healthReport,
    );
  }

  static String formatWrappedShareText(
    MonthlyWrappedReport report, {
    required String Function(double) formatAmount,
    String appLanguage = 'id',
  }) {
    final isEn = appLanguage == 'en';
    final label = isEn ? report.monthLabelEn : report.monthLabelId;
    final persona = isEn ? report.personaTitleEn : report.personaTitleId;
    final status = isEn ? report.healthReport.statusEn : report.healthReport.statusId;

    final buffer = StringBuffer();
    buffer.writeln('✨ FinPal Wrapped — $label');
    buffer.writeln('${report.personaEmoji} Persona: $persona');
    buffer.writeln(
      '💚 ${isEn ? 'Financial Health Score' : 'Skor Kesehatan Finansial'}: ${report.healthReport.score}/100 ($status)',
    );
    buffer.writeln('• ${isEn ? 'Income' : 'Pemasukan'}: ${formatAmount(report.totalIncome)}');
    buffer.writeln('• ${isEn ? 'Expenses' : 'Pengeluaran'}: ${formatAmount(report.totalExpense)}');
    buffer.writeln('• ${isEn ? 'Net Savings' : 'Net Tabungan'}: ${formatAmount(report.netSavings)}');
    if (report.topCategory != '-') {
      buffer.writeln(
        '• ${isEn ? 'Top Category' : 'Kategori Terbesar'}: ${report.topCategory} (${formatAmount(report.topCategoryAmount)})',
      );
    }
    buffer.writeln(
      '• ${isEn ? 'Active Tracking Days' : 'Hari Aktif Mencatat'}: ${report.activeTrackingDays}',
    );
    return buffer.toString().trimRight();
  }
}
