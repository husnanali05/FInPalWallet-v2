import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/models/models.dart';
import 'package:gen_z_personal_finance_tracker/utils/storage_guard.dart';

void main() {
  group('StorageGuard (ERR-007 regression)', () {
    test('strips oversized receiptUrl while preserving core financial fields', () {
      final hugeDataUri = 'data:image/jpeg;base64,${'A' * 200000}';
      const smallDataUri = 'data:image/jpeg;base64,SMALLOK';

      final txs = [
        Transaction(
          id: 'tx-big',
          date: '2026-12-06',
          category: 'Shopping',
          amount: 250000,
          description: 'Belanja Besar',
          type: 'expense',
          receiptUrl: hugeDataUri,
        ),
        const Transaction(
          id: 'tx-small',
          date: '2026-12-06',
          category: 'Food',
          amount: 35000,
          description: 'Kopi',
          type: 'expense',
          receiptUrl: smallDataUri,
        ),
      ];

      final prepared = StorageGuard.prepareTransactionsForStorage(txs);

      expect(prepared.length, 2);
      expect(prepared[0]['amount'], 250000.0);
      expect(prepared[0]['description'], 'Belanja Besar');
      expect(prepared[0]['receiptUrl'], isNull);
      expect(prepared[1]['receiptUrl'], smallDataUri);
    });

    test('trims oldest small receipts if cumulative payload exceeds total byte cap', () {
      final mediumReceipt = 'data:image/png;base64,${'B' * 600}';
      final txs = [
        Transaction(
          id: 'tx-new',
          date: '2026-12-06',
          category: 'Food',
          amount: 50000,
          description: 'Baru',
          type: 'expense',
          receiptUrl: mediumReceipt,
        ),
        Transaction(
          id: 'tx-old',
          date: '2026-12-01',
          category: 'Food',
          amount: 40000,
          description: 'Lama',
          type: 'expense',
          receiptUrl: mediumReceipt,
        ),
      ];

      final prepared = StorageGuard.prepareTransactionsForStorage(
        txs,
        singleReceiptLimit: 1000,
        totalBytesLimit: 1200,
      );

      expect(prepared[1]['receiptUrl'], isNull);
      expect(prepared[0]['receiptUrl'], mediumReceipt);
    });
  });
}
