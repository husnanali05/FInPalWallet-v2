import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/services/ai_service.dart';
import 'package:gen_z_personal_finance_tracker/utils/finance_calculators.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('AiService', () {
    test('sendChat sends structured payload without system prompt/model and parses Rupiah string', () async {
      late Map<String, dynamic> capturedBody;
      final client = MockClient((req) async {
        expect(req.url.path, '/api/ai/chat');
        capturedBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'date': '2026-12-06',
            'category': 'Food',
            'amount': 'Rp 75.000',
            'description': 'Sate',
            'type': 'expense',
            'slangExplanation': 'Mantap!',
            'reply': 'Sate 75k dicatat!',
          }),
          200,
        );
      });

      final service = AiService(client: client);
      final result = await service.sendChat(
        baseUrl: 'https://finpal.vercel.app',
        message: 'jajan sate 75k',
        history: const [],
        today: '2026-12-06',
        language: 'id',
        currency: 'IDR',
      );

      expect(capturedBody.containsKey('model'), isFalse);
      expect(capturedBody.containsKey('messages'), isFalse);
      expect(capturedBody['message'], 'jajan sate 75k');
      expect(result['amount'], 75000.0);
      expect(result['category'], 'Food');
    });

    test('scanReceipt posts to /api/ai/receipt with imageDataUrl', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/api/ai/receipt');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['imageDataUrl'], 'data:image/png;base64,AAAA');
        return http.Response(
          jsonEncode({
            'date': '2026-12-06',
            'category': 'Shopping',
            'amount': 125000,
            'description': 'Indomaret',
            'type': 'expense',
            'slangExplanation': 'Belanja bulanan',
            'reply': 'Struk Indomaret 125k dicatat!',
          }),
          200,
        );
      });

      final service = AiService(client: client);
      final result = await service.scanReceipt(
        baseUrl: 'https://finpal.vercel.app',
        imageDataUrl: 'data:image/png;base64,AAAA',
        message: '',
        today: '2026-12-06',
        language: 'id',
        currency: 'IDR',
      );

      expect(result['amount'], 125000.0);
      expect(result['description'], 'Indomaret');
    });

    test('fetchCritique posts metrics to /api/ai/critique and returns critiques', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/api/ai/critique');
        return http.Response(
          jsonEncode({
            'critiques': ['Tip 1', 'Tip 2', 'Tip 3'],
          }),
          200,
        );
      });

      final service = AiService(client: client);
      final result = await service.fetchCritique(
        baseUrl: 'https://finpal.vercel.app',
        metrics: const CritiqueMetrics(
          topCategory: 'Food',
          topCategoryAmount: 200000,
          totalMonthlyExpenses: 350000,
          daysSinceLastSaving: 2,
        ),
        totalSavings: 1000000,
        savingsTarget: 5000000,
        language: 'id',
        currency: 'IDR',
      );

      expect((result['critiques'] as List).length, 3);
    });
  });
}
