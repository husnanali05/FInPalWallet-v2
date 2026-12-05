import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/models/models.dart';
import 'package:gen_z_personal_finance_tracker/utils/finance_calculators.dart';

void main() {
  group('SpendingAlertEvaluator (ERR-004 regression)', () {
    String fmt(double v) => 'Rp ${v.toInt()}';

    test('returns null when dailyLimit and dailySpendingGoal are unconfigured (0)', () {
      final msg = SpendingAlertEvaluator.evaluate(
        todayExpenses: 50000,
        dailyLimit: 0,
        dailySpendingGoal: 0,
        showWarningThreshold: true,
        warningThresholdPercent: 80,
        formatAmount: fmt,
      );
      expect(msg, isNull);
    });

    test('triggers daily limit exceeded alert only when dailyLimit > 0', () {
      final msg = SpendingAlertEvaluator.evaluate(
        todayExpenses: 120000,
        dailyLimit: 100000,
        dailySpendingGoal: 0,
        showWarningThreshold: true,
        warningThresholdPercent: 80,
        formatAmount: fmt,
      );
      expect(msg, isNotNull);
      expect(msg, contains('Daily limit exceeded'));
    });

    test('triggers threshold warning when dailySpendingGoal > 0 and threshold reached', () {
      final msg = SpendingAlertEvaluator.evaluate(
        todayExpenses: 85000,
        dailyLimit: 0,
        dailySpendingGoal: 100000,
        showWarningThreshold: true,
        warningThresholdPercent: 80,
        formatAmount: fmt,
      );
      expect(msg, isNotNull);
      expect(msg, contains('80% of daily goal reached'));
    });
  });

  group('SavingsSyncCalculator (ERR-006 regression)', () {
    test('keeps currentSavings synchronized across add, update, type flip, and delete', () {
      double savings = 0.0;
      const salary = Transaction(
        id: 'tx-1',
        date: '2026-12-06',
        category: 'Income',
        amount: 5000000,
        description: 'Gaji',
        type: 'income',
      );

      savings = SavingsSyncCalculator.onAdd(savings, salary);
      expect(savings, 5000000.0);

      const updatedSalary = Transaction(
        id: 'tx-1',
        date: '2026-12-06',
        category: 'Income',
        amount: 4500000,
        description: 'Gaji Koreksi',
        type: 'income',
      );
      savings = SavingsSyncCalculator.onUpdate(savings, salary, updatedSalary);
      expect(savings, 4500000.0);

      const flippedToExpense = Transaction(
        id: 'tx-1',
        date: '2026-12-06',
        category: 'Food',
        amount: 50000,
        description: 'Koreksi Pengeluaran',
        type: 'expense',
      );
      savings = SavingsSyncCalculator.onUpdate(savings, updatedSalary, flippedToExpense);
      expect(savings, 0.0);

      // Adding income again and deleting it symmetrically returns to 0
      savings = SavingsSyncCalculator.onAdd(savings, salary);
      expect(savings, 5000000.0);
      savings = SavingsSyncCalculator.onDelete(savings, salary);
      expect(savings, 0.0);
    });
  });

  group('CritiqueMetricsCalculator (ERR-009 regression)', () {
    test('computes same-month topCategory & expenses and real daysSinceLastSaving', () {
      final now = DateTime(2026, 12, 6);
      final txs = [
        const Transaction(
          id: '1',
          date: '2026-12-05',
          category: 'Food',
          amount: 120000,
          description: 'Makan',
          type: 'expense',
        ),
        const Transaction(
          id: '2',
          date: '2026-12-06',
          category: 'Transport',
          amount: 50000,
          description: 'Gojek',
          type: 'expense',
        ),
        const Transaction(
          id: '3',
          date: '2026-11-20',
          category: 'Tech',
          amount: 9000000,
          description: 'Old month laptop',
          type: 'expense',
        ),
      ];

      final goals = [
        SavingsGoal(
          id: 'g-1',
          name: 'Dana Darurat',
          targetAmount: 10000000,
          currentAmount: 1000000,
          history: [
            SavingsHistoryLog(
              id: 'h-1',
              amount: 500000,
              date: DateTime(2026, 12, 2),
            ),
          ],
        ),
      ];

      final metrics = CritiqueMetricsCalculator.compute(
        transactions: txs,
        savingsGoals: goals,
        now: now,
      );

      expect(metrics.totalMonthlyExpenses, 170000.0);
      expect(metrics.topCategory, 'Food');
      expect(metrics.topCategoryAmount, 120000.0);
      expect(metrics.daysSinceLastSaving, 4);
    });
  });
}
