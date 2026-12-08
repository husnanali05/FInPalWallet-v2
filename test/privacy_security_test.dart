import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/screens/pin_lock_screen.dart';
import 'package:gen_z_personal_finance_tracker/utils/formatters.dart';
import 'package:gen_z_personal_finance_tracker/utils/pin_security.dart';

void main() {
  setUp(() {
    globalAppCurrency = 'IDR';
    globalPrivacyMask = false;
  });

  tearDown(() {
    globalAppCurrency = 'IDR';
    globalPrivacyMask = false;
  });

  group('PinSecurity SHA-256 & Salt Verification', () {
    test('sha256Hex matches standard FIPS 180-4 vectors for empty and ascii inputs', () {
      expect(
        PinSecurity.sha256Hex(''),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        PinSecurity.sha256Hex('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('validates 4-6 numeric PIN formats cleanly', () {
      expect(PinSecurity.isValidPinFormat('1234'), isTrue);
      expect(PinSecurity.isValidPinFormat('098765'), isTrue);
      expect(PinSecurity.isValidPinFormat('123'), isFalse);
      expect(PinSecurity.isValidPinFormat('1234567'), isFalse);
      expect(PinSecurity.isValidPinFormat('12ab'), isFalse);
      expect(() => PinSecurity.createConfig('12a4'), throwsArgumentError);
    });

    test('salted hash never stores plaintext PIN and enforces lockout after 5 failures', () {
      var cfg = PinSecurity.createConfig('2580');
      expect(cfg.isEnabled, isTrue);
      expect(cfg.pinLength, 4);
      expect(cfg.salt.length, 32);
      expect(jsonEncode(cfg.toJson()), isNot(contains('2580')));

      // Different salts produce different hashes for the same PIN
      final otherCfg = PinSecurity.createConfig('2580');
      expect(otherCfg.salt, isNot(cfg.salt));
      expect(otherCfg.pinHash, isNot(cfg.pinHash));

      final t0 = DateTime(2026, 12, 8, 12, 0, 0);
      for (int attempt = 1; attempt <= 4; attempt++) {
        final failRes = PinSecurity.verifyPin(
          config: cfg,
          enteredPin: '0000',
          now: t0,
        );
        expect(failRes.success, isFalse);
        expect(failRes.lockedOut, isFalse);
        expect(failRes.remainingAttempts, 5 - attempt);
        cfg = failRes.updatedConfig;
      }

      // 5th wrong attempt triggers lockout
      final lockedRes = PinSecurity.verifyPin(
        config: cfg,
        enteredPin: '0000',
        now: t0,
      );
      expect(lockedRes.success, isFalse);
      expect(lockedRes.lockedOut, isTrue);
      expect(lockedRes.remainingLockoutSeconds, 30);
      cfg = lockedRes.updatedConfig;

      // Even correct PIN fails while locked out
      final blockedSuccess = PinSecurity.verifyPin(
        config: cfg,
        enteredPin: '2580',
        now: t0.add(const Duration(seconds: 10)),
      );
      expect(blockedSuccess.success, isFalse);
      expect(blockedSuccess.lockedOut, isTrue);

      // After lockout expires, correct PIN unlocks and resets counters
      final unlockedRes = PinSecurity.verifyPin(
        config: cfg,
        enteredPin: '2580',
        now: t0.add(const Duration(seconds: 31)),
      );
      expect(unlockedRes.success, isTrue);
      expect(unlockedRes.lockedOut, isFalse);
      expect(unlockedRes.updatedConfig.failedAttempts, 0);
      expect(unlockedRes.updatedConfig.lockoutUntilMs, isNull);
    });
  });

  group('Full Privacy Masking', () {
    test('globalPrivacyMask hides formatted IDR/USD amounts and supports explicit bypass', () {
      expect(formatFullRupiah(1500000), contains('1.500.000'));
      expect(formatRupiah(75000), '75k');

      globalPrivacyMask = true;
      expect(formatFullRupiah(1500000), 'Rp ••••••');
      expect(formatRupiah(75000), '••••');
      expect(formatFullRupiah(1500000, respectPrivacy: false), contains('1.500.000'));

      globalAppCurrency = 'USD';
      expect(formatFullRupiah(120), '\$ ••••••');
      expect(formatRupiah(120), '••••');
    });
  });

  group('Privacy & PIN Lock Widget Tests', () {
    testWidgets('PinLockOverlay rejects wrong PIN and unlocks cleanly on correct keypad input',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var cfg = PinSecurity.createConfig('1357');
      bool unlocked = false;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setHostState) => PinLockOverlay(
              isDark: true,
              appLanguage: 'id',
              config: cfg,
              onConfigUpdated: (updated) => setHostState(() => cfg = updated),
              onUnlocked: () => unlocked = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter wrong PIN 0000
      for (final d in ['0', '0', '0', '0']) {
        await tester.tap(find.byKey(ValueKey('pin_key_$d')));
      }
      await tester.pumpAndSettle();
      expect(unlocked, isFalse);
      expect(find.byKey(const ValueKey('pin_error_text')), findsOneWidget);

      // Enter correct PIN 1357
      for (final d in ['1', '3', '5', '7']) {
        await tester.tap(find.byKey(ValueKey('pin_key_$d')));
      }
      await tester.pumpAndSettle();
      expect(unlocked, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PrivacySecurityScreen toggles privacy masking and configures 4-digit PIN cleanly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool privacyEnabled = false;
      PinLockConfig savedPinCfg = PinLockConfig.disabled;

      await tester.pumpWidget(
        MaterialApp(
          home: PrivacySecurityScreen(
            isDark: false,
            appLanguage: 'id',
            isPrivacyMaskEnabled: false,
            pinConfig: PinLockConfig.disabled,
            onPrivacyMaskChanged: (val) => privacyEnabled = val,
            onPinConfigChanged: (cfg) => savedPinCfg = cfg,
            onLockNow: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('privacy_mask_switch')));
      await tester.pumpAndSettle();
      expect(privacyEnabled, isTrue);
      expect(find.text('Rp ••••••'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('enable_pin_btn')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('pin_setup_input')),
        '4321',
      );
      await tester.enterText(
        find.byKey(const ValueKey('pin_setup_confirm_input')),
        '4321',
      );
      await tester.tap(find.byKey(const ValueKey('pin_setup_confirm_btn')));
      await tester.pumpAndSettle();

      expect(savedPinCfg.isEnabled, isTrue);
      expect(savedPinCfg.pinLength, 4);
      expect(PinSecurity.verifyPin(config: savedPinCfg, enteredPin: '4321').success, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
