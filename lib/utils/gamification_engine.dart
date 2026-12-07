import 'dart:math' as math;

import '../models/gamification_state.dart';
import '../models/transaction.dart';

/// Activity status for a single day in the 7-day streak calendar strip.
class StreakDayStatus {
  final String date; // yyyy-MM-dd
  final int weekday; // 1 = Monday .. 7 = Sunday
  final bool isActive;
  final bool isToday;

  const StreakDayStatus({
    required this.date,
    required this.weekday,
    required this.isActive,
    required this.isToday,
  });
}

/// Summary of the user's daily tracking streak.
class StreakSnapshot {
  final int currentStreak;
  final int longestStreak;
  final bool checkedInToday;
  final bool isAtRiskToday;
  final int totalActiveDays;
  final List<StreakDayStatus> last7Days;

  const StreakSnapshot({
    required this.currentStreak,
    required this.longestStreak,
    required this.checkedInToday,
    required this.isAtRiskToday,
    required this.totalActiveDays,
    required this.last7Days,
  });
}

/// Evaluation status for one day inside a No-Spend Challenge.
class ChallengeDayProgress {
  final String date;
  final double spent;
  final bool isFuture;
  final bool isToday;
  final bool passed;
  final bool failed;

  const ChallengeDayProgress({
    required this.date,
    required this.spent,
    required this.isFuture,
    required this.isToday,
    required this.passed,
    required this.failed,
  });
}

/// Complete evaluation of an active/completed/failed No-Spend Challenge.
class ChallengeEvaluation {
  final NoSpendChallenge updatedChallenge;
  final int passedDays;
  final int remainingDays;
  final double todaySpent;
  final double? failedAmount;
  final bool newlyCompleted;
  final bool newlyFailed;
  final List<ChallengeDayProgress> days;

  const ChallengeEvaluation({
    required this.updatedChallenge,
    required this.passedDays,
    required this.remainingDays,
    required this.todaySpent,
    required this.failedAmount,
    required this.newlyCompleted,
    required this.newlyFailed,
    required this.days,
  });
}

/// Synchronized snapshot of GamificationState, StreakSnapshot, and ChallengeEvaluation.
class GamificationSyncResult {
  final GamificationState updatedState;
  final StreakSnapshot streak;
  final ChallengeEvaluation? challengeEvaluation;

  const GamificationSyncResult({
    required this.updatedState,
    required this.streak,
    this.challengeEvaluation,
  });
}

/// Pure engine for Daily Tracking Streak & No-Spend Challenge evaluation (`T-016`).
class GamificationEngine {
  GamificationEngine._();

  static String formatLocalDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static DateTime? tryParseLocalDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parts = trimmed.split('-');
    if (parts.length >= 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final dayPart = parts[2].length >= 2 ? parts[2].substring(0, 2) : parts[2];
      final d = int.tryParse(dayPart);
      if (y != null && m != null && d != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, m, d);
      }
    }
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static StreakSnapshot computeStreak({
    required List<Transaction> transactions,
    required List<String> checkInDates,
    int longestStreakRecorded = 0,
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final todayStr = formatLocalDate(today);
    final yesterdayStr = formatLocalDate(yesterday);

    final Set<String> activeDates = {};
    for (final tx in transactions) {
      final parsed = tryParseLocalDate(tx.date);
      if (parsed != null && !parsed.isAfter(today)) {
        activeDates.add(formatLocalDate(parsed));
      }
    }
    for (final d in checkInDates) {
      final parsed = tryParseLocalDate(d);
      if (parsed != null && !parsed.isAfter(today)) {
        activeDates.add(formatLocalDate(parsed));
      }
    }

    final bool checkedInToday = activeDates.contains(todayStr);
    int currentStreak = 0;
    bool isAtRiskToday = false;

    if (checkedInToday) {
      DateTime cursor = today;
      while (activeDates.contains(formatLocalDate(cursor))) {
        currentStreak++;
        cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
      }
    } else if (activeDates.contains(yesterdayStr)) {
      isAtRiskToday = true;
      DateTime cursor = yesterday;
      while (activeDates.contains(formatLocalDate(cursor))) {
        currentStreak++;
        cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
      }
    }

    int longestFromHistory = 0;
    final List<DateTime> sortedDays = activeDates
        .map(tryParseLocalDate)
        .whereType<DateTime>()
        .toList()
      ..sort();

    int running = 0;
    DateTime? prev;
    for (final d in sortedDays) {
      if (prev != null && d.difference(prev).inDays == 1) {
        running++;
      } else {
        running = 1;
      }
      if (running > longestFromHistory) {
        longestFromHistory = running;
      }
      prev = d;
    }

    final int longestStreak = math.max(
      math.max(longestFromHistory, currentStreak),
      longestStreakRecorded,
    );

    final List<StreakDayStatus> last7Days = List<StreakDayStatus>.generate(7, (idx) {
      final day = DateTime(today.year, today.month, today.day - (6 - idx));
      final dayStr = formatLocalDate(day);
      return StreakDayStatus(
        date: dayStr,
        weekday: day.weekday,
        isActive: activeDates.contains(dayStr),
        isToday: dayStr == todayStr,
      );
    });

    return StreakSnapshot(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      checkedInToday: checkedInToday,
      isAtRiskToday: isAtRiskToday,
      totalActiveDays: activeDates.length,
      last7Days: last7Days,
    );
  }

  static ChallengeEvaluation evaluateChallenge({
    required NoSpendChallenge challenge,
    required List<Transaction> transactions,
    List<String> checkInDates = const [],
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final start = tryParseLocalDate(challenge.startDate) ?? today;
    final end = DateTime(start.year, start.month, start.day + challenge.targetDays - 1);
    final allowedLower =
        challenge.allowedCategories.map((c) => c.trim().toLowerCase()).toSet();
    final checkInSet = checkInDates.toSet();

    final Map<String, double> dailySpend = {};
    for (final tx in transactions) {
      if (tx.type != 'expense' || tx.excludeFromReports) continue;
      if (allowedLower.contains(tx.category.trim().toLowerCase())) continue;
      final parsed = tryParseLocalDate(tx.date);
      if (parsed == null) continue;
      final dateStr = formatLocalDate(parsed);
      dailySpend[dateStr] = (dailySpend[dateStr] ?? 0.0) + math.max(0.0, tx.amount);
    }

    final List<ChallengeDayProgress> days = [];
    int passedDays = 0;
    String? firstFailedDate;
    double? failedAmount;

    for (int i = 0; i < challenge.targetDays; i++) {
      final dayDate = DateTime(start.year, start.month, start.day + i);
      final dayStr = formatLocalDate(dayDate);
      final spent = dailySpend[dayStr] ?? 0.0;
      final bool isFuture = dayDate.isAfter(today);
      final bool isToday = dayDate == today;
      final bool isFail = !isFuture && spent > challenge.dailyCap;
      final bool isPass = !isFuture &&
          !isFail &&
          (dayDate.isBefore(today) || (isToday && checkInSet.contains(dayStr)));

      if (isFail && firstFailedDate == null) {
        firstFailedDate = dayStr;
        failedAmount = spent;
      }
      if (isPass) {
        passedDays++;
      }

      days.add(
        ChallengeDayProgress(
          date: dayStr,
          spent: spent,
          isFuture: isFuture,
          isToday: isToday,
          passed: isPass,
          failed: isFail,
        ),
      );
    }

    NoSpendChallenge updatedChallenge = challenge;
    bool newlyCompleted = false;
    bool newlyFailed = false;

    if (challenge.status == NoSpendChallengeStatus.active) {
      if (firstFailedDate != null) {
        newlyFailed = true;
        updatedChallenge = challenge.copyWith(
          status: NoSpendChallengeStatus.failed,
          failedDate: firstFailedDate,
        );
      } else if (today.isAfter(end) ||
          (today == end && passedDays == challenge.targetDays)) {
        newlyCompleted = true;
        updatedChallenge = challenge.copyWith(
          status: NoSpendChallengeStatus.completed,
          completedAt: formatLocalDate(today),
        );
      }
    }

    final int remainingDays = math.max(0, challenge.targetDays - passedDays);
    final double todaySpent = dailySpend[formatLocalDate(today)] ?? 0.0;

    return ChallengeEvaluation(
      updatedChallenge: updatedChallenge,
      passedDays: passedDays,
      remainingDays: remainingDays,
      todaySpent: todaySpent,
      failedAmount: failedAmount,
      newlyCompleted: newlyCompleted,
      newlyFailed: newlyFailed,
      days: days,
    );
  }

  static GamificationState recordZeroSpendCheckIn(
    GamificationState state, {
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final todayStr = formatLocalDate(DateTime(refNow.year, refNow.month, refNow.day));
    final Set<String> updatedDates = {...state.checkInDates, todayStr};
    final sorted = updatedDates.toList()..sort();
    return state.copyWith(checkInDates: sorted);
  }

  static GamificationState startChallenge(
    GamificationState state, {
    required String title,
    required int targetDays,
    double dailyCap = 0.0,
    List<String> allowedCategories = const [],
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final todayStr = formatLocalDate(DateTime(refNow.year, refNow.month, refNow.day));
    final challenge = NoSpendChallenge(
      id: 'nospend-${refNow.millisecondsSinceEpoch}',
      title: title,
      targetDays: targetDays.clamp(1, 30),
      startDate: todayStr,
      dailyCap: math.max(0.0, dailyCap),
      allowedCategories: allowedCategories,
      status: NoSpendChallengeStatus.active,
    );
    return state.copyWith(activeChallenge: challenge);
  }

  static GamificationSyncResult syncState({
    required GamificationState state,
    required List<Transaction> transactions,
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final streak = computeStreak(
      transactions: transactions,
      checkInDates: state.checkInDates,
      longestStreakRecorded: state.longestStreakRecorded,
      now: refNow,
    );

    ChallengeEvaluation? challengeEval;
    GamificationState nextState = state.copyWith(
      longestStreakRecorded:
          math.max(state.longestStreakRecorded, streak.longestStreak),
    );

    if (state.activeChallenge != null) {
      challengeEval = evaluateChallenge(
        challenge: state.activeChallenge!,
        transactions: transactions,
        checkInDates: state.checkInDates,
        now: refNow,
      );
      nextState = nextState.copyWith(
        activeChallenge: challengeEval.updatedChallenge,
        completedChallengesCount: challengeEval.newlyCompleted
            ? state.completedChallengesCount + 1
            : state.completedChallengesCount,
      );
    }

    return GamificationSyncResult(
      updatedState: nextState,
      streak: streak,
      challengeEvaluation: challengeEval,
    );
  }
}
