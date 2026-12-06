import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/models/models.dart';
import 'package:gen_z_personal_finance_tracker/utils/vault_snapshot.dart';

void main() {
  group('VaultSnapshot serialization & backup parsing', () {
    test('round-trips v2 pretty JSON cleanly', () {
      final snap = VaultSnapshot(
        exportedAt: '2026-12-06T12:00:00Z',
        transactions: const [
          Transaction(
            id: 'tx-1',
            date: '2026-12-06',
            category: 'Food',
            amount: 55000,
            description: 'Bakso',
            type: 'expense',
          ),
        ],
        budgets: [
          Budget(id: 'b-1', category: 'Food', amount: 1500000, period: 'Desember 2026'),
        ],
        userAccounts: [
          FinAccount(id: 'bank', name: 'BCA', balance: 2000000),
        ],
        savingsGoals: [
          SavingsGoal(
            id: 'g-1',
            name: 'Laptop',
            targetAmount: 10000000,
            currentAmount: 2500000,
            history: [
              SavingsHistoryLog(id: 'h-1', amount: 500000, date: DateTime(2026, 12, 1)),
            ],
          ),
        ],
        currentSavings: 2500000,
        appLanguage: 'id',
        appCurrency: 'IDR',
      );

      final jsonStr = snap.toPrettyJson();
      final parsed = VaultSnapshot.parseBackupInput(jsonStr);

      expect(parsed.schemaVersion, VaultSnapshot.currentSchemaVersion);
      expect(parsed.transactions.length, 1);
      expect(parsed.transactions.first.amount, 55000.0);
      expect(parsed.budgets.length, 1);
      expect(parsed.savingsGoals.first.history.length, 1);
      expect(parsed.currentSavings, 2500000.0);
    });

    test('parses legacy v1 Base64 backup strings cleanly', () {
      final legacyMap = {
        'transactions': [
          {
            'id': 'legacy-1',
            'date': '2026-06-15',
            'category': 'Transport',
            'amount': 25000,
            'description': 'Ojek',
            'type': 'expense',
          }
        ],
        'budgets': [],
        'cash': 100000,
        'bank': 500000,
        'ewallet': 50000,
      };
      final base64Str = base64Encode(utf8.encode(jsonEncode(legacyMap)));

      final parsed = VaultSnapshot.parseBackupInput(base64Str);
      expect(parsed.schemaVersion, 1);
      expect(parsed.transactions.length, 1);
      expect(parsed.transactions.first.id, 'legacy-1');
      expect(parsed.cashBalance, 100000.0);
    });

    test('throws FormatException on invalid or unrecognized backup payloads', () {
      expect(() => VaultSnapshot.parseBackupInput(''), throwsFormatException);
      expect(() => VaultSnapshot.parseBackupInput('not-valid-base64!!!'), throwsFormatException);
      expect(() => VaultSnapshot.parseBackupInput('{"unrelated":true}'), throwsFormatException);
    });
  });

  group('VaultMergeEngine', () {
    test('merge strategy deduplicates transactions, budgets, savings history, and accounts', () {
      final local = VaultSnapshot(
        exportedAt: '2026-12-06T12:00:00Z',
        transactions: const [
          Transaction(id: 'tx-shared', date: '2026-12-05', category: 'Food', amount: 30000, description: 'Local Edit', type: 'expense'),
          Transaction(id: 'tx-local', date: '2026-12-06', category: 'Tech', amount: 90000, description: 'Kabel', type: 'expense'),
        ],
        budgets: [
          Budget(id: 'b-local', category: 'Food', amount: 1200000, period: 'Desember 2026'),
        ],
        savingsGoals: [
          SavingsGoal(
            id: 'g-1',
            name: 'Dana Darurat',
            targetAmount: 10000000,
            currentAmount: 1500000,
            history: [
              SavingsHistoryLog(id: 'h-1', amount: 500000, date: DateTime(2026, 12, 1)),
              SavingsHistoryLog(id: 'h-local', amount: 1000000, date: DateTime(2026, 12, 6)),
            ],
          ),
        ],
        userAccounts: [
          FinAccount(id: 'bank', name: 'BCA Lokal', balance: 1000000),
        ],
        hutangPiutang: const [
          {'id': 'hp-local', 'friend': 'Raka', 'amount': 50000.0},
        ],
      );

      final remote = VaultSnapshot(
        exportedAt: '2026-12-05T12:00:00Z',
        transactions: const [
          Transaction(id: 'tx-shared', date: '2026-12-05', category: 'Food', amount: 25000, description: 'Cloud Old', type: 'expense'),
          Transaction(id: 'tx-cloud', date: '2026-12-04', category: 'Shopping', amount: 120000, description: 'Sabun', type: 'expense'),
        ],
        budgets: [
          Budget(id: 'b-remote', category: 'food', amount: 1000000, period: 'desember 2026'),
          Budget(id: 'b-transport', category: 'Transport', amount: 500000, period: 'Desember 2026'),
        ],
        savingsGoals: [
          SavingsGoal(
            id: 'g-1',
            name: 'Dana Darurat',
            targetAmount: 10000000,
            currentAmount: 1000000,
            history: [
              SavingsHistoryLog(id: 'h-1', amount: 500000, date: DateTime(2026, 12, 1)),
              SavingsHistoryLog(id: 'h-cloud', amount: 500000, date: DateTime(2026, 12, 3)),
            ],
          ),
        ],
        userAccounts: [
          FinAccount(id: 'bank', name: 'BCA Cloud', balance: 900000),
          FinAccount(id: 'cash', name: 'Dompet', balance: 200000),
        ],
        hutangPiutang: const [
          {'id': 'hp-cloud', 'friend': 'Sinta', 'amount': 75000.0},
        ],
      );

      final merged = VaultMergeEngine.resolve(
        local: local,
        remote: remote,
        strategy: VaultMergeStrategy.merge,
      );

      expect(merged.transactions.length, 3);
      expect(merged.transactions.firstWhere((t) => t.id == 'tx-shared').description, 'Local Edit');
      expect(merged.budgets.length, 2); // Food deduped across case-insensitive category+period
      expect(merged.savingsGoals.single.history.length, 3);
      expect(merged.savingsGoals.single.currentAmount, 1500000.0);
      expect(merged.userAccounts.length, 2);
      expect(merged.hutangPiutang.length, 2);
    });

    test('useCloud and overwriteCloud return exact target snapshot', () {
      const local = VaultSnapshot(exportedAt: '2026-12-06', appLanguage: 'id');
      const remote = VaultSnapshot(exportedAt: '2026-12-05', appLanguage: 'en');

      expect(
        VaultMergeEngine.resolve(local: local, remote: remote, strategy: VaultMergeStrategy.useCloud).appLanguage,
        'en',
      );
      expect(
        VaultMergeEngine.resolve(local: local, remote: remote, strategy: VaultMergeStrategy.overwriteCloud).appLanguage,
        'id',
      );
    });
  });
}
