import 'package:intl/intl.dart';

import '../models/account.dart';
import '../models/transaction.dart';

/// Result of settling an unpaid debt/receivable item with optional Wallet transaction.
class DebtSettlementResult {
  final Map<String, dynamic> updatedItem;
  final Transaction? transaction;
  final bool changed;

  const DebtSettlementResult({
    required this.updatedItem,
    required this.transaction,
    required this.changed,
  });
}

/// Result of reverting a settled debt/receivable back to unpaid.
class DebtUnsettleResult {
  final Map<String, dynamic> updatedItem;
  final String? removedTxId;
  final bool changed;

  const DebtUnsettleResult({
    required this.updatedItem,
    required this.removedTxId,
    required this.changed,
  });
}

/// Handles debt/receivable settlement and consistent dynamic Wallet balance calculation.
///
/// Wallet balances in FinPal are derived dynamically as:
/// `account.balance (base) + sum(income/transfer-in txs) - sum(expense/transfer-out txs)`.
/// Therefore settlement creates/removes a linked [Transaction] rather than mutating base balance.
class DebtSettlementEngine {
  DebtSettlementEngine._();

  static String _resolveTxAccountId(
    Transaction tx,
    List<FinAccount> allAccounts,
  ) {
    if (tx.accountId != null && allAccounts.any((a) => a.id == tx.accountId)) {
      return tx.accountId!;
    }
    return allAccounts.isNotEmpty ? allAccounts.first.id : 'bank';
  }

  /// Mirrors `_getAccountBalance` in `main.dart` so tests verify exact runtime math.
  static double computeAccountBalance({
    required FinAccount account,
    required List<Transaction> transactions,
    required List<FinAccount> allAccounts,
  }) {
    double txDiff = 0.0;
    for (final tx in transactions) {
      if (tx.type == 'transfer') {
        if (tx.accountId == account.id) {
          txDiff -= tx.amount;
        } else if (tx.transferToAccountId == account.id) {
          txDiff += tx.amount;
        }
      } else {
        final txAccId = _resolveTxAccountId(tx, allAccounts);
        if (txAccId == account.id) {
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

  static DebtSettlementResult settle({
    required Map<String, dynamic> item,
    bool syncToWallet = true,
    String? accountId,
    String? accountName,
    String appLanguage = 'id',
    DateTime? now,
  }) {
    final alreadySettled = item['lunas'] as bool? ?? false;
    if (alreadySettled) {
      return DebtSettlementResult(
        updatedItem: Map<String, dynamic>.from(item),
        transaction: null,
        changed: false,
      );
    }

    final updated = Map<String, dynamic>.from(item);
    final refNow = now ?? DateTime.now();
    final double amount = (item['amount'] as num?)?.toDouble() ?? 0.0;
    final bool isPiutang = item['type'] == 'piutang';
    final String friend = (item['friend'] as String? ?? '').trim();
    final String note = (item['note'] as String? ?? '').trim();

    updated['lunas'] = true;
    updated['settledAt'] = refNow.toIso8601String();

    if (syncToWallet && accountId != null && accountId.isNotEmpty && amount > 0) {
      final itemId = (item['id'] ?? refNow.millisecondsSinceEpoch).toString();
      final txId = 'tx-settle-$itemId-${refNow.millisecondsSinceEpoch}';
      updated['settlementTxId'] = txId;
      updated['settlementAccountId'] = accountId;
      updated['settlementAccountName'] =
          (accountName != null && accountName.trim().isNotEmpty)
              ? accountName.trim()
              : accountId;

      final String prefix = isPiutang
          ? (appLanguage == 'en' ? 'Receivable Settled' : 'Pelunasan Piutang')
          : (appLanguage == 'en' ? 'Debt Settled' : 'Pelunasan Hutang');
      final String targetLabel = friend.isNotEmpty ? ': $friend' : '';
      final String noteSuffix = note.isNotEmpty ? ' ($note)' : '';

      final tx = Transaction(
        id: txId,
        date: DateFormat('yyyy-MM-dd').format(refNow),
        time: DateFormat('HH:mm').format(refNow),
        category: 'Hutang Piutang',
        amount: amount,
        description: '$prefix$targetLabel$noteSuffix',
        type: isPiutang ? 'income' : 'expense',
        accountId: accountId,
      );

      return DebtSettlementResult(
        updatedItem: updated,
        transaction: tx,
        changed: true,
      );
    }

    return DebtSettlementResult(
      updatedItem: updated,
      transaction: null,
      changed: true,
    );
  }

  static DebtUnsettleResult unsettle({
    required Map<String, dynamic> item,
  }) {
    final isSettled = item['lunas'] as bool? ?? false;
    if (!isSettled) {
      return DebtUnsettleResult(
        updatedItem: Map<String, dynamic>.from(item),
        removedTxId: null,
        changed: false,
      );
    }

    final updated = Map<String, dynamic>.from(item);
    final removedTxId = updated['settlementTxId'] as String?;
    updated['lunas'] = false;
    updated.remove('settledAt');
    updated.remove('settlementTxId');
    updated.remove('settlementAccountId');
    updated.remove('settlementAccountName');

    return DebtUnsettleResult(
      updatedItem: updated,
      removedTxId: removedTxId,
      changed: true,
    );
  }
}
