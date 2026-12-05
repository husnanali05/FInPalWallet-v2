import 'dart:math' as math;

import '../models/savings.dart';
import '../models/transaction.dart';

/// Evaluates daily spending alerts while guarding against unconfigured (0) limits.
class SpendingAlertEvaluator {
  SpendingAlertEvaluator._();

  static String? evaluate({
    required double todayExpenses,
    required double dailyLimit,
    required double dailySpendingGoal,
    required bool showWarningThreshold,
    required double warningThresholdPercent,
    required String Function(double) formatAmount,
  }) {
    if (dailyLimit > 0 && todayExpenses > dailyLimit) {
      return '🚨 Daily limit exceeded! Spent ${formatAmount(todayExpenses)} of ${formatAmount(dailyLimit)} limit.';
    }
    if (dailySpendingGoal > 0 && todayExpenses > dailySpendingGoal) {
      return '⚠️ Spending goal breached! ${formatAmount(todayExpenses)} spent vs ${formatAmount(dailySpendingGoal)} goal.';
    }
    if (showWarningThreshold &&
        dailySpendingGoal > 0 &&
        warningThresholdPercent > 0 &&
        todayExpenses >= dailySpendingGoal * (warningThresholdPercent / 100)) {
      final remaining = math.max(0.0, dailySpendingGoal - todayExpenses);
      return '💡 ${warningThresholdPercent.toInt()}% of daily goal reached. ${formatAmount(remaining)} remaining.';
    }
    return null;
  }
}

/// Keeps `currentSavings` synchronized symmetrically across add, update, and delete.
class SavingsSyncCalculator {
  SavingsSyncCalculator._();

  static bool contributesToSavings(Transaction tx) => tx.type == 'income';

  static double onAdd(double currentSavings, Transaction tx) {
    if (!contributesToSavings(tx)) return currentSavings;
    return math.max(0.0, currentSavings + tx.amount);
  }

  static double onDelete(double currentSavings, Transaction tx) {
    if (!contributesToSavings(tx)) return currentSavings;
    return math.max(0.0, currentSavings - tx.amount);
  }

  static double onUpdate(
    double currentSavings,
    Transaction oldTx,
    Transaction newTx,
  ) {
    final afterRemove = onDelete(currentSavings, oldTx);
    return onAdd(afterRemove, newTx);
  }
}

/// Consistent monthly metrics payload sent to the AI Critique endpoint.
class CritiqueMetrics {
  final String topCategory;
  final double topCategoryAmount;
  final double totalMonthlyExpenses;
  final int daysSinceLastSaving;

  const CritiqueMetrics({
    required this.topCategory,
    required this.topCategoryAmount,
    required this.totalMonthlyExpenses,
    required this.daysSinceLastSaving,
  });
}

/// Computes consistent same-window monthly metrics and actual savings recency.
class CritiqueMetricsCalculator {
  CritiqueMetricsCalculator._();

  static CritiqueMetrics compute({
    required List<Transaction> transactions,
    required List<SavingsGoal> savingsGoals,
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final monthPrefix =
        '${refNow.year.toString().padLeft(4, '0')}-${refNow.month.toString().padLeft(2, '0')}';

    double totalMonthlyExpenses = 0.0;
    final Map<String, double> categoriesMap = {};

    for (final tx in transactions) {
      if (tx.type == 'expense' &&
          !tx.excludeFromReports &&
          tx.date.startsWith(monthPrefix)) {
        totalMonthlyExpenses += tx.amount;
        categoriesMap[tx.category] =
            (categoriesMap[tx.category] ?? 0.0) + tx.amount;
      }
    }

    String topCategory = 'None';
    double topCategoryAmount = 0.0;
    categoriesMap.forEach((key, value) {
      if (value > topCategoryAmount) {
        topCategory = key;
        topCategoryAmount = value;
      }
    });

    DateTime? latestSavingDate;
    for (final goal in savingsGoals) {
      for (final log in goal.history) {
        if (log.amount > 0 &&
            (latestSavingDate == null || log.date.isAfter(latestSavingDate))) {
          latestSavingDate = log.date;
        }
      }
    }

    if (latestSavingDate == null) {
      for (final tx in transactions) {
        if (tx.category.toLowerCase() == 'savings') {
          final parsed = DateTime.tryParse(tx.date);
          if (parsed != null &&
              (latestSavingDate == null || parsed.isAfter(latestSavingDate))) {
            latestSavingDate = parsed;
          }
        }
      }
    }

    int daysSinceLastSaving = 0;
    if (latestSavingDate != null) {
      final refDay = DateTime(refNow.year, refNow.month, refNow.day);
      final saveDay = DateTime(
        latestSavingDate.year,
        latestSavingDate.month,
        latestSavingDate.day,
      );
      daysSinceLastSaving = math.max(0, refDay.difference(saveDay).inDays);
    }

    return CritiqueMetrics(
      topCategory: topCategory,
      topCategoryAmount: topCategoryAmount,
      totalMonthlyExpenses: totalMonthlyExpenses,
      daysSinceLastSaving: daysSinceLastSaving,
    );
  }
}
