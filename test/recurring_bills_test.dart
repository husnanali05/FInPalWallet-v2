import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/models/account.dart';
import 'package:gen_z_personal_finance_tracker/models/recurring_rule.dart';
import 'package:gen_z_personal_finance_tracker/models/transaction.dart';
import 'package:gen_z_personal_finance_tracker/screens/recurring_bills_screen.dart';
import 'package:gen_z_personal_finance_tracker/utils/formatters.dart';
import 'package:gen_z_personal_finance_tracker/utils/recurring_scheduler.dart';
import 'package:gen_z_personal_finance_tracker/utils/vault_snapshot.dart';

void main() {
  setUp(() {
    globalAppCurrency = 'IDR';
  });

  group('RecurringScheduler date rollover & edge cases', () {
    test('monthly anchorDay=31 rolls over across 28/29/30-day months without permanent drift', () {
      var due = DateTime(2026, 1, 31);

      due = RecurringScheduler.computeNextDueDate(
        currentDue: due,
        frequency: RecurringFrequency.monthly,
        anchorDay: 31,
      );
      expect(RecurringScheduler.formatLocalDate(due), '2026-02-28');

      due = RecurringScheduler.computeNextDueDate(
        currentDue: due,
        frequency: RecurringFrequency.monthly,
        anchorDay: 31,
      );
      expect(RecurringScheduler.formatLocalDate(due), '2026-03-31');

      due = RecurringScheduler.computeNextDueDate(
        currentDue: due,
        frequency: RecurringFrequency.monthly,
        anchorDay: 31,
      );
      expect(RecurringScheduler.formatLocalDate(due), '2026-04-30');

      due = RecurringScheduler.computeNextDueDate(
        currentDue: due,
        frequency: RecurringFrequency.monthly,
        anchorDay: 31,
      );
      expect(RecurringScheduler.formatLocalDate(due), '2026-05-31');
    });

    test('leap-year Feb 29 behaves accurately for monthly and yearly schedules', () {
      // Monthly anchorDay=31 in leap year 2028
      final feb2028 = RecurringScheduler.computeNextDueDate(
        currentDue: DateTime(2028, 1, 31),
        frequency: RecurringFrequency.monthly,
        anchorDay: 31,
      );
      expect(RecurringScheduler.formatLocalDate(feb2028), '2028-02-29');

      final mar2028 = RecurringScheduler.computeNextDueDate(
        currentDue: feb2028,
        frequency: RecurringFrequency.monthly,
        anchorDay: 31,
      );
      expect(RecurringScheduler.formatLocalDate(mar2028), '2028-03-31');

      // Yearly anchorDay=29 from 2024-02-29 -> 2025-02-28 -> ... -> 2028-02-29
      final yr2025 = RecurringScheduler.computeNextDueDate(
        currentDue: DateTime(2024, 2, 29),
        frequency: RecurringFrequency.yearly,
        anchorDay: 29,
      );
      expect(RecurringScheduler.formatLocalDate(yr2025), '2025-02-28');

      final yr2028 = RecurringScheduler.computeNextDueDate(
        currentDue: DateTime(2027, 2, 28),
        frequency: RecurringFrequency.yearly,
        anchorDay: 29,
      );
      expect(RecurringScheduler.formatLocalDate(yr2028), '2028-02-29');
    });

    test('daily and weekly schedules advance cleanly', () {
      final dailyNext = RecurringScheduler.computeNextDueDate(
        currentDue: DateTime(2026, 12, 31),
        frequency: RecurringFrequency.daily,
        anchorDay: 31,
      );
      expect(RecurringScheduler.formatLocalDate(dailyNext), '2027-01-01');

      final weeklyNext = RecurringScheduler.computeNextDueDate(
        currentDue: DateTime(2026, 12, 28),
        frequency: RecurringFrequency.weekly,
        anchorDay: 28,
      );
      expect(RecurringScheduler.formatLocalDate(weeklyNext), '2027-01-04');
    });
  });

  group('RecurringScheduler anti-duplication & manual pay', () {
    test('processDueRules catches up missed cycles and prevents duplicate generation on re-run', () {
      const rule = RecurringRule(
        id: 'rec-kos',
        title: 'Bayar Kos',
        amount: 1500000,
        category: 'Others',
        type: 'expense',
        accountId: 'bank',
        frequency: RecurringFrequency.monthly,
        anchorDay: 31,
        startDate: '2026-01-31',
        nextDueDate: '2026-01-31',
        autoCreate: true,
        isActive: true,
      );

      final firstRun = RecurringScheduler.processDueRules(
        rules: const [rule],
        existingTransactions: const [],
        now: DateTime(2026, 3, 31),
        defaultAccountId: 'bank',
      );

      expect(firstRun.generatedTransactions.length, 3); // Jan 31, Feb 28, Mar 31
      expect(firstRun.generatedTransactions.map((t) => t.date).toList(), [
        '2026-01-31',
        '2026-02-28',
        '2026-03-31',
      ]);
      expect(firstRun.updatedRules.first.nextDueDate, '2026-04-30');
      expect(firstRun.updatedRules.first.lastGeneratedDate, '2026-03-31');

      // Second run on the same day must produce 0 transactions
      final secondRun = RecurringScheduler.processDueRules(
        rules: firstRun.updatedRules,
        existingTransactions: firstRun.generatedTransactions,
        now: DateTime(2026, 3, 31),
        defaultAccountId: 'bank',
      );
      expect(secondRun.generatedTransactions, isEmpty);

      // Even if a rule somehow still pointed to 2026-03-31 while tx already exists, deterministic ID prevents dup
      final dupCheck = RecurringScheduler.processDueRules(
        rules: [rule.copyWith(nextDueDate: '2026-03-31', clearLastGeneratedDate: true)],
        existingTransactions: firstRun.generatedTransactions,
        now: DateTime(2026, 3, 31),
        defaultAccountId: 'bank',
      );
      expect(dupCheck.generatedTransactions, isEmpty);
      expect(dupCheck.updatedRules.first.nextDueDate, '2026-04-30');
    });

    test('inactive and autoCreate=false rules are not auto-generated', () {
      const pausedRule = RecurringRule(
        id: 'rec-paused',
        title: 'Gym',
        amount: 300000,
        category: 'Health',
        type: 'expense',
        frequency: RecurringFrequency.monthly,
        anchorDay: 1,
        startDate: '2026-01-01',
        nextDueDate: '2026-01-01',
        isActive: false,
      );
      const manualReminderRule = RecurringRule(
        id: 'rec-manual',
        title: 'Listrik',
        amount: 250000,
        category: 'Others',
        type: 'expense',
        frequency: RecurringFrequency.monthly,
        anchorDay: 5,
        startDate: '2026-02-05',
        nextDueDate: '2026-02-05',
        autoCreate: false,
        isActive: true,
      );

      final res = RecurringScheduler.processDueRules(
        rules: const [pausedRule, manualReminderRule],
        existingTransactions: const [],
        now: DateTime(2026, 2, 10),
      );
      expect(res.generatedTransactions, isEmpty);
      expect(res.updatedRules[0].nextDueDate, '2026-01-01');
      expect(res.updatedRules[1].nextDueDate, '2026-02-05');
    });

    test('payOrRecordNow records deterministic tx once and advances nextDueDate', () {
      const wifiRule = RecurringRule(
        id: 'rec-wifi',
        title: 'WiFi Biznet',
        amount: 350000,
        category: 'Tech',
        type: 'expense',
        accountId: 'bank',
        frequency: RecurringFrequency.monthly,
        anchorDay: 10,
        startDate: '2026-12-10',
        nextDueDate: '2026-12-10',
        autoCreate: false,
      );

      final paid = RecurringScheduler.payOrRecordNow(
        rule: wifiRule,
        existingTransactions: const [],
        now: DateTime(2026, 12, 7, 19, 30),
      );
      expect(paid.created, isTrue);
      expect(paid.generatedTransaction, isNotNull);
      expect(paid.generatedTransaction!.id, 'tx-rec-rec-wifi-2026-12-10');
      expect(paid.generatedTransaction!.amount, 350000);
      expect(paid.updatedRule.nextDueDate, '2027-01-10');

      // Re-invoking on an un-updated rule while tx exists prevents duplicate tx
      final retry = RecurringScheduler.payOrRecordNow(
        rule: wifiRule,
        existingTransactions: [paid.generatedTransaction!],
        now: DateTime(2026, 12, 7, 19, 35),
      );
      expect(retry.created, isFalse);
      expect(retry.generatedTransaction, isNull);
    });

    test('getUpcomingReminders sorts overdue/today/within-window accurately', () {
      final alerts = RecurringScheduler.getUpcomingReminders(
        now: DateTime(2026, 12, 7),
        rules: const [
          RecurringRule(
            id: 'far',
            title: 'Far Bill',
            amount: 100000,
            category: 'Others',
            type: 'expense',
            frequency: RecurringFrequency.monthly,
            anchorDay: 20,
            startDate: '2026-12-20',
            nextDueDate: '2026-12-20',
            remindDaysBefore: 3,
          ),
          RecurringRule(
            id: 'soon',
            title: 'Soon Bill',
            amount: 200000,
            category: 'Others',
            type: 'expense',
            frequency: RecurringFrequency.monthly,
            anchorDay: 9,
            startDate: '2026-12-09',
            nextDueDate: '2026-12-09',
            remindDaysBefore: 3,
          ),
          RecurringRule(
            id: 'overdue',
            title: 'Overdue Bill',
            amount: 500000,
            category: 'Others',
            type: 'expense',
            frequency: RecurringFrequency.monthly,
            anchorDay: 5,
            startDate: '2026-12-05',
            nextDueDate: '2026-12-05',
            remindDaysBefore: 3,
          ),
        ],
      );

      expect(alerts.map((a) => a.rule.id).toList(), ['overdue', 'soon']);
      expect(alerts.first.isOverdue, isTrue);
      expect(alerts.first.daysUntilDue, -2);
      expect(alerts.last.daysUntilDue, 2);
    });

    test('VaultSnapshot & VaultMergeEngine keep furthest nextDueDate for recurringRules', () {
      const localRule = RecurringRule(
        id: 'rec-1',
        title: 'Spotify',
        amount: 55000,
        category: 'Entertainment',
        type: 'expense',
        frequency: RecurringFrequency.monthly,
        anchorDay: 15,
        startDate: '2026-10-15',
        nextDueDate: '2027-01-15',
        lastGeneratedDate: '2026-12-15',
      );
      const remoteOlderRule = RecurringRule(
        id: 'rec-1',
        title: 'Spotify',
        amount: 55000,
        category: 'Entertainment',
        type: 'expense',
        frequency: RecurringFrequency.monthly,
        anchorDay: 15,
        startDate: '2026-10-15',
        nextDueDate: '2026-12-15',
        lastGeneratedDate: '2026-11-15',
      );

      const snap = VaultSnapshot(
        exportedAt: '2026-12-07T00:00:00Z',
        recurringRules: [localRule],
      );
      final roundTrip = VaultSnapshot.parseBackupInput(snap.toPrettyJson());
      expect(roundTrip.recurringRules.length, 1);
      expect(roundTrip.recurringRules.first.nextDueDate, '2027-01-15');

      final merged = VaultMergeEngine.resolve(
        local: snap,
        remote: const VaultSnapshot(
          exportedAt: '2026-12-06T00:00:00Z',
          recurringRules: [remoteOlderRule],
        ),
        strategy: VaultMergeStrategy.merge,
      );
      expect(merged.recurringRules.length, 1);
      expect(merged.recurringRules.first.nextDueDate, '2027-01-15');
    });
  });

  group('RecurringBillsScreen Widget Tests', () {
    testWidgets('adds a new recurring rule and records payment cleanly on 375x812',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      List<RecurringRule> updatedRules = [];
      Transaction? recordedTx;

      await tester.pumpWidget(
        MaterialApp(
          home: RecurringBillsScreen(
            isDark: true,
            appLanguage: 'id',
            initialRules: const [],
            userAccounts: [
              FinAccount(id: 'bank', name: 'Bank BCA', balance: 1000000, emoji: '🏦'),
            ],
            userCategories: const [
              {'key': 'Tech', 'name': 'Teknologi', 'type': 'expense', 'emoji': '💻'},
            ],
            existingTransactions: const [],
            onRulesChanged: (rules) => updatedRules = rules,
            onRecordTransaction: (tx) => recordedTx = tx,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('add_recurring_fab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('recurring_title_field')),
        'WiFi Rumah',
      );
      await tester.enterText(
        find.byKey(const ValueKey('recurring_amount_field')),
        '350k',
      );
      await tester.tap(find.byKey(const ValueKey('recurring_save_btn')));
      await tester.pumpAndSettle();

      expect(updatedRules.length, 1);
      expect(updatedRules.first.title, 'WiFi Rumah');
      expect(updatedRules.first.amount, 350000);
      expect(find.text('WiFi Rumah'), findsOneWidget);

      await tester.tap(find.text('Bayar / Catat'));
      await tester.pumpAndSettle();

      expect(recordedTx, isNotNull);
      expect(recordedTx!.amount, 350000);
      expect(recordedTx!.type, 'expense');
      expect(tester.takeException(), isNull);
    });
  });
}
