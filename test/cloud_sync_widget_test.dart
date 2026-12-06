import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/screens/cloud_sync_screen.dart';
import 'package:gen_z_personal_finance_tracker/services/supabase_sync_service.dart';

void main() {
  testWidgets('CloudSyncScreen renders Guest Mode and validates auth inputs cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: CloudSyncScreen(
          isDark: true,
          appLanguage: 'id',
          cloudConfig: const CloudConfig(
            enabled: true,
            supabaseUrl: 'https://demo.supabase.co',
            supabaseAnonKey: 'anon-key',
          ),
          session: null,
          lastSyncedAt: null,
          autoSyncEnabled: true,
          isSyncing: false,
          localHasData: true,
          onSignIn: (_, __) async {},
          onSignUp: (_, __) async {},
          onSignOut: () async {},
          onSyncNow: () async {},
          onToggleAutoSync: (_) async {},
          onSaveCustomConfig: (_, __) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mode Tamu (Offline-First)'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'invalid-email');
    await tester.tap(find.text('Masuk & Sinkronkan'));
    await tester.pump();

    expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
  });

  testWidgets('CloudSyncScreen renders Signed-In Cloud Sync panel cleanly without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final session = CloudSession(
      accessToken: 'tok',
      refreshToken: 'ref',
      userId: 'u1',
      email: 'husnan@finpal.app',
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CloudSyncScreen(
          isDark: true,
          appLanguage: 'en',
          cloudConfig: const CloudConfig(
            enabled: true,
            supabaseUrl: 'https://demo.supabase.co',
            supabaseAnonKey: 'anon-key',
          ),
          session: session,
          lastSyncedAt: DateTime(2026, 12, 6, 14, 30),
          autoSyncEnabled: true,
          isSyncing: false,
          localHasData: true,
          onSignIn: (_, __) async {},
          onSignUp: (_, __) async {},
          onSignOut: () async {},
          onSyncNow: () async {},
          onToggleAutoSync: (_) async {},
          onSaveCustomConfig: (_, __) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cloud Sync Active'), findsOneWidget);
    expect(find.textContaining('husnan@finpal.app'), findsOneWidget);
    expect(find.text('Sync Now (Merge & Push)'), findsOneWidget);
    expect(find.text('Sign Out (Switch to Guest Mode)'), findsOneWidget);
  });
}
