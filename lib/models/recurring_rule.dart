/// Supported recurrence intervals for recurring transactions and bill reminders.
enum RecurringFrequency {
  daily,
  weekly,
  monthly,
  yearly,
}

String recurringFrequencyToString(RecurringFrequency frequency) {
  switch (frequency) {
    case RecurringFrequency.daily:
      return 'daily';
    case RecurringFrequency.weekly:
      return 'weekly';
    case RecurringFrequency.monthly:
      return 'monthly';
    case RecurringFrequency.yearly:
      return 'yearly';
  }
}

RecurringFrequency recurringFrequencyFromString(String? raw) {
  switch ((raw ?? '').trim().toLowerCase()) {
    case 'daily':
      return RecurringFrequency.daily;
    case 'weekly':
      return RecurringFrequency.weekly;
    case 'yearly':
      return RecurringFrequency.yearly;
    case 'monthly':
    default:
      return RecurringFrequency.monthly;
  }
}

/// Represents a recurring income/expense schedule or bill reminder.
class RecurringRule {
  final String id;
  final String title;
  final double amount;
  final String category;
  final String type; // 'expense' | 'income'
  final String? accountId;
  final RecurringFrequency frequency;
  final int anchorDay; // 1..31, preserves original day across short months
  final String startDate; // yyyy-MM-dd
  final String nextDueDate; // yyyy-MM-dd
  final String? lastGeneratedDate; // yyyy-MM-dd
  final bool autoCreate;
  final int remindDaysBefore;
  final bool isActive;
  final String? note;

  const RecurringRule({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.type,
    this.accountId,
    required this.frequency,
    required this.anchorDay,
    required this.startDate,
    required this.nextDueDate,
    this.lastGeneratedDate,
    this.autoCreate = true,
    this.remindDaysBefore = 3,
    this.isActive = true,
    this.note,
  });

  RecurringRule copyWith({
    String? id,
    String? title,
    double? amount,
    String? category,
    String? type,
    String? accountId,
    RecurringFrequency? frequency,
    int? anchorDay,
    String? startDate,
    String? nextDueDate,
    String? lastGeneratedDate,
    bool clearLastGeneratedDate = false,
    bool? autoCreate,
    int? remindDaysBefore,
    bool? isActive,
    String? note,
  }) {
    return RecurringRule(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      type: type ?? this.type,
      accountId: accountId ?? this.accountId,
      frequency: frequency ?? this.frequency,
      anchorDay: (anchorDay ?? this.anchorDay).clamp(1, 31),
      startDate: startDate ?? this.startDate,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      lastGeneratedDate: clearLastGeneratedDate
          ? null
          : (lastGeneratedDate ?? this.lastGeneratedDate),
      autoCreate: autoCreate ?? this.autoCreate,
      remindDaysBefore: (remindDaysBefore ?? this.remindDaysBefore).clamp(0, 30),
      isActive: isActive ?? this.isActive,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category': category,
        'type': type,
        'accountId': accountId,
        'frequency': recurringFrequencyToString(frequency),
        'anchorDay': anchorDay,
        'startDate': startDate,
        'nextDueDate': nextDueDate,
        'lastGeneratedDate': lastGeneratedDate,
        'autoCreate': autoCreate,
        'remindDaysBefore': remindDaysBefore,
        'isActive': isActive,
        'note': note,
      };

  factory RecurringRule.fromJson(Map<String, dynamic> json) {
    final start = (json['startDate'] as String?) ??
        (json['nextDueDate'] as String?) ??
        '2026-01-01';
    final nextDue = (json['nextDueDate'] as String?) ?? start;
    final parsedDay = (json['anchorDay'] as num?)?.toInt();
    final inferredDay = _inferDayFromDateString(start);

    return RecurringRule(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      category: (json['category'] as String?) ?? 'Others',
      type: json['type'] == 'income' ? 'income' : 'expense',
      accountId: json['accountId'] as String?,
      frequency: recurringFrequencyFromString(json['frequency'] as String?),
      anchorDay: (parsedDay ?? inferredDay).clamp(1, 31),
      startDate: start,
      nextDueDate: nextDue,
      lastGeneratedDate: json['lastGeneratedDate'] as String?,
      autoCreate: json['autoCreate'] is bool ? json['autoCreate'] as bool : true,
      remindDaysBefore:
          ((json['remindDaysBefore'] as num?)?.toInt() ?? 3).clamp(0, 30),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      note: json['note'] as String?,
    );
  }

  static int _inferDayFromDateString(String dateStr) {
    final parts = dateStr.split('-');
    if (parts.length == 3) {
      final d = int.tryParse(parts[2]);
      if (d != null && d >= 1 && d <= 31) return d;
    }
    return 1;
  }
}
