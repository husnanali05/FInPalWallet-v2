import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/models/gamification_state.dart';
import 'package:gen_z_personal_finance_tracker/models/transaction.dart';
import 'package:gen_z_personal_finance_tracker/screens/gamification_screen.dart';
import 'package:gen_z_personal_finance_tracker/utils/formatters.dart';
import 'package:gen_z_personal_finance_tracker/utils/gamification_engine.dart';
import 'package:gen_z_personal_finance_tracker/utils/vault_snapshot.dart';

void main() {
  setUp(() {
    globalAppCurrency = 'IDR';
  });

  group('GamificationEngine Streak Calculation', () {
    test('counts consecutive days ending today and detects at-risk streak ending yesterday', () {
      final txs = [
        const Transaction(
          id: 't1',
          date: '2026-12-04',
          category: 'Food',
          amount: 20000,
          description: 'Makan',
          type: 'expense',
        ),
        const Transaction(
          id: 't2',
          date: '2026-12-05',
          category: 'Food',
          amount: 25000,
          description: 'Kopi',
          type: 'expense',
        ),
        const Transaction(
          id: 't3',
          date: '2026-12-06',
          category: 'Transport',
          amount: 15000,
          description: 'Ojek',
          type: 'expense',
        ),
      ];

      // On Dec 6: active today -> streak = 3, not at risk
      final onDec6 = GamificationEngine.computeStreak(
        transactions: txs,
        checkInDates: const [],
        now: DateTime(2026, 12, 6),
      );
      expect(onDec6.currentStreak, 3);
      expect(onDec6.longestStreak, 3);
      expect(onDec6.checkedInToday, isTrue);
      expect(onDec6.isAtRiskToday, isFalse);

      // On Dec 7 with no tx yet: streak = 3, at risk today
      final onDec7 = GamificationEngine.computeStreak(
        transactions: txs,
        checkInDates: const [],
        now: DateTime(2026, 12, 7),
      );
      expect(onDec7.currentStreak, 3);
      expect(onDec7.checkedInToday, isFalse);
      expect(onDec7.isAtRiskToday, isTrue);

      // Zero-spend check-in on Dec 7 extends streak to 4 cleanly
      final afterCheckIn = GamificationEngine.recordZeroSpendCheckIn(
        GamificationState.empty,
        now: DateTime(2026, 12, 7),
      );
      final onDec7Checked = GamificationEngine.computeStreak(
        transactions: txs,
        checkInDates: afterCheckIn.checkInDates,
        now: DateTime(2026, 12, 7),
      );
      expect(onDec7Checked.currentStreak, 4);
      expect(onDec7Checked.longestStreak, 4);
      expect(onDec7Checked.checkedInToday, isTrue);

      // Skipping Dec 7 and checking on Dec 8 breaks currentStreak to 0, keeps longest=3
      final onDec8 = GamificationEngine.computeStreak(
        transactions: txs,
        checkInDates: const [],
        now: DateTime(2026, 12, 8),
      );
      expect(onDec8.currentStreak, 0);
      expect(onDec8.longestStreak, 3);
      expect(onDec8.isAtRiskToday, isFalse);
    });
  });

  group('GamificationEngine No-Spend Challenge', () {
    test('completes 3-day challenge after clean days and ignores exempted essentials', () {
      var state = GamificationEngine.startChallenge(
        GamificationState.empty,
        title: 'No-Spend 3 Hari',
        targetDays: 3, // Dec 4, Dec 5, Dec 6
        allowedCategories: const ['Transport', 'Health'],
        now: DateTime(2026, 12, 4),
      );

      // Exempt Transport expense on Dec 5 must not break the challenge
      final txs = [
        const Transaction(
          id: 'tx-bus',
          date: '2026-12-05',
          category: 'Transport',
          amount: 12000,
          description: 'Transjakarta',
          type: 'expense',
        ),
      ];

      final completedSync = GamificationEngine.syncState(
        state: state,
        transactions: txs,
        now: DateTime(2026, 12, 7),
      );
      expect(completedSync.challengeEvaluation!.newlyCompleted, isTrue);
      expect(
        completedSync.updatedState.activeChallenge!.status,
        NoSpendChallengeStatus.completed,
      );
      expect(completedSync.updatedState.completedChallengesCount, 1);

      // Re-syncing must NOT double-increment completedChallengesCount
      final reSync = GamificationEngine.syncState(
        state: completedSync.updatedState,
        transactions: txs,
        now: DateTime(2026, 12, 8),
      );
      expect(reSync.updatedState.completedChallengesCount, 1);
    });

    test('fails challenge immediately when a non-exempt expense exceeds dailyCap', () {
      final state = GamificationEngine.startChallenge(
        GamificationState.empty,
        title: 'No-Spend 3 Hari',
        targetDays: 3,
        allowedCategories: const ['Transport'],
        now: DateTime(2026, 12, 7),
      );

      final txs = [
        const Transaction(
          id: 'tx-boba',
          date: '2026-12-07',
          category: 'Food',
          amount: 28000,
          description: 'Boba',
          type: 'expense',
        ),
      ];

      final res = GamificationEngine.syncState(
        state: state,
        transactions: txs,
        now: DateTime(2026, 12, 7),
      );
      expect(res.challengeEvaluation!.newlyFailed, isTrue);
      expect(
        res.updatedState.activeChallenge!.status,
        NoSpendChallengeStatus.failed,
      );
      expect(res.updatedState.activeChallenge!.failedDate, '2026-12-07');
    });

    test('1-day No-Spend completes immediately on same day after Zero-Spend check-in', () {
      var state = GamificationEngine.startChallenge(
        GamificationState.empty,
        title: 'No-Spend 1 Hari',
        targetDays: 1,
        now: DateTime(2026, 12, 7),
      );
      state = GamificationEngine.recordZeroSpendCheckIn(
        state,
        now: DateTime(2026, 12, 7),
      );

      final res = GamificationEngine.syncState(
        state: state,
        transactions: const [],
        now: DateTime(2026, 12, 7),
      );
      expect(res.challengeEvaluation!.newlyCompleted, isTrue);
      expect(res.updatedState.completedChallengesCount, 1);
    });

    test('VaultSnapshot & VaultMergeEngine round-trip and union gamification state', () {
      const localGamification = GamificationState(
        checkInDates: ['2026-12-06', '2026-12-07'],
        completedChallengesCount: 2,
        longestStreakRecorded: 5,
        activeChallenge: NoSpendChallenge(
          id: 'nospend-1',
          title: 'No-Spend 3 Hari',
          targetDays: 3,
          startDate: '2026-12-06',
        ),
      );
      const remoteGamification = GamificationState(
        checkInDates: ['2026-12-05', '2026-12-06'],
        completedChallengesCount: 1,
        longestStreakRecorded: 7,
      );

      const localSnap = VaultSnapshot(
        exportedAt: '2026-12-07T00:00:00Z',
        gamification: localGamification,
      );
      final parsed = VaultSnapshot.parseBackupInput(localSnap.toPrettyJson());
      expect(parsed.gamification.checkInDates, ['2026-12-06', '2026-12-07']);
      expect(parsed.gamification.completedChallengesCount, 2);

      final merged = VaultMergeEngine.resolve(
        local: localSnap,
        remote: const VaultSnapshot(
          exportedAt: '2026-12-06T00:00:00Z',
          gamification: remoteGamification,
        ),
        strategy: VaultMergeStrategy.merge,
      );
      expect(
        merged.gamification.checkInDates,
        ['2026-12-05', '2026-12-06', '2026-12-07'],
      );
      expect(merged.gamification.completedChallengesCount, 2);
      expect(merged.gamification.longestStreakRecorded, 7);
      expect(merged.gamification.activeChallenge?.id, 'nospend-1');
    });
  });

  group('GamificationScreen Widget Tests', () {
    testWidgets('checks in, starts 3-day No-Spend, and resets cleanly on 375x812',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      GamificationState latestState = GamificationState.empty;

      await tester.pumpWidget(
        MaterialApp(
          home: GamificationScreen(
            isDark: true,
            appLanguage: 'id',
            initialState: GamificationState.empty,
            transactions: const [],
            onStateChanged: (updated) => latestState = updated,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('zero_spend_checkin_btn')));
      await tester.pumpAndSettle();
      expect(latestState.checkInDates.length, 1);

      final startBtn = find.byKey(const ValueKey('start_nospend_3d'));
      await tester.ensureVisible(startBtn);
      await tester.tap(startBtn);
      await tester.pumpAndSettle();
      expect(latestState.activeChallenge, isNotNull);
      expect(latestState.activeChallenge!.targetDays, 3);
      expect(find.text('No-Spend 3 Hari'), findsOneWidget);

      final resetBtn = find.byKey(const ValueKey('reset_challenge_btn'));
      await tester.ensureVisible(resetBtn);
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();
      expect(latestState.activeChallenge, isNull);
      expect(tester.takeException(), isNull);
    });
  });
}
