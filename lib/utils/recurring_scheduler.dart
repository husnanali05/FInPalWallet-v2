import '../models/recurring_rule.dart';
import '../models/transaction.dart';

/// Result of batch processing due auto-create recurring rules.
class RecurringRunResult {
  final List<RecurringRule> updatedRules;
  final List<Transaction> generatedTransactions;

  const RecurringRunResult({
    required this.updatedRules,
    required this.generatedTransactions,
  });
}

/// Result of manually recording/paying the current cycle of a recurring bill.
class RecurringManualPayResult {
  final RecurringRule updatedRule;
  final Transaction? generatedTransaction;
  final bool created;

  const RecurringManualPayResult({
    required this.updatedRule,
    required this.generatedTransaction,
    required this.created,
  });
}

/// Upcoming or overdue bill reminder derived from active recurring rules.
class UpcomingBillAlert {
  final RecurringRule rule;
  final int daysUntilDue;
  final bool isOverdue;
  final bool isDueToday;

  const UpcomingBillAlert({
    required this.rule,
    required this.daysUntilDue,
    required this.isOverdue,
    required this.isDueToday,
  });
}

/// Deterministic scheduler & reminder evaluator for [RecurringRule] schedules.
///
/// Uses calendar-only local dates (`DateTime(year, month, day)`) and [RecurringRule.anchorDay]
/// clamping to prevent end-of-month drift across months with 28/29/30/31 days and DST changes.
class RecurringScheduler {
  RecurringScheduler._();

  static DateTime parseLocalDate(String yyyyMmDd, {DateTime? fallback}) {
    final parts = yyyyMmDd.trim().split('-');
    if (parts.length >= 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2].substring(0, parts[2].length.clamp(0, 2)));
      if (y != null && m != null && d != null && m >= 1 && m <= 12) {
        return clampDate(y, m, d);
      }
    }
    final parsed = DateTime.tryParse(yyyyMmDd.trim());
    if (parsed != null) {
      return DateTime(parsed.year, parsed.month, parsed.day);
    }
    final ref = fallback ?? DateTime.now();
    return DateTime(ref.year, ref.month, ref.day);
  }

  static String formatLocalDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  static DateTime clampDate(int year, int month, int desiredDay) {
    final maxDay = daysInMonth(year, month);
    final safeDay = desiredDay.clamp(1, maxDay);
    return DateTime(year, month, safeDay);
  }

  static DateTime computeNextDueDate({
    required DateTime currentDue,
    required RecurringFrequency frequency,
    required int anchorDay,
  }) {
    switch (frequency) {
      case RecurringFrequency.daily:
        return DateTime(currentDue.year, currentDue.month, currentDue.day + 1);
      case RecurringFrequency.weekly:
        return DateTime(currentDue.year, currentDue.month, currentDue.day + 7);
      case RecurringFrequency.monthly:
        final int nextYear =
            currentDue.month == 12 ? currentDue.year + 1 : currentDue.year;
        final int nextMonth = currentDue.month == 12 ? 1 : currentDue.month + 1;
        return clampDate(nextYear, nextMonth, anchorDay);
      case RecurringFrequency.yearly:
        return clampDate(currentDue.year + 1, currentDue.month, anchorDay);
    }
  }

  static String buildDeterministicTxId(String ruleId, String dueDateStr) {
    return 'tx-rec-$ruleId-$dueDateStr';
  }

  static RecurringRunResult processDueRules({
    required List<RecurringRule> rules,
    required List<Transaction> existingTransactions,
    DateTime? now,
    String? defaultAccountId,
    String appLanguage = 'id',
    int maxCatchUpPerRule = 12,
  }) {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final Set<String> seenTxIds = existingTransactions.map((t) => t.id).toSet();

    final List<RecurringRule> updatedRules = [];
    final List<Transaction> generatedTransactions = [];

    for (final rule in rules) {
      if (!rule.isActive || !rule.autoCreate) {
        updatedRules.add(rule);
        continue;
      }

      RecurringRule workingRule = rule;
      DateTime due = parseLocalDate(workingRule.nextDueDate, fallback: today);
      int steps = 0;

      while (!due.isAfter(today) && steps < maxCatchUpPerRule) {
        final dueStr = formatLocalDate(due);
        final detId = buildDeterministicTxId(workingRule.id, dueStr);

        if (!seenTxIds.contains(detId) &&
            workingRule.lastGeneratedDate != dueStr &&
            workingRule.amount > 0) {
          final prefix = appLanguage == 'en' ? 'Recurring' : 'Otomatis';
          final desc = workingRule.note != null && workingRule.note!.trim().isNotEmpty
              ? '$prefix: ${workingRule.title} (${workingRule.note!.trim()})'
              : '$prefix: ${workingRule.title}';
          final tx = Transaction(
            id: detId,
            date: dueStr,
            time: '09:00',
            category: workingRule.category,
            amount: workingRule.amount,
            description: desc,
            type: workingRule.type,
            accountId: (workingRule.accountId != null && workingRule.accountId!.isNotEmpty)
                ? workingRule.accountId
                : defaultAccountId,
          );
          generatedTransactions.add(tx);
          seenTxIds.add(detId);
        }

        final next = computeNextDueDate(
          currentDue: due,
          frequency: workingRule.frequency,
          anchorDay: workingRule.anchorDay,
        );
        workingRule = workingRule.copyWith(
          lastGeneratedDate: dueStr,
          nextDueDate: formatLocalDate(next),
        );
        due = next;
        steps++;
      }

      updatedRules.add(workingRule);
    }

    return RecurringRunResult(
      updatedRules: updatedRules,
      generatedTransactions: generatedTransactions,
    );
  }

  static RecurringManualPayResult payOrRecordNow({
    required RecurringRule rule,
    required List<Transaction> existingTransactions,
    String? overrideAccountId,
    DateTime? now,
    String appLanguage = 'id',
  }) {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final dueDateStr = rule.nextDueDate;
    final due = parseLocalDate(dueDateStr, fallback: today);
    final nextDue = computeNextDueDate(
      currentDue: due,
      frequency: rule.frequency,
      anchorDay: rule.anchorDay,
    );
    final detId = buildDeterministicTxId(rule.id, dueDateStr);

    final alreadyRecorded = existingTransactions.any((t) => t.id == detId) ||
        rule.lastGeneratedDate == dueDateStr;

    final updatedRule = rule.copyWith(
      lastGeneratedDate: dueDateStr,
      nextDueDate: formatLocalDate(nextDue),
    );

    if (alreadyRecorded || rule.amount <= 0) {
      return RecurringManualPayResult(
        updatedRule: updatedRule,
        generatedTransaction: null,
        created: false,
      );
    }

    final timeStr =
        '${refNow.hour.toString().padLeft(2, '0')}:${refNow.minute.toString().padLeft(2, '0')}';
    final prefix = appLanguage == 'en' ? 'Bill Paid' : 'Tagihan';
    final tx = Transaction(
      id: detId,
      date: formatLocalDate(today),
      time: timeStr,
      category: rule.category,
      amount: rule.amount,
      description: rule.note != null && rule.note!.trim().isNotEmpty
          ? '$prefix: ${rule.title} (${rule.note!.trim()})'
          : '$prefix: ${rule.title}',
      type: rule.type,
      accountId: (overrideAccountId != null && overrideAccountId.isNotEmpty)
          ? overrideAccountId
          : rule.accountId,
    );

    return RecurringManualPayResult(
      updatedRule: updatedRule,
      generatedTransaction: tx,
      created: true,
    );
  }

  static List<UpcomingBillAlert> getUpcomingReminders({
    required List<RecurringRule> rules,
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final List<UpcomingBillAlert> alerts = [];

    for (final rule in rules) {
      if (!rule.isActive) continue;
      final due = parseLocalDate(rule.nextDueDate, fallback: today);
      final int daysUntil = due.difference(today).inDays;
      if (daysUntil <= rule.remindDaysBefore) {
        alerts.add(
          UpcomingBillAlert(
            rule: rule,
            daysUntilDue: daysUntil,
            isOverdue: daysUntil < 0,
            isDueToday: daysUntil == 0,
          ),
        );
      }
    }

    alerts.sort((a, b) {
      final cmp = a.daysUntilDue.compareTo(b.daysUntilDue);
      if (cmp != 0) return cmp;
      return b.rule.amount.compareTo(a.rule.amount);
    });

    return alerts;
  }

  static double estimateMonthlyExpense(List<RecurringRule> rules) {
    double total = 0.0;
    for (final rule in rules) {
      if (!rule.isActive || rule.type != 'expense' || rule.amount <= 0) continue;
      switch (rule.frequency) {
        case RecurringFrequency.daily:
          total += rule.amount * 30.0;
          break;
        case RecurringFrequency.weekly:
          total += rule.amount * (52.0 / 12.0);
          break;
        case RecurringFrequency.monthly:
          total += rule.amount;
          break;
        case RecurringFrequency.yearly:
          total += rule.amount / 12.0;
          break;
      }
    }
    return total;
  }
}
