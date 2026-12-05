import 'dart:convert';

import '../models/transaction.dart';

/// Protects SharedPreferences / browser localStorage (5MB limit) from oversized
/// base64 receipt payloads without losing transaction records.
class StorageGuard {
  StorageGuard._();

  static const int maxSingleReceiptChars = 180000;
  static const int maxTransactionsJsonBytes = 3500000;

  static String? sanitizeReceiptForMemory(String? dataUrl) {
    if (dataUrl == null || dataUrl.isEmpty) return null;
    if (dataUrl.startsWith('data:image/') &&
        dataUrl.length > maxSingleReceiptChars) {
      return null;
    }
    return dataUrl;
  }

  /// Prepares transaction JSON maps for safe local persistence.
  /// Strips oversized receipt strings (> [maxSingleReceiptChars]) and, if the
  /// serialized payload still exceeds [maxTransactionsJsonBytes], trims receipts
  /// starting from the oldest entries.
  static List<Map<String, dynamic>> prepareTransactionsForStorage(
    List<Transaction> transactions, {
    int? singleReceiptLimit,
    int? totalBytesLimit,
  }) {
    final singleCap = singleReceiptLimit ?? maxSingleReceiptChars;
    final totalCap = totalBytesLimit ?? maxTransactionsJsonBytes;

    final list = transactions.map((tx) {
      final map = tx.toJson();
      final receipt = map['receiptUrl'] as String?;
      if (receipt != null && receipt.length > singleCap) {
        map['receiptUrl'] = null;
      }
      return map;
    }).toList();

    var encodedLength = utf8.encode(jsonEncode(list)).length;
    if (encodedLength > totalCap) {
      for (int i = list.length - 1; i >= 0 && encodedLength > totalCap; i--) {
        if (list[i]['receiptUrl'] != null) {
          list[i]['receiptUrl'] = null;
          encodedLength = utf8.encode(jsonEncode(list)).length;
        }
      }
    }

    return list;
  }
}
