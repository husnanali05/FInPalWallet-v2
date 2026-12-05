/// Transaction model — represents a single income or expense entry.
class Transaction {
  final String id;
  final String date;
  final String category;
  final double amount;
  final String description;
  final String type; // 'expense' | 'income' | 'transfer'
  final String? slangComment;
  final String? receiptUrl;
  final String? accountId;
  final String? transferToAccountId;
  final bool excludeFromReports;
  final String? time;

  const Transaction({
    required this.id,
    required this.date,
    required this.category,
    required this.amount,
    required this.description,
    required this.type,
    this.slangComment,
    this.receiptUrl,
    this.accountId,
    this.transferToAccountId,
    this.excludeFromReports = false,
    this.time,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'category': category,
        'amount': amount,
        'description': description,
        'type': type,
        'slangComment': slangComment,
        'receiptUrl': receiptUrl,
        'accountId': accountId,
        'transferToAccountId': transferToAccountId,
        'excludeFromReports': excludeFromReports,
        'time': time,
      };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
        id: json['id'] as String,
        date: json['date'] as String,
        category: json['category'] as String,
        amount: (json['amount'] as num).toDouble(),
        description: json['description'] as String,
        type: json['type'] as String,
        slangComment: json['slangComment'] as String?,
        receiptUrl: json['receiptUrl'] as String?,
        accountId: json['accountId'] as String?,
        transferToAccountId: json['transferToAccountId'] as String?,
        excludeFromReports: json['excludeFromReports'] as bool? ?? false,
        time: json['time'] as String?,
      );
}
