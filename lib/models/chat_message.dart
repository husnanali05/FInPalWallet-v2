import 'transaction.dart';

/// A single message in the FIN-PAL AI chat thread.
class ChatMessage {
  final String id;
  final String sender; // 'user' | 'finpal'
  final String text;
  final String timestamp;
  final String? imageUrl;
  final Transaction? extractedTransaction;
  final List<Transaction>? extractedTransactions;
  final String? aiProviderLabel;

  const ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.imageUrl,
    this.extractedTransaction,
    this.extractedTransactions,
    this.aiProviderLabel,
  });

  /// Returns all extracted transactions (multi-tx list if present, or legacy single item).
  List<Transaction> get allExtractedTransactions {
    if (extractedTransactions != null && extractedTransactions!.isNotEmpty) {
      return extractedTransactions!;
    }
    if (extractedTransaction != null) {
      return [extractedTransaction!];
    }
    return const [];
  }

  ChatMessage copyWith({
    Transaction? extractedTransaction,
    List<Transaction>? extractedTransactions,
    String? aiProviderLabel,
  }) {
    return ChatMessage(
      id: id,
      sender: sender,
      text: text,
      timestamp: timestamp,
      imageUrl: imageUrl,
      extractedTransaction: extractedTransaction ?? this.extractedTransaction,
      extractedTransactions: extractedTransactions ?? this.extractedTransactions,
      aiProviderLabel: aiProviderLabel ?? this.aiProviderLabel,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sender': sender,
        'text': text,
        'timestamp': timestamp,
        // imageUrl intentionally omitted — base64 strings exceed SharedPreferences 5 MB limit
        'extractedTransaction': extractedTransaction?.toJson(),
        if (extractedTransactions != null)
          'extractedTransactions': extractedTransactions!.map((t) => t.toJson()).toList(),
        if (aiProviderLabel != null) 'aiProviderLabel': aiProviderLabel,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final singleTx = json['extractedTransaction'] != null
        ? Transaction.fromJson(Map<String, dynamic>.from(json['extractedTransaction'] as Map))
        : null;

    List<Transaction>? multiTxs;
    if (json['extractedTransactions'] is List) {
      multiTxs = (json['extractedTransactions'] as List)
          .whereType<Map>()
          .map((e) => Transaction.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return ChatMessage(
      id: json['id'] as String,
      sender: json['sender'] as String,
      text: json['text'] as String,
      timestamp: json['timestamp'] as String,
      imageUrl: json['imageUrl'] as String?,
      extractedTransaction: singleTx ?? (multiTxs != null && multiTxs.isNotEmpty ? multiTxs.first : null),
      extractedTransactions: multiTxs,
      aiProviderLabel: json['aiProviderLabel'] as String?,
    );
  }
}
