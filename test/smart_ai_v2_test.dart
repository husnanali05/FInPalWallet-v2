import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/models/models.dart';
import 'package:gen_z_personal_finance_tracker/services/ai_service.dart';
import 'package:gen_z_personal_finance_tracker/utils/ai_provider_badge.dart';
import 'package:gen_z_personal_finance_tracker/utils/image_compressor.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('AiProviderBadgeInfo', () {
    test('formats BYOK, Tier 1-3 (with Fallback), Tier 4, and null meta', () {
      expect(AiProviderBadgeInfo.fromMeta(null), isNull);
      expect(
        AiProviderBadgeInfo.fromMeta({'provider': 'groq', 'tier': 0})?.label,
        '🔑 BYOK',
      );
      expect(
        AiProviderBadgeInfo.fromMeta({
          'provider': 'gemini',
          'tier': 1,
          'fallbackUsed': false,
        })?.label,
        '⚡ Gemini • Tier 1',
      );
      expect(
        AiProviderBadgeInfo.fromMeta({
          'provider': 'groq',
          'tier': 2,
          'fallbackUsed': true,
        })?.label,
        '🚀 Groq • Tier 2 (Fallback)',
      );
      expect(
        AiProviderBadgeInfo.fromMeta({
          'provider': 'openrouter',
          'tier': 3,
          'fallbackUsed': true,
        })?.label,
        '🌐 OpenRouter • Tier 3 (Fallback)',
      );
      expect(
        AiProviderBadgeInfo.fromMeta({
          'provider': 'local-fallback',
          'tier': 4,
          'fallbackUsed': true,
        })?.label,
        '🧠 Smart Offline • Tier 4',
      );
    });
  });

  group('AiService multi-transaction parsing & provider badge', () {
    test('parses multi-transaction array with Rupiah formatting and provider badge', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/api/ai/chat');
        return http.Response(
          jsonEncode({
            'transactions': [
              {
                'date': '2026-12-07',
                'category': 'Food',
                'amount': '25.000',
                'description': 'Kopi Susu',
                'type': 'expense',
                'slangExplanation': 'Coffee boost!',
              },
              {
                'date': '2026-12-07',
                'category': 'Transport',
                'amount': '18.000',
                'description': 'Gojek',
                'type': 'expense',
                'slangExplanation': 'Safe ride!',
              },
            ],
            'reply': '2 transaksi dicatat!',
            'meta': {
              'provider': 'gemini',
              'tier': 1,
              'model': 'gemini-2.5-flash',
              'fallbackUsed': false,
              'attempts': [],
            },
          }),
          200,
        );
      });

      final service = AiService(client: client);
      final res = await service.sendChat(
        baseUrl: 'https://finpal.vercel.app',
        message: 'beli kopi 25k sama naik gojek 18k',
        history: const [],
        today: '2026-12-07',
        language: 'id',
        currency: 'IDR',
      );

      final txs = res['transactions'] as List<dynamic>;
      expect(txs.length, 2);
      expect((txs[0] as Map)['amount'], 25000.0);
      expect((txs[1] as Map)['amount'], 18000.0);
      expect(res['providerBadge'], '⚡ Gemini • Tier 1');
    });
  });

  group('ChatMessage multi-transaction persistence', () {
    test('round-trips extractedTransactions + aiProviderLabel and supports legacy single tx', () {
      const msg = ChatMessage(
        id: 'm-1',
        sender: 'finpal',
        text: '2 transaksi siap!',
        timestamp: '10:00 AM',
        aiProviderLabel: '⚡ Gemini • Tier 1',
        extractedTransaction: Transaction(
          id: 'tx-1',
          date: '2026-12-07',
          category: 'Food',
          amount: 25000,
          description: 'Kopi',
          type: 'expense',
        ),
        extractedTransactions: [
          Transaction(
            id: 'tx-1',
            date: '2026-12-07',
            category: 'Food',
            amount: 25000,
            description: 'Kopi',
            type: 'expense',
          ),
          Transaction(
            id: 'tx-2',
            date: '2026-12-07',
            category: 'Transport',
            amount: 18000,
            description: 'Gojek',
            type: 'expense',
          ),
        ],
      );

      final restored = ChatMessage.fromJson(msg.toJson());
      expect(restored.allExtractedTransactions.length, 2);
      expect(restored.aiProviderLabel, '⚡ Gemini • Tier 1');

      final legacy = ChatMessage.fromJson({
        'id': 'm-old',
        'sender': 'finpal',
        'text': 'Old single tx',
        'timestamp': '09:00 AM',
        'extractedTransaction': {
          'id': 'tx-old',
          'date': '2026-12-01',
          'category': 'Food',
          'amount': 30000,
          'description': 'Sate',
          'type': 'expense',
        },
      });
      expect(legacy.allExtractedTransactions.length, 1);
      expect(legacy.allExtractedTransactions.first.id, 'tx-old');
    });
  });

  group('Image compressor models & stub', () {
    test('formats compression summary and returns valid dataUrl on stub', () async {
      const sample = CompressedImageResult(
        base64Data: 'AAAA',
        mimeType: 'image/jpeg',
        originalBytes: 1572864,
        compressedBytes: 120 * 1024,
        wasCompressed: true,
      );
      expect(sample.dataUrl, 'data:image/jpeg;base64,AAAA');
      expect(sample.sizeSummaryLabel, '1.5 MB → 120 KB');

      final rawBytes = Uint8List.fromList([1, 2, 3, 4]);
      final stubRes = await compressReceiptImage(
        bytes: rawBytes,
        originalMime: 'image/png',
      );
      expect(stubRes.compressedBytes, 4);
      expect(stubRes.dataUrl.startsWith('data:image/png;base64,'), isTrue);
    });
  });
}
