import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/constants.dart';
import '../utils/vault_snapshot.dart';

class CloudAuthException implements Exception {
  final String message;
  final int? statusCode;

  const CloudAuthException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class CloudConfig {
  final bool enabled;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final bool isCustomOverride;

  const CloudConfig({
    required this.enabled,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    this.isCustomOverride = false,
  });

  static const disabled = CloudConfig(
    enabled: false,
    supabaseUrl: '',
    supabaseAnonKey: '',
  );
}

class CloudSession {
  final String accessToken;
  final String refreshToken;
  final String userId;
  final String email;
  final DateTime expiresAt;

  const CloudSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.email,
    required this.expiresAt,
  });

  bool get isExpiredOrExpiringSoon =>
      DateTime.now().toUtc().isAfter(expiresAt.subtract(const Duration(seconds: 45)));

  Map<String, dynamic> toJson() => {
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'userId': userId,
        'email': email,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };

  factory CloudSession.fromJson(Map<String, dynamic> json) => CloudSession(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String? ?? '',
        userId: json['userId'] as String,
        email: json['email'] as String? ?? '',
        expiresAt: DateTime.parse(json['expiresAt'] as String),
      );
}

class CloudVaultRecord {
  final VaultSnapshot snapshot;
  final DateTime updatedAt;

  const CloudVaultRecord({
    required this.snapshot,
    required this.updatedAt,
  });
}

/// Pure-HTTP Supabase Free Tier client (Auth + PostgreSQL REST + RLS).
class SupabaseSyncService {
  static const String sessionPrefsKey = 'finpal_cloud_session_v1';
  static const String lastSyncPrefsKey = 'finpal_cloud_last_sync_v1';
  static const String autoSyncPrefsKey = 'finpal_cloud_auto_sync_v1';
  static const String customUrlPrefsKey = 'finpal_custom_supabase_url';
  static const String customKeyPrefsKey = 'finpal_custom_supabase_anon_key';

  final http.Client _client;

  SupabaseSyncService({http.Client? client}) : _client = client ?? http.Client();

  Future<CloudConfig> fetchCloudConfig(String apiBaseUrl) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final customUrl =
          (prefs.getString(customUrlPrefsKey) ?? '').trim().replaceFirst(RegExp(r'/+$'), '');
      final customKey = (prefs.getString(customKeyPrefsKey) ?? '').trim();
      if (customUrl.startsWith('https://') && customKey.isNotEmpty) {
        return CloudConfig(
          enabled: true,
          supabaseUrl: customUrl,
          supabaseAnonKey: customKey,
          isCustomOverride: true,
        );
      }
    } catch (_) {}

    try {
      final uri = Uri.parse('$apiBaseUrl${AppConstants.configEndpoint}');
      final res = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return CloudConfig.disabled;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final enabled = body['cloudSyncEnabled'] == true;
      final url = (body['supabaseUrl'] as String? ?? '').trim().replaceFirst(RegExp(r'/+$'), '');
      final key = (body['supabaseAnonKey'] as String? ?? '').trim();
      if (enabled && url.isNotEmpty && key.isNotEmpty) {
        return CloudConfig(
          enabled: true,
          supabaseUrl: url,
          supabaseAnonKey: key,
        );
      }
    } catch (_) {}

    return CloudConfig.disabled;
  }

  Future<void> saveCustomConfig({
    required String supabaseUrl,
    required String supabaseAnonKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanUrl = supabaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    final cleanKey = supabaseAnonKey.trim();
    if (cleanUrl.isEmpty || cleanKey.isEmpty) {
      await prefs.remove(customUrlPrefsKey);
      await prefs.remove(customKeyPrefsKey);
      return;
    }
    await prefs.setString(customUrlPrefsKey, cleanUrl);
    await prefs.setString(customKeyPrefsKey, cleanKey);
  }

  Future<CloudSession?> loadSavedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(sessionPrefsKey);
      if (raw == null || raw.isEmpty) return null;
      return CloudSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(CloudSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(sessionPrefsKey, jsonEncode(session.toJson()));
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(sessionPrefsKey);
  }

  Future<CloudSession> signUp({
    required CloudConfig config,
    required String email,
    required String password,
  }) async {
    _assertEnabled(config);
    final res = await _client
        .post(
          Uri.parse('${config.supabaseUrl}/auth/v1/signup'),
          headers: _baseHeaders(config),
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 15));

    final body = _decodeJsonMap(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw CloudAuthException(
        _extractSupabaseError(body, 'Sign up failed (${res.statusCode}).'),
        statusCode: res.statusCode,
      );
    }

    if (body['access_token'] == null) {
      throw const CloudAuthException(
        'Akun berhasil dibuat! Silakan cek inbox email Anda untuk verifikasi lalu Sign In.',
        statusCode: 202,
      );
    }

    final session = _parseSessionResponse(body, fallbackEmail: email.trim());
    await saveSession(session);
    return session;
  }

  Future<CloudSession> signIn({
    required CloudConfig config,
    required String email,
    required String password,
  }) async {
    _assertEnabled(config);
    final res = await _client
        .post(
          Uri.parse('${config.supabaseUrl}/auth/v1/token?grant_type=password'),
          headers: _baseHeaders(config),
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 15));

    final body = _decodeJsonMap(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw CloudAuthException(
        _extractSupabaseError(body, 'Login failed (${res.statusCode}).'),
        statusCode: res.statusCode,
      );
    }

    final session = _parseSessionResponse(body, fallbackEmail: email.trim());
    await saveSession(session);
    return session;
  }

  Future<CloudSession> refreshSession({
    required CloudConfig config,
    required CloudSession session,
  }) async {
    _assertEnabled(config);
    if (session.refreshToken.isEmpty) {
      throw const CloudAuthException('Session expired. Please sign in again.', statusCode: 401);
    }
    final res = await _client
        .post(
          Uri.parse('${config.supabaseUrl}/auth/v1/token?grant_type=refresh_token'),
          headers: _baseHeaders(config),
          body: jsonEncode({'refresh_token': session.refreshToken}),
        )
        .timeout(const Duration(seconds: 15));

    final body = _decodeJsonMap(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      await clearSession();
      throw CloudAuthException(
        _extractSupabaseError(body, 'Session expired. Please sign in again.'),
        statusCode: res.statusCode,
      );
    }

    final refreshed = _parseSessionResponse(body, fallbackEmail: session.email);
    await saveSession(refreshed);
    return refreshed;
  }

  Future<void> signOut({
    required CloudConfig config,
    required CloudSession session,
  }) async {
    if (config.enabled) {
      try {
        await _client
            .post(
              Uri.parse('${config.supabaseUrl}/auth/v1/logout'),
              headers: _authHeaders(config, session.accessToken),
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    await clearSession();
  }

  Future<CloudVaultRecord?> pullVault({
    required CloudConfig config,
    required CloudSession session,
  }) async {
    _assertEnabled(config);
    final uri = Uri.parse(
      '${config.supabaseUrl}/rest/v1/finpal_vaults'
      '?user_id=eq.${Uri.encodeComponent(session.userId)}'
      '&select=payload,updated_at,schema_version',
    );
    final res = await _client
        .get(uri, headers: _authHeaders(config, session.accessToken))
        .timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final errBody = _decodeJsonMap(res.body);
      throw CloudAuthException(
        _extractSupabaseError(errBody, 'Failed to pull cloud vault (${res.statusCode}).'),
        statusCode: res.statusCode,
      );
    }

    final list = jsonDecode(res.body);
    if (list is! List || list.isEmpty) return null;

    final row = Map<String, dynamic>.from(list.first as Map);
    final payload = row['payload'] is Map
        ? Map<String, dynamic>.from(row['payload'] as Map)
        : <String, dynamic>{};
    final updatedAtStr = row['updated_at'] as String?;
    final updatedAt = updatedAtStr != null
        ? (DateTime.tryParse(updatedAtStr)?.toUtc() ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();

    return CloudVaultRecord(
      snapshot: VaultSnapshot.fromJson(payload),
      updatedAt: updatedAt,
    );
  }

  Future<DateTime> pushVault({
    required CloudConfig config,
    required CloudSession session,
    required VaultSnapshot snapshot,
    String deviceId = 'web',
  }) async {
    _assertEnabled(config);
    final uri = Uri.parse(
      '${config.supabaseUrl}/rest/v1/finpal_vaults?on_conflict=user_id',
    );
    final headers = {
      ..._authHeaders(config, session.accessToken),
      'Prefer': 'resolution=merge-duplicates,return=representation',
    };

    final body = {
      'user_id': session.userId,
      'schema_version': snapshot.schemaVersion,
      'device_id': deviceId,
      'payload': snapshot.toJson(sanitizeReceipts: true),
    };

    final res = await _client
        .post(uri, headers: headers, body: jsonEncode(body))
        .timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final errBody = _decodeJsonMap(res.body);
      throw CloudAuthException(
        _extractSupabaseError(errBody, 'Failed to sync to cloud (${res.statusCode}).'),
        statusCode: res.statusCode,
      );
    }

    DateTime syncedAt = DateTime.now().toUtc();
    try {
      final rows = jsonDecode(res.body);
      if (rows is List && rows.isNotEmpty && rows.first is Map) {
        final rawUpdated = (rows.first as Map)['updated_at'] as String?;
        if (rawUpdated != null) {
          syncedAt = DateTime.tryParse(rawUpdated)?.toUtc() ?? syncedAt;
        }
      }
    } catch (_) {}

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(lastSyncPrefsKey, syncedAt.toIso8601String());
    } catch (_) {}

    return syncedAt;
  }

  void _assertEnabled(CloudConfig config) {
    if (!config.enabled || config.supabaseUrl.isEmpty || config.supabaseAnonKey.isEmpty) {
      throw const CloudAuthException(
        'Cloud Sync belum dikonfigurasi. Tambahkan SUPABASE_URL & SUPABASE_ANON_KEY terlebih dahulu.',
      );
    }
  }

  Map<String, String> _baseHeaders(CloudConfig config) => {
        'Content-Type': 'application/json',
        'apikey': config.supabaseAnonKey,
      };

  Map<String, String> _authHeaders(CloudConfig config, String accessToken) => {
        ..._baseHeaders(config),
        'Authorization': 'Bearer $accessToken',
      };

  Map<String, dynamic> _decodeJsonMap(String raw) {
    try {
      final parsed = jsonDecode(raw);
      if (parsed is Map<String, dynamic>) return parsed;
      if (parsed is Map) return Map<String, dynamic>.from(parsed);
    } catch (_) {}
    return {};
  }

  String _extractSupabaseError(Map<String, dynamic> body, String fallback) {
    final msg = body['error_description'] ?? body['msg'] ?? body['message'] ?? body['error'];
    if (msg is String && msg.trim().isNotEmpty) return msg.trim();
    return fallback;
  }

  CloudSession _parseSessionResponse(
    Map<String, dynamic> body, {
    required String fallbackEmail,
  }) {
    final accessToken = body['access_token'] as String? ?? '';
    final refreshToken = body['refresh_token'] as String? ?? '';
    final expiresIn = (body['expires_in'] as num?)?.toInt() ?? 3600;
    final userObj = body['user'] is Map
        ? Map<String, dynamic>.from(body['user'] as Map)
        : <String, dynamic>{};
    final userId = userObj['id'] as String? ?? '';
    final email = userObj['email'] as String? ?? fallbackEmail;

    if (accessToken.isEmpty || userId.isEmpty) {
      throw const CloudAuthException('Invalid authentication response from Supabase.');
    }

    return CloudSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: userId,
      email: email,
      expiresAt: DateTime.now().toUtc().add(Duration(seconds: expiresIn)),
    );
  }
}
