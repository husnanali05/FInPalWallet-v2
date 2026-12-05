/// A category budget limit for a given month/period.
class Budget {
  final String id;
  final String category;
  double amount;
  final String period; // e.g. "Juni 2026"

  Budget({
    required this.id,
    required this.category,
    required this.amount,
    required this.period,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'amount': amount,
        'period': period,
      };

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
        id: json['id'] as String,
        category: json['category'] as String,
        amount: (json['amount'] as num).toDouble(),
        period: json['period'] as String,
      );
}

/// A single deposit or withdrawal log entry inside a [SavingsGoal].
class SavingsHistoryLog {
  final String id;
  final double amount; // positive = deposit, negative = withdrawal
  final DateTime date;
  final String? accountName;
  final String? note;

  const SavingsHistoryLog({
    required this.id,
    required this.amount,
    required this.date,
    this.accountName,
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'date': date.toIso8601String(),
        'accountName': accountName,
        'note': note,
      };

  factory SavingsHistoryLog.fromJson(Map<String, dynamic> j) => SavingsHistoryLog(
        id: j['id'] as String,
        amount: (j['amount'] as num).toDouble(),
        date: DateTime.parse(j['date'] as String),
        accountName: j['accountName'] as String?,
        note: j['note'] as String?,
      );
}

/// A user savings target with running history of contributions.
class SavingsGoal {
  final String id;
  String name;
  double targetAmount;
  double currentAmount;
  DateTime? targetDate;
  int? iconCodePoint;
  String? iconFontFamily;
  String? emoji;
  String? note;
  List<SavingsHistoryLog> history;

  SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    this.targetDate,
    this.iconCodePoint,
    this.iconFontFamily,
    this.emoji,
    this.note,
    required this.history,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'targetAmount': targetAmount,
        'currentAmount': currentAmount,
        'targetDate': targetDate?.toIso8601String(),
        'iconCodePoint': iconCodePoint,
        'iconFontFamily': iconFontFamily,
        'emoji': emoji,
        'note': note,
        'history': history.map((e) => e.toJson()).toList(),
      };

  factory SavingsGoal.fromJson(Map<String, dynamic> j) => SavingsGoal(
        id: j['id'] as String,
        name: j['name'] as String,
        targetAmount: (j['targetAmount'] as num).toDouble(),
        currentAmount: (j['currentAmount'] as num).toDouble(),
        targetDate: j['targetDate'] == null ? null : DateTime.parse(j['targetDate'] as String),
        iconCodePoint: j['iconCodePoint'] as int?,
        iconFontFamily: j['iconFontFamily'] as String?,
        emoji: j['emoji'] as String?,
        note: j['note'] as String?,
        history: j['history'] == null
            ? []
            : (j['history'] as List)
                .map((e) => SavingsHistoryLog.fromJson(e as Map<String, dynamic>))
                .toList(),
      );
}
