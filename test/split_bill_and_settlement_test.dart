import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/models/account.dart';
import 'package:gen_z_personal_finance_tracker/models/transaction.dart';
import 'package:gen_z_personal_finance_tracker/screens/hutang_piutang_screen.dart';
import 'package:gen_z_personal_finance_tracker/screens/split_bill_screen.dart';
import 'package:gen_z_personal_finance_tracker/utils/debt_settlement_engine.dart';
import 'package:gen_z_personal_finance_tracker/utils/formatters.dart';
import 'package:gen_z_personal_finance_tracker/utils/split_bill_calculator.dart';

void main() {
  setUp(() {
    globalAppCurrency = 'IDR';
  });

  group('SplitBillCalculator', () {
    test('equal split divides 100,000 among 3 without rounding drift', () {
      final result = SplitBillCalculator.calculate(
        const SplitBillInput(
          title: 'Kopi Kenangan',
          mode: SplitBillMode.equal,
          equalSubtotal: 100000,
          paidById: 'self',
          participants: [
            SplitBillParticipant(id: 'self', name: 'Kamu', isSelf: true),
            SplitBillParticipant(id: 'p-1', name: 'Budi'),
            SplitBillParticipant(id: 'p-2', name: 'Siti'),
          ],
        ),
      );

      expect(result.grandTotal, 100000);
      expect(result.shares.length, 3);
      expect(result.shares[0].finalShare, 33334);
      expect(result.shares[1].finalShare, 33333);
      expect(result.shares[2].finalShare, 33333);
      final sum = result.shares.fold<double>(0.0, (acc, s) => acc + s.finalShare);
      expect(sum, result.grandTotal);
    });

    test('by-item proportional split applies discount, service charge, and tax accurately', () {
      // Subtotal: Kamu 60k + Budi 40k = 100k
      // Discount 10k -> 90k
      // Service 5% of 90k = 4.5k
      // Tax 10% of (90k + 4.5k) = 9.45k -> Grand total = 103.95k = 103950
      final result = SplitBillCalculator.calculate(
        const SplitBillInput(
          title: 'Ramen Dinner',
          mode: SplitBillMode.byItem,
          equalSubtotal: 0,
          discountValue: 10000,
          discountIsPercent: false,
          servicePercent: 5,
          taxPercent: 10,
          paidById: 'self',
          participants: [
            SplitBillParticipant(id: 'self', name: 'Kamu', subtotal: 60000, isSelf: true),
            SplitBillParticipant(id: 'p-1', name: 'Budi', subtotal: 40000),
          ],
        ),
      );

      expect(result.subtotal, 100000);
      expect(result.discountAmount, 10000);
      expect(result.discountedSubtotal, 90000);
      expect(result.serviceChargeAmount, 4500);
      expect(result.taxAmount, 9450);
      expect(result.grandTotal, 103950);
      expect(result.shares[0].finalShare, 62370); // 60% of 103950
      expect(result.shares[1].finalShare, 41580); // 40% of 103950
      expect(
        result.shares.fold<double>(0.0, (acc, s) => acc + s.finalShare),
        result.grandTotal,
      );
    });

    test('percent discount clamps safely and handles empty participant list', () {
      final emptyResult = SplitBillCalculator.calculate(
        const SplitBillInput(
          title: 'Empty',
          mode: SplitBillMode.equal,
          equalSubtotal: 50000,
          participants: [],
          paidById: 'self',
        ),
      );
      expect(emptyResult.grandTotal, 0);
      expect(emptyResult.shares, isEmpty);

      final pctResult = SplitBillCalculator.calculate(
        const SplitBillInput(
          title: 'Promo 20%',
          mode: SplitBillMode.equal,
          equalSubtotal: 100000,
          discountValue: 20,
          discountIsPercent: true,
          paidById: 'self',
          participants: [
            SplitBillParticipant(id: 'self', name: 'Kamu', isSelf: true),
            SplitBillParticipant(id: 'p-1', name: 'Dina'),
          ],
        ),
      );
      expect(pctResult.discountAmount, 20000);
      expect(pctResult.grandTotal, 80000);
      expect(pctResult.shares[0].finalShare, 40000);
      expect(pctResult.shares[1].finalShare, 40000);
    });

    test('buildSavePayload generates piutang entries and fullBill wallet expense when user pays', () {
      final result = SplitBillCalculator.calculate(
        const SplitBillInput(
          title: 'Nongkrong Kopi',
          mode: SplitBillMode.equal,
          equalSubtotal: 300000,
          paidById: 'self',
          participants: [
            SplitBillParticipant(id: 'self', name: 'Kamu', isSelf: true),
            SplitBillParticipant(id: 'p-1', name: 'Raka'),
            SplitBillParticipant(id: 'p-2', name: 'Tari'),
          ],
        ),
      );

      final payload = SplitBillCalculator.buildSavePayload(
        result: result,
        expenseMode: SplitBillExpenseMode.fullBill,
        walletAccountId: 'bank',
        now: DateTime(2026, 12, 7, 20, 0),
      );

      expect(payload.debtEntries.length, 2);
      expect(payload.debtEntries[0]['type'], 'piutang');
      expect(payload.debtEntries[0]['friend'], 'Raka');
      expect(payload.debtEntries[0]['amount'], 100000);
      expect(payload.debtEntries[1]['friend'], 'Tari');
      expect(payload.debtEntries[1]['amount'], 100000);
      expect(payload.walletTransaction, isNotNull);
      expect(payload.walletTransaction!.type, 'expense');
      expect(payload.walletTransaction!.amount, 300000);
      expect(payload.walletTransaction!.accountId, 'bank');
    });

    test('buildSavePayload generates single hutang entry and no wallet tx when friend pays', () {
      final result = SplitBillCalculator.calculate(
        const SplitBillInput(
          title: 'Makan Malam',
          mode: SplitBillMode.equal,
          equalSubtotal: 200000,
          paidById: 'p-1',
          participants: [
            SplitBillParticipant(id: 'self', name: 'Kamu', isSelf: true),
            SplitBillParticipant(id: 'p-1', name: 'Raka'),
          ],
        ),
      );

      final payload = SplitBillCalculator.buildSavePayload(
        result: result,
        expenseMode: SplitBillExpenseMode.fullBill,
        walletAccountId: 'bank',
      );

      expect(payload.debtEntries.length, 1);
      expect(payload.debtEntries.first['type'], 'hutang');
      expect(payload.debtEntries.first['friend'], 'Raka');
      expect(payload.debtEntries.first['amount'], 100000);
      expect(payload.walletTransaction, isNull);
    });
  });

  group('DebtSettlementEngine & Wallet Balance Consistency', () {
    test('end-to-end split bill + settling piutang restores net self share accurately', () {
      final bankAcc = FinAccount(id: 'bank', name: 'Bank BCA', balance: 500000);
      final allAccounts = [bankAcc];
      final List<Transaction> txs = [];

      // 1. User pays full 300k bill from Bank BCA (500k -> 200k)
      final splitResult = SplitBillCalculator.calculate(
        const SplitBillInput(
          title: 'Ngopi Bareng',
          mode: SplitBillMode.equal,
          equalSubtotal: 300000,
          paidById: 'self',
          participants: [
            SplitBillParticipant(id: 'self', name: 'Kamu', isSelf: true),
            SplitBillParticipant(id: 'p-1', name: 'Budi'),
            SplitBillParticipant(id: 'p-2', name: 'Siti'),
          ],
        ),
      );
      final payload = SplitBillCalculator.buildSavePayload(
        result: splitResult,
        expenseMode: SplitBillExpenseMode.fullBill,
        walletAccountId: 'bank',
      );
      txs.add(payload.walletTransaction!);
      expect(
        DebtSettlementEngine.computeAccountBalance(
          account: bankAcc,
          transactions: txs,
          allAccounts: allAccounts,
        ),
        200000,
      );

      // 2. Budi settles 100k piutang to Bank BCA (200k -> 300k)
      final settle1 = DebtSettlementEngine.settle(
        item: payload.debtEntries[0],
        syncToWallet: true,
        accountId: 'bank',
        accountName: 'Bank BCA',
        now: DateTime(2026, 12, 7, 21, 0),
      );
      expect(settle1.changed, isTrue);
      expect(settle1.updatedItem['lunas'], isTrue);
      expect(settle1.transaction!.type, 'income');
      expect(settle1.transaction!.amount, 100000);
      txs.add(settle1.transaction!);
      expect(
        DebtSettlementEngine.computeAccountBalance(
          account: bankAcc,
          transactions: txs,
          allAccounts: allAccounts,
        ),
        300000,
      );

      // Idempotency: settling again should do nothing
      final doubleSettle = DebtSettlementEngine.settle(
        item: settle1.updatedItem,
        syncToWallet: true,
        accountId: 'bank',
      );
      expect(doubleSettle.changed, isFalse);
      expect(doubleSettle.transaction, isNull);

      // 3. Siti settles 100k piutang to Bank BCA (300k -> 400k, net outflow = 100k self share)
      final settle2 = DebtSettlementEngine.settle(
        item: payload.debtEntries[1],
        syncToWallet: true,
        accountId: 'bank',
        accountName: 'Bank BCA',
        now: DateTime(2026, 12, 7, 21, 5),
      );
      txs.add(settle2.transaction!);
      expect(
        DebtSettlementEngine.computeAccountBalance(
          account: bankAcc,
          transactions: txs,
          allAccounts: allAccounts,
        ),
        400000,
      );

      // 4. Unsettle Siti reverses her settlement tx cleanly (400k -> 300k)
      final unsettle2 = DebtSettlementEngine.unsettle(item: settle2.updatedItem);
      expect(unsettle2.changed, isTrue);
      expect(unsettle2.updatedItem['lunas'], isFalse);
      expect(unsettle2.removedTxId, settle2.transaction!.id);
      txs.removeWhere((t) => t.id == unsettle2.removedTxId);
      expect(
        DebtSettlementEngine.computeAccountBalance(
          account: bankAcc,
          transactions: txs,
          allAccounts: allAccounts,
        ),
        300000,
      );
    });

    test('settling a hutang records an expense and reduces wallet balance', () {
      final cashAcc = FinAccount(id: 'cash', name: 'Cash', balance: 250000);
      final txs = <Transaction>[];

      final debtItem = {
        'id': 'hp-1',
        'friend': 'Andi',
        'amount': 50000,
        'type': 'hutang',
        'note': 'Talangan parkir',
        'lunas': false,
      };

      final settled = DebtSettlementEngine.settle(
        item: debtItem,
        syncToWallet: true,
        accountId: 'cash',
        accountName: 'Cash',
      );
      expect(settled.changed, isTrue);
      expect(settled.transaction!.type, 'expense');
      expect(settled.transaction!.amount, 50000);
      txs.add(settled.transaction!);

      expect(
        DebtSettlementEngine.computeAccountBalance(
          account: cashAcc,
          transactions: txs,
          allAccounts: [cashAcc],
        ),
        200000,
      );
    });
  });

  group('Split Bill & Settlement Widget Tests', () {
    testWidgets('SplitBillScreen renders cleanly on mobile 375x812 and emits SavePayload',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SplitBillSavePayload? poppedPayload;
      final accounts = [
        FinAccount(id: 'bank', name: 'Bank BCA', balance: 500000, emoji: '🏦'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    poppedPayload = await Navigator.push<SplitBillSavePayload>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SplitBillScreen(
                          isDark: true,
                          appLanguage: 'id',
                          userAccounts: accounts,
                          getAccountBalance: (_) => 500000,
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Split'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Split'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('split_bill_title_field')),
        'Kopi Senja',
      );
      await tester.enterText(
        find.byKey(const ValueKey('split_bill_equal_subtotal_field')),
        '200k',
      );
      await tester.pumpAndSettle();

      final saveBtn = find.byKey(const ValueKey('split_bill_save_btn'));
      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(poppedPayload, isNotNull);
      expect(poppedPayload!.debtEntries.length, 1);
      expect(poppedPayload!.debtEntries.first['type'], 'piutang');
      expect(poppedPayload!.debtEntries.first['amount'], 100000);
      expect(poppedPayload!.walletTransaction, isNotNull);
      expect(poppedPayload!.walletTransaction!.amount, 200000);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HutangPiutangScreen settles piutang to selected Wallet and records income tx',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      List<Map<String, dynamic>> latestList = [];
      Transaction? recordedTx;

      await tester.pumpWidget(
        MaterialApp(
          home: HutangPiutangScreen(
            isDark: false,
            appLanguage: 'id',
            initialList: const [
              {
                'id': 'hp-test-1',
                'friend': 'Budi',
                'amount': 75000,
                'type': 'piutang',
                'note': 'Split Bill: Kopi',
                'date': '2026-12-07T12:00:00.000Z',
                'lunas': false,
              },
            ],
            userAccounts: [
              FinAccount(id: 'bank', name: 'Bank BCA', balance: 500000, emoji: '🏦'),
            ],
            getAccountBalance: (_) => 500000,
            onListChanged: (updated) => latestList = updated,
            onRecordTransaction: (tx) => recordedTx = tx,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tandai Lunas'), findsOneWidget);
      await tester.tap(find.text('Tandai Lunas'));
      await tester.pumpAndSettle();

      expect(find.text('Tandai Lunas ke Wallet'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('confirm_settle_wallet_btn')));
      await tester.pumpAndSettle();

      expect(latestList.length, 1);
      expect(latestList.first['lunas'], isTrue);
      expect(latestList.first['settlementAccountId'], 'bank');
      expect(recordedTx, isNotNull);
      expect(recordedTx!.type, 'income');
      expect(recordedTx!.amount, 75000);
      expect(recordedTx!.accountId, 'bank');
      expect(tester.takeException(), isNull);
    });
  });
}
