import 'transaction.dart';

/// A single message in the FIN-PAL AI chat thread.
class ChatMessage {
  final String id;
  final String sender; // 'user' | 'finpal'
  final String text;
  final String timestamp;
  final String? imageUrl;
  final Transaction? extractedTransaction;

  const ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.imageUrl,
    this.extractedTransaction,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'sender': sender,
        'text': text,
        'timestamp': timestamp,
        // imageUrl intentionally omitted — base64 strings exceed SharedPreferences 5 MB limit
        'extractedTransaction': extractedTransaction?.toJson(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String,
        sender: json['sender'] as String,
        text: json['text'] as String,
        timestamp: json['timestamp'] as String,
        imageUrl: json['imageUrl'] as String?,
        extractedTransaction: json['extractedTransaction'] != null
            ? Transaction.fromJson(json['extractedTransaction'] as Map<String, dynamic>)
            : null,
      );
}
