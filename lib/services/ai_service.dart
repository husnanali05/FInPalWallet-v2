import 'dart:convert';

import 'package:http/http.dart' as http;

import '../utils/amount_parser.dart';
import '../utils/constants.dart';
import '../utils/finance_calculators.dart';

/// Client service communicating with FinPal Wallet's server-side 4-Tier AI Router.
/// Never sends system prompts or model names from the client.
class AiService {
  final http.Client _client;

  AiService({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, dynamic>> sendChat({
    required String baseUrl,
    required String message,
    required List<Map<String, String>> history,
    required String today,
    required String language,
    required String currency,
  }) async {
    final uri = Uri.parse('$baseUrl${AppConstants.aiChatEndpoint}');
    final res = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'message': message,
            'history': history,
            'today': today,
            'language': language,
            'currency': currency,
          }),
        )
        .timeout(const Duration(seconds: 25));

    return _decodeTransactionResponse(
      res,
      today: today,
      hasImage: false,
    );
  }

  Future<Map<String, dynamic>> scanReceipt({
    required String baseUrl,
    required String imageDataUrl,
    required String message,
    required String today,
    required String language,
    required String currency,
  }) async {
    final uri = Uri.parse('$baseUrl${AppConstants.aiReceiptEndpoint}');
    final res = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'message': message,
            'imageDataUrl': imageDataUrl,
            'today': today,
            'language': language,
            'currency': currency,
          }),
        )
        .timeout(const Duration(seconds: 25));

    return _decodeTransactionResponse(
      res,
      today: today,
      hasImage: true,
    );
  }

  Future<Map<String, dynamic>> fetchCritique({
    required String baseUrl,
    required CritiqueMetrics metrics,
    required double totalSavings,
    required double savingsTarget,
    required String language,
    required String currency,
  }) async {
    final uri = Uri.parse('$baseUrl${AppConstants.aiCritiqueEndpoint}');
    final res = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'topCategory': metrics.topCategory,
            'topCategoryAmount': metrics.topCategoryAmount,
            'totalExpenses': metrics.totalMonthlyExpenses,
            'totalSavings': totalSavings,
            'savingsTarget': savingsTarget,
            'daysSinceLastSaving': metrics.daysSinceLastSaving,
            'language': language,
            'currency': currency,
          }),
        )
        .timeout(const Duration(seconds: 25));

    if (res.statusCode != 200) {
      throw Exception(_extractErrorMessage(res, 'AI Critique Error (${res.statusCode})'));
    }

    final parsed = jsonDecode(res.body) as Map<String, dynamic>;
    if (parsed['critiques'] is List && (parsed['critiques'] as List).isNotEmpty) {
      return parsed;
    }

    return {
      'critiques': [
        'Keep tracking pengeluaran kamu biar cashflow makin rapi! 💪',
        'Sedikit demi sedikit, lama-lama jadi bukit! 🏔️✨',
        'Stay konsisten, financial glow up incoming! 📈✨',
      ],
    };
  }

  Map<String, dynamic> _decodeTransactionResponse(
    http.Response res, {
    required String today,
    required bool hasImage,
  }) {
    if (res.statusCode != 200) {
      throw Exception(_extractErrorMessage(res, 'AI API Error (${res.statusCode})'));
    }

    final parsed = jsonDecode(res.body) as Map<String, dynamic>;
    final double parsedAmount = parseRupiahAmount(parsed['amount']);
    final String rawReply = (parsed['reply'] ?? '').toString().trim();

    return {
      'date': parsed['date'] ?? today,
      'category': parsed['category'] ?? 'Others',
      'amount': parsedAmount,
      'description': parsed['description'] ?? '',
      'type': parsed['type'] ?? 'expense',
      'slangExplanation': parsed['slangExplanation'] ?? '',
      'reply': rawReply.isNotEmpty
          ? rawReply
          : (parsedAmount > 0
              ? '${parsed['description'] ?? 'Transaksi'} (${parsed['category'] ?? 'Others'}) udah dicatat! 🎉'
              : (hasImage
                  ? 'Struknya udah terlampir di bawah! Klik tombol Edit buat cek atau isi nominalnya ya! ✏💸'
                  : 'Halo bestie! Mau catat pengeluaran hari ini? Ketik aja kayak "jajan sate 75k" 💸')),
      'meta': parsed['meta'],
    };
  }

  String _extractErrorMessage(http.Response res, String fallback) {
    try {
      final errJson = jsonDecode(res.body);
      if (errJson is Map<String, dynamic> && errJson['error'] != null) {
        return errJson['error'].toString();
      }
    } catch (_) {}
    return fallback;
  }
}
