import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/models/savings.dart';
import 'package:gen_z_personal_finance_tracker/models/transaction.dart';
import 'package:gen_z_personal_finance_tracker/screens/finpal_wrapped_screen.dart';
import 'package:gen_z_personal_finance_tracker/utils/financial_health_calculator.dart';
import 'package:gen_z_personal_finance_tracker/utils/formatters.dart';

void main() {
  setUp(() {
    globalAppCurrency = 'IDR';
  });

  group('FinancialHealthCalculator', () {
    test('handles empty 0-transaction user safely without NaN/Infinity or false red status', () {
      final report = FinancialHealthCalculator.computeHealthScore(
        transactions: const [],
        budgets: const [],
        hutangPiutang: const [],
        totalAssets: 0,
        currentSavings: 0,
        month: DateTime(2026, 12, 1),
      );

      expect(report.hasActivity, isFalse);
      expect(report.score, 0);
      expect(report.grade, '-');
      expect(report.statusId, 'Belum Ada Data');
      expect(report.savingsRatePercent.isFinite, isTrue);
      expect(report.savingsRatePercent, 0.0);
      expect(report.pillars.length, 4);

      final wrapped = FinancialHealthCalculator.computeMonthlyWrapped(
        transactions: const [],
        targetMonth: DateTime(2026, 12, 1),
      );
      expect(wrapped.hasData, isFalse);
      expect(wrapped.dailyAverageExpense, 0.0);
      expect(wrapped.topCategorySharePercent, 0.0);
      expect(wrapped.personaTitleId, 'Fresh Starter');
    });

    test('computes Grade A (80+) for disciplined surplus, on-budget, zero-debt user', () {
      final txs = <Transaction>[
        const Transaction(
          id: 'tx-inc',
          date: '2026-12-01',
          category: 'Income',
          amount: 10000000,
          description: 'Gaji Desember',
          type: 'income',
        ),
        for (int day = 2; day <= 11; day++)
          Transaction(
            id: 'tx-exp-$day',
            date: '2026-12-${day.toString().padLeft(2, '0')}',
            category: 'Food',
            amount: 500000,
            description: 'Makan & Harian $day',
            type: 'expense',
          ),
      ];
      final budgets = [
        Budget(id: 'b-food', category: 'Food', amount: 6000000, period: 'Desember 2026'),
      ];

      final report = FinancialHealthCalculator.computeHealthScore(
        transactions: txs,
        budgets: budgets,
        hutangPiutang: const [],
        totalAssets: 8000000,
        currentSavings: 5000000,
        month: DateTime(2026, 12, 1),
      );

      final pillarSum = report.pillars.fold<int>(0, (sum, p) => sum + p.score);
      expect(report.hasActivity, isTrue);
      expect(report.score, pillarSum);
      expect(report.score, greaterThanOrEqualTo(80));
      expect(report.grade, 'A');
      expect(report.savingsRatePercent, closeTo(50.0, 0.01));
    });

    test('computes low Grade D when user runs heavy deficit, over-budget, and unpaid debt', () {
      final txs = <Transaction>[
        const Transaction(
          id: 'tx-inc',
          date: '2026-12-01',
          category: 'Income',
          amount: 2000000,
          description: 'Freelance',
          type: 'income',
        ),
        const Transaction(
          id: 'tx-exp',
          date: '2026-12-03',
          category: 'Shopping',
          amount: 4000000,
          description: 'Belanja Gadget',
          type: 'expense',
        ),
      ];
      final budgets = [
        Budget(id: 'b-shop', category: 'Shopping', amount: 1000000, period: 'Desember 2026'),
      ];
      final debts = [
        {
          'id': 'hp-1',
          'friend': 'Budi',
          'amount': 3000000,
          'type': 'hutang',
          'lunas': false,
        },
      ];

      final report = FinancialHealthCalculator.computeHealthScore(
        transactions: txs,
        budgets: budgets,
        hutangPiutang: debts,
        totalAssets: 0,
        currentSavings: 0,
        month: DateTime(2026, 12, 1),
      );

      expect(report.hasActivity, isTrue);
      expect(report.score, lessThan(45));
      expect(report.grade, 'D');
    });

    test('expense-only user (income=0, expense>0) produces finite values with zero division-by-zero', () {
      final report = FinancialHealthCalculator.computeHealthScore(
        transactions: const [
          Transaction(
            id: 'tx-only-exp',
            date: '2026-12-05',
            category: 'Food',
            amount: 75000,
            description: 'Sate',
            type: 'expense',
          ),
        ],
        month: DateTime(2026, 12, 1),
      );

      expect(report.hasActivity, isTrue);
      expect(report.savingsRatePercent.isFinite, isTrue);
      expect(report.savingsRatePercent, 0.0);
      expect(report.score, inInclusiveRange(0, 100));
    });

    test('computeMonthlyWrapped isolates target month, ignores excluded/transfers, and formats share text', () {
      final wrapped = FinancialHealthCalculator.computeMonthlyWrapped(
        targetMonth: DateTime(2026, 12, 1),
        transactions: const [
          Transaction(
            id: 'nov-tx',
            date: '2026-11-30',
            category: 'Food',
            amount: 999999,
            description: 'Bulan lalu',
            type: 'expense',
          ),
          Transaction(
            id: 'dec-transfer',
            date: '2026-12-02',
            category: 'Transfer',
            amount: 5000000,
            description: 'Pindah Saldo',
            type: 'transfer',
          ),
          Transaction(
            id: 'dec-excluded',
            date: '2026-12-03',
            category: 'Others',
            amount: 4000000,
            description: 'Penyesuaian Saldo',
            type: 'expense',
            excludeFromReports: true,
          ),
          Transaction(
            id: 'dec-inc',
            date: '2026-12-01',
            category: 'Income',
            amount: 4000000,
            description: 'Gaji',
            type: 'income',
          ),
          Transaction(
            id: 'dec-food-1',
            date: '2026-12-04',
            category: 'Food',
            amount: 1500000,
            description: 'Makan Ramen Bareng',
            type: 'expense',
          ),
          Transaction(
            id: 'dec-trans',
            date: '2026-12-05',
            category: 'Transport',
            amount: 500000,
            description: 'Bensin',
            type: 'expense',
          ),
        ],
      );

      expect(wrapped.year, 2026);
      expect(wrapped.month, 12);
      expect(wrapped.monthLabelId, 'Desember 2026');
      expect(wrapped.totalTransactions, 3);
      expect(wrapped.activeTrackingDays, 3);
      expect(wrapped.totalIncome, 4000000);
      expect(wrapped.totalExpense, 2000000);
      expect(wrapped.netSavings, 2000000);
      expect(wrapped.topCategory, 'Food');
      expect(wrapped.topCategoryAmount, 1500000);
      expect(wrapped.topCategorySharePercent, closeTo(75.0, 0.01));
      expect(wrapped.biggestExpenseAmount, 1500000);
      expect(wrapped.biggestExpenseDescription, 'Makan Ramen Bareng');
      expect(wrapped.personaTitleId, 'Master Saver');

      final shareText = FinancialHealthCalculator.formatWrappedShareText(
        wrapped,
        formatAmount: formatFullRupiah,
      );
      expect(shareText, contains('FinPal Wrapped — Desember 2026'));
      expect(shareText, contains('Master Saver'));
      expect(shareText, contains('Food'));
    });
  });

  group('FinPalWrappedScreen Widget Tests', () {
    testWidgets('renders cleanly on mobile 375x812 for empty and active users and switches months',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: FinPalWrappedScreen(
            isDark: true,
            appLanguage: 'id',
            initialMonth: DateTime(2026, 12, 1),
            transactions: const [
              Transaction(
                id: 'tx-1',
                date: '2026-12-02',
                category: 'Income',
                amount: 3000000,
                description: 'Gaji',
                type: 'income',
              ),
              Transaction(
                id: 'tx-2',
                date: '2026-12-03',
                category: 'Food',
                amount: 600000,
                description: 'Kopi & Makan Malam Panjang Banget Deskripsinya Untuk Tes Ellipsis',
                type: 'expense',
              ),
            ],
            budgets: [
              Budget(id: 'b-1', category: 'Food', amount: 1500000, period: 'Desember 2026'),
            ],
            hutangPiutang: const [],
            totalAssets: 2400000,
            currentSavings: 2400000,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('FINPAL WRAPPED'), findsOneWidget);
      expect(find.text('Desember 2026'), findsNWidgets(2));
      expect(find.textContaining('Master Saver'), findsOneWidget);
      expect(find.byKey(const ValueKey('wrapped_download_png_btn')), findsOneWidget);

      // Navigate back to previous month (no data -> Fresh Starter empty state)
      await tester.tap(find.byKey(const ValueKey('wrapped_prev_month')));
      await tester.pumpAndSettle();

      expect(find.text('November 2026'), findsNWidgets(2));
      expect(find.textContaining('Fresh Starter'), findsOneWidget);
      expect(find.textContaining('Belum Ada Data'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
