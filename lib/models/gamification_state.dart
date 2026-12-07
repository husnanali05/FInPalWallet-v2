/// Lifecycle status of a No-Spend Challenge.
enum NoSpendChallengeStatus {
  active,
  completed,
  failed,
  cancelled,
}

String noSpendStatusToString(NoSpendChallengeStatus status) {
  switch (status) {
    case NoSpendChallengeStatus.active:
      return 'active';
    case NoSpendChallengeStatus.completed:
      return 'completed';
    case NoSpendChallengeStatus.failed:
      return 'failed';
    case NoSpendChallengeStatus.cancelled:
      return 'cancelled';
  }
}

NoSpendChallengeStatus noSpendStatusFromString(String? raw) {
  switch ((raw ?? '').trim().toLowerCase()) {
    case 'completed':
      return NoSpendChallengeStatus.completed;
    case 'failed':
      return NoSpendChallengeStatus.failed;
    case 'cancelled':
      return NoSpendChallengeStatus.cancelled;
    case 'active':
    default:
      return NoSpendChallengeStatus.active;
  }
}

/// Configuration & state for a multi-day No-Spend Challenge.
class NoSpendChallenge {
  final String id;
  final String title;
  final int targetDays;
  final String startDate; // yyyy-MM-dd
  final double dailyCap;
  final List<String> allowedCategories;
  final NoSpendChallengeStatus status;
  final String? completedAt;
  final String? failedDate;

  const NoSpendChallenge({
    required this.id,
    required this.title,
    required this.targetDays,
    required this.startDate,
    this.dailyCap = 0.0,
    this.allowedCategories = const [],
    this.status = NoSpendChallengeStatus.active,
    this.completedAt,
    this.failedDate,
  });

  NoSpendChallenge copyWith({
    String? id,
    String? title,
    int? targetDays,
    String? startDate,
    double? dailyCap,
    List<String>? allowedCategories,
    NoSpendChallengeStatus? status,
    String? completedAt,
    String? failedDate,
  }) {
    return NoSpendChallenge(
      id: id ?? this.id,
      title: title ?? this.title,
      targetDays: (targetDays ?? this.targetDays).clamp(1, 30),
      startDate: startDate ?? this.startDate,
      dailyCap: dailyCap ?? this.dailyCap,
      allowedCategories: allowedCategories ?? this.allowedCategories,
      status: status ?? this.status,
      completedAt: completedAt ?? this.completedAt,
      failedDate: failedDate ?? this.failedDate,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'targetDays': targetDays,
        'startDate': startDate,
        'dailyCap': dailyCap,
        'allowedCategories': allowedCategories,
        'status': noSpendStatusToString(status),
        'completedAt': completedAt,
        'failedDate': failedDate,
      };

  factory NoSpendChallenge.fromJson(Map<String, dynamic> json) {
    final rawAllowed = json['allowedCategories'];
    final List<String> allowed = rawAllowed is List
        ? rawAllowed.map((e) => e.toString()).toList()
        : const [];
    return NoSpendChallenge(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      targetDays: ((json['targetDays'] as num?)?.toInt() ?? 3).clamp(1, 30),
      startDate: (json['startDate'] ?? '').toString(),
      dailyCap: ((json['dailyCap'] as num?)?.toDouble() ?? 0.0).clamp(0.0, double.infinity),
      allowedCategories: allowed,
      status: noSpendStatusFromString(json['status'] as String?),
      completedAt: json['completedAt'] as String?,
      failedDate: json['failedDate'] as String?,
    );
  }
}

/// Persisted retention gamification state (check-ins, streak record, active challenge).
class GamificationState {
  final List<String> checkInDates;
  final NoSpendChallenge? activeChallenge;
  final int completedChallengesCount;
  final int longestStreakRecorded;

  const GamificationState({
    this.checkInDates = const [],
    this.activeChallenge,
    this.completedChallengesCount = 0,
    this.longestStreakRecorded = 0,
  });

  static const GamificationState empty = GamificationState();

  bool get hasData =>
      checkInDates.isNotEmpty ||
      activeChallenge != null ||
      completedChallengesCount > 0 ||
      longestStreakRecorded > 0;

  GamificationState copyWith({
    List<String>? checkInDates,
    NoSpendChallenge? activeChallenge,
    bool clearActiveChallenge = false,
    int? completedChallengesCount,
    int? longestStreakRecorded,
  }) {
    return GamificationState(
      checkInDates: checkInDates ?? this.checkInDates,
      activeChallenge:
          clearActiveChallenge ? null : (activeChallenge ?? this.activeChallenge),
      completedChallengesCount:
          completedChallengesCount ?? this.completedChallengesCount,
      longestStreakRecorded: longestStreakRecorded ?? this.longestStreakRecorded,
    );
  }

  Map<String, dynamic> toJson() => {
        'checkInDates': checkInDates,
        'activeChallenge': activeChallenge?.toJson(),
        'completedChallengesCount': completedChallengesCount,
        'longestStreakRecorded': longestStreakRecorded,
      };

  factory GamificationState.fromJson(Map<String, dynamic> json) {
    final rawCheckIns = json['checkInDates'];
    final Set<String> checkIns = rawCheckIns is List
        ? rawCheckIns.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toSet()
        : <String>{};
    final sortedCheckIns = checkIns.toList()..sort();

    final rawChallenge = json['activeChallenge'];
    final NoSpendChallenge? challenge = rawChallenge is Map
        ? NoSpendChallenge.fromJson(Map<String, dynamic>.from(rawChallenge))
        : null;

    return GamificationState(
      checkInDates: sortedCheckIns,
      activeChallenge: challenge,
      completedChallengesCount:
          ((json['completedChallengesCount'] as num?)?.toInt() ?? 0).clamp(0, 99999),
      longestStreakRecorded:
          ((json['longestStreakRecorded'] as num?)?.toInt() ?? 0).clamp(0, 99999),
    );
  }
}
