import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/models/models.dart';
import 'package:gen_z_personal_finance_tracker/services/supabase_sync_service.dart';
import 'package:gen_z_personal_finance_tracker/utils/vault_snapshot.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const testConfig = CloudConfig(
    enabled: true,
    supabaseUrl: 'https://proj.supabase.co',
    supabaseAnonKey: 'anon-key-xyz',
  );

  group('SupabaseSyncService', () {
    test('fetchCloudConfig parses enabled config and falls back cleanly on error', () async {
      final okClient = MockClient((req) async {
        expect(req.url.path, '/api/config');
        return http.Response(
          jsonEncode({
            'cloudSyncEnabled': true,
            'supabaseUrl': 'https://demo.supabase.co/',
            'supabaseAnonKey': 'pub-anon',
          }),
          200,
        );
      });

      final service = SupabaseSyncService(client: okClient);
      final cfg = await service.fetchCloudConfig('https://finpal.vercel.app');
      expect(cfg.enabled, isTrue);
      expect(cfg.supabaseUrl, 'https://demo.supabase.co');
      expect(cfg.supabaseAnonKey, 'pub-anon');

      final failClient = MockClient((_) async => http.Response('err', 500));
      final disabledCfg = await SupabaseSyncService(client: failClient)
          .fetchCloudConfig('https://finpal.vercel.app');
      expect(disabledCfg.enabled, isFalse);
    });

    test('signIn and signUp persist session and handle email confirmation response', () async {
      final client = MockClient((req) async {
        expect(req.headers['apikey'], 'anon-key-xyz');
        if (req.url.path.endsWith('/token')) {
          return http.Response(
            jsonEncode({
              'access_token': 'jwt-access-123',
              'refresh_token': 'jwt-refresh-456',
              'expires_in': 3600,
              'user': {'id': 'user-uuid-1', 'email': 'ali@example.com'},
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/signup')) {
          return http.Response(
            jsonEncode({'user': {'id': 'user-uuid-2', 'email': 'new@example.com'}}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = SupabaseSyncService(client: client);
      final session = await service.signIn(
        config: testConfig,
        email: 'ali@example.com',
        password: 'password123',
      );
      expect(session.userId, 'user-uuid-1');
      expect(session.accessToken, 'jwt-access-123');

      final loaded = await service.loadSavedSession();
      expect(loaded?.email, 'ali@example.com');

      expect(
        () => service.signUp(
          config: testConfig,
          email: 'new@example.com',
          password: 'password123',
        ),
        throwsA(isA<CloudAuthException>().having((e) => e.statusCode, 'statusCode', 202)),
      );
    });

    test('pushVault and pullVault send proper RLS headers and round-trip VaultSnapshot', () async {
      final session = CloudSession(
        accessToken: 'jwt-abc',
        refreshToken: 'ref-abc',
        userId: 'user-uuid-1',
        email: 'ali@example.com',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

      const snapshot = VaultSnapshot(
        exportedAt: '2026-12-06T12:00:00Z',
        transactions: [
          Transaction(
            id: 'tx-sync-1',
            date: '2026-12-06',
            category: 'Food',
            amount: 42000,
            description: 'Nasi Goreng',
            type: 'expense',
          ),
        ],
      );

      late Map<String, dynamic> storedRow;

      final client = MockClient((req) async {
        expect(req.headers['apikey'], 'anon-key-xyz');
        expect(req.headers['Authorization'], 'Bearer jwt-abc');

        if (req.method == 'POST' && req.url.path == '/rest/v1/finpal_vaults') {
          expect(req.headers['Prefer'], contains('resolution=merge-duplicates'));
          storedRow = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode([
              {'updated_at': '2026-12-06T12:01:00Z'}
            ]),
            201,
          );
        }

        if (req.method == 'GET' && req.url.path == '/rest/v1/finpal_vaults') {
          return http.Response(
            jsonEncode([
              {
                'payload': storedRow['payload'],
                'updated_at': '2026-12-06T12:01:00Z',
                'schema_version': 2,
              }
            ]),
            200,
          );
        }

        return http.Response('[]', 200);
      });

      final service = SupabaseSyncService(client: client);
      final syncedAt = await service.pushVault(
        config: testConfig,
        session: session,
        snapshot: snapshot,
      );
      expect(syncedAt.year, 2026);

      final pulled = await service.pullVault(config: testConfig, session: session);
      expect(pulled, isNotNull);
      expect(pulled!.snapshot.transactions.length, 1);
      expect(pulled.snapshot.transactions.first.id, 'tx-sync-1');
    });
  });
}
