import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../models/transaction.dart';

enum SplitBillMode { equal, byItem }

enum SplitBillExpenseMode { fullBill, myShareOnly, none }

/// Participant entry for a Split Bill calculation.
class SplitBillParticipant {
  final String id;
  final String name;
  final double subtotal;
  final bool isSelf;

  const SplitBillParticipant({
    required this.id,
    required this.name,
    this.subtotal = 0.0,
    this.isSelf = false,
  });

  SplitBillParticipant copyWith({
    String? id,
    String? name,
    double? subtotal,
    bool? isSelf,
  }) {
    return SplitBillParticipant(
      id: id ?? this.id,
      name: name ?? this.name,
      subtotal: subtotal ?? this.subtotal,
      isSelf: isSelf ?? this.isSelf,
    );
  }
}

/// Input parameters for computing a bill split with discount, service, and tax.
class SplitBillInput {
  final String title;
  final SplitBillMode mode;
  final double equalSubtotal;
  final List<SplitBillParticipant> participants;
  final String paidById;
  final double taxPercent;
  final double servicePercent;
  final double discountValue;
  final bool discountIsPercent;
  final int decimalDigits;

  const SplitBillInput({
    required this.title,
    required this.mode,
    required this.equalSubtotal,
    required this.participants,
    required this.paidById,
    this.taxPercent = 0.0,
    this.servicePercent = 0.0,
    this.discountValue = 0.0,
    this.discountIsPercent = false,
    this.decimalDigits = 0,
  });
}

/// Per-participant calculated breakdown.
class SplitBillParticipantShare {
  final String participantId;
  final String name;
  final bool isSelf;
  final double itemSubtotal;
  final double discountShare;
  final double serviceShare;
  final double taxShare;
  final double finalShare;

  const SplitBillParticipantShare({
    required this.participantId,
    required this.name,
    required this.isSelf,
    required this.itemSubtotal,
    required this.discountShare,
    required this.serviceShare,
    required this.taxShare,
    required this.finalShare,
  });
}

/// Complete Split Bill calculation output with zero rounding drift against grandTotal.
class SplitBillResult {
  final String title;
  final SplitBillMode mode;
  final String paidById;
  final double subtotal;
  final double discountAmount;
  final double discountedSubtotal;
  final double serviceChargeAmount;
  final double taxAmount;
  final double grandTotal;
  final List<SplitBillParticipantShare> shares;

  const SplitBillResult({
    required this.title,
    required this.mode,
    required this.paidById,
    required this.subtotal,
    required this.discountAmount,
    required this.discountedSubtotal,
    required this.serviceChargeAmount,
    required this.taxAmount,
    required this.grandTotal,
    required this.shares,
  });
}

/// Payload emitted when saving a Split Bill into Hutang/Piutang and optional Wallet expense.
class SplitBillSavePayload {
  final List<Map<String, dynamic>> debtEntries;
  final Transaction? walletTransaction;
  final SplitBillResult result;

  const SplitBillSavePayload({
    required this.debtEntries,
    required this.walletTransaction,
    required this.result,
  });
}

class _IndexedRemainder {
  final int index;
  final double remainder;

  const _IndexedRemainder(this.index, this.remainder);
}

/// Pure calculator for Split Bill Nongkrong (equal or per-item, discount/service/tax, Hamilton rounding).
class SplitBillCalculator {
  SplitBillCalculator._();

  static SplitBillResult calculate(SplitBillInput input) {
    final safeTitle = input.title.trim().isEmpty ? 'Split Bill' : input.title.trim();
    if (input.participants.isEmpty) {
      return SplitBillResult(
        title: safeTitle,
        mode: input.mode,
        paidById: input.paidById,
        subtotal: 0.0,
        discountAmount: 0.0,
        discountedSubtotal: 0.0,
        serviceChargeAmount: 0.0,
        taxAmount: 0.0,
        grandTotal: 0.0,
        shares: const [],
      );
    }

    final safeDecimalDigits = input.decimalDigits < 0 ? 0 : input.decimalDigits;
    final double scale = math.pow(10, safeDecimalDigits).toDouble();

    final double rawSubtotal = input.mode == SplitBillMode.equal
        ? math.max(0.0, input.equalSubtotal)
        : input.participants.fold<double>(
            0.0,
            (sum, p) => sum + math.max(0.0, p.subtotal),
          );

    final double rawDiscountInput = math.max(0.0, input.discountValue);
    final double discountAmount = input.discountIsPercent
        ? rawSubtotal * (rawDiscountInput.clamp(0.0, 100.0) / 100.0)
        : rawDiscountInput.clamp(0.0, rawSubtotal).toDouble();

    final double discountedSubtotal = math.max(0.0, rawSubtotal - discountAmount);
    final double safeServicePct = math.max(0.0, input.servicePercent).clamp(0.0, 100.0).toDouble();
    final double safeTaxPct = math.max(0.0, input.taxPercent).clamp(0.0, 100.0).toDouble();

    final double serviceChargeAmount = discountedSubtotal * (safeServicePct / 100.0);
    final double taxAmount = (discountedSubtotal + serviceChargeAmount) * (safeTaxPct / 100.0);

    final int grandTotalUnits =
        ((discountedSubtotal + serviceChargeAmount + taxAmount) * scale).round();
    final double grandTotal = grandTotalUnits / scale;

    final int count = input.participants.length;
    final List<double> weights = List<double>.generate(count, (i) {
      if (input.mode == SplitBillMode.equal || rawSubtotal <= 0) {
        return 1.0 / count;
      }
      return math.max(0.0, input.participants[i].subtotal) / rawSubtotal;
    });

    // Hamilton / Largest Remainder Method so sum(finalShares) == grandTotal with zero drift.
    final List<int> allocatedUnits = List<int>.filled(count, 0);
    final List<_IndexedRemainder> remainders = [];
    int allocatedSum = 0;

    for (int i = 0; i < count; i++) {
      final exactUnits = grandTotalUnits * weights[i];
      final floorUnits = exactUnits.floor();
      allocatedUnits[i] = floorUnits;
      allocatedSum += floorUnits;
      remainders.add(_IndexedRemainder(i, exactUnits - floorUnits));
    }

    int unitsToDistribute = grandTotalUnits - allocatedSum;
    remainders.sort((a, b) {
      final cmp = b.remainder.compareTo(a.remainder);
      if (cmp != 0) return cmp;
      return a.index.compareTo(b.index);
    });

    for (int i = 0; i < unitsToDistribute && i < remainders.length; i++) {
      allocatedUnits[remainders[i].index] += 1;
    }

    final List<SplitBillParticipantShare> shares = List<SplitBillParticipantShare>.generate(
      count,
      (i) {
        final p = input.participants[i];
        final w = weights[i];
        final double itemSub = input.mode == SplitBillMode.equal
            ? rawSubtotal * w
            : math.max(0.0, p.subtotal);
        return SplitBillParticipantShare(
          participantId: p.id,
          name: p.name.trim().isEmpty ? 'Teman' : p.name.trim(),
          isSelf: p.isSelf,
          itemSubtotal: itemSub,
          discountShare: discountAmount * w,
          serviceShare: serviceChargeAmount * w,
          taxShare: taxAmount * w,
          finalShare: allocatedUnits[i] / scale,
        );
      },
    );

    return SplitBillResult(
      title: safeTitle,
      mode: input.mode,
      paidById: input.paidById,
      subtotal: rawSubtotal,
      discountAmount: discountAmount,
      discountedSubtotal: discountedSubtotal,
      serviceChargeAmount: serviceChargeAmount,
      taxAmount: taxAmount,
      grandTotal: grandTotal,
      shares: shares,
    );
  }

  static SplitBillSavePayload buildSavePayload({
    required SplitBillResult result,
    required SplitBillExpenseMode expenseMode,
    String? walletAccountId,
    String category = 'Food',
    String appLanguage = 'id',
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final ts = refNow.millisecondsSinceEpoch;
    final billId = 'split-$ts';
    final dateIso = refNow.toIso8601String();
    final dateStr = DateFormat('yyyy-MM-dd').format(refNow);
    final timeStr = DateFormat('HH:mm').format(refNow);

    if (result.shares.isEmpty) {
      return SplitBillSavePayload(
        debtEntries: const [],
        walletTransaction: null,
        result: result,
      );
    }

    final selfParticipant = result.shares.firstWhere(
      (s) => s.isSelf,
      orElse: () => result.shares.first,
    );
    final payer = result.shares.firstWhere(
      (s) => s.participantId == result.paidById,
      orElse: () => selfParticipant,
    );

    final List<Map<String, dynamic>> debtEntries = [];
    if (payer.isSelf) {
      for (int i = 0; i < result.shares.length; i++) {
        final share = result.shares[i];
        if (!share.isSelf && share.finalShare > 0) {
          debtEntries.add({
            'id': 'hp-split-$ts-$i',
            'friend': share.name,
            'amount': share.finalShare,
            'type': 'piutang',
            'note': 'Split Bill: ${result.title}',
            'date': dateIso,
            'lunas': false,
            'splitBillId': billId,
            'splitBillTitle': result.title,
          });
        }
      }
    } else if (selfParticipant.finalShare > 0) {
      debtEntries.add({
        'id': 'hp-split-$ts-self',
        'friend': payer.name,
        'amount': selfParticipant.finalShare,
        'type': 'hutang',
        'note': 'Split Bill: ${result.title}',
        'date': dateIso,
        'lunas': false,
        'splitBillId': billId,
        'splitBillTitle': result.title,
      });
    }

    Transaction? walletTransaction;
    if (payer.isSelf &&
        expenseMode != SplitBillExpenseMode.none &&
        walletAccountId != null &&
        walletAccountId.isNotEmpty) {
      final txAmount = expenseMode == SplitBillExpenseMode.fullBill
          ? result.grandTotal
          : selfParticipant.finalShare;
      if (txAmount > 0) {
        final descPrefix = expenseMode == SplitBillExpenseMode.fullBill
            ? (appLanguage == 'en' ? 'Split Bill (Paid Full)' : 'Split Bill (Talangi Semua)')
            : (appLanguage == 'en' ? 'Split Bill (My Share)' : 'Split Bill (Porsi Saya)');
        walletTransaction = Transaction(
          id: 'tx-split-$ts',
          date: dateStr,
          time: timeStr,
          category: category,
          amount: txAmount,
          description: '$descPrefix: ${result.title}',
          type: 'expense',
          accountId: walletAccountId,
        );
      }
    }

    return SplitBillSavePayload(
      debtEntries: debtEntries,
      walletTransaction: walletTransaction,
      result: result,
    );
  }

  static String formatShareText(
    SplitBillResult result, {
    required String Function(double) formatAmount,
    String appLanguage = 'id',
  }) {
    final isEn = appLanguage == 'en';
    final buffer = StringBuffer();
    buffer.writeln('🧾 ${result.title}');
    buffer.writeln('${isEn ? 'Subtotal' : 'Subtotal'}: ${formatAmount(result.subtotal)}');
    if (result.discountAmount > 0) {
      buffer.writeln('${isEn ? 'Discount' : 'Diskon'}: -${formatAmount(result.discountAmount)}');
    }
    if (result.serviceChargeAmount > 0) {
      buffer.writeln('${isEn ? 'Service' : 'Service'}: ${formatAmount(result.serviceChargeAmount)}');
    }
    if (result.taxAmount > 0) {
      buffer.writeln('${isEn ? 'Tax' : 'Pajak'}: ${formatAmount(result.taxAmount)}');
    }
    buffer.writeln('${isEn ? 'Total' : 'Total Tagihan'}: ${formatAmount(result.grandTotal)}');

    if (result.shares.isNotEmpty) {
      final payer = result.shares.firstWhere(
        (s) => s.participantId == result.paidById,
        orElse: () => result.shares.first,
      );
      buffer.writeln('${isEn ? 'Paid by' : 'Dibayar oleh'}: ${payer.name}');
      buffer.writeln('');
      buffer.writeln(isEn ? 'Breakdown:' : 'Rincian per orang:');
      for (final share in result.shares) {
        final isPayer = share.participantId == payer.participantId;
        final suffix = isPayer ? (isEn ? ' (Payer)' : ' (Pembayar)') : '';
        buffer.writeln('• ${share.name}$suffix: ${formatAmount(share.finalShare)}');
      }
    }

    return buffer.toString().trimRight();
  }
}
