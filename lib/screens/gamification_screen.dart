import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/gamification_state.dart';
import '../models/transaction.dart';
import '../utils/formatters.dart';
import '../utils/gamification_engine.dart';
import '../utils/theme.dart';

/// Retention Gamification Screen: Daily Tracking Streak, No-Spend Challenge, & Badges (`T-016`).
class GamificationScreen extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final GamificationState initialState;
  final List<Transaction> transactions;
  final void Function(GamificationState updatedState) onStateChanged;

  const GamificationScreen({
    super.key,
    required this.isDark,
    required this.appLanguage,
    required this.initialState,
    required this.transactions,
    required this.onStateChanged,
  });

  @override
  State<GamificationScreen> createState() => _GamificationScreenState();
}

class _GamificationScreenState extends State<GamificationScreen> {
  late GamificationState _state;
  bool _exemptEssentials = true;

  bool get _isEn => widget.appLanguage == 'en';

  @override
  void initState() {
    super.initState();
    final synced = GamificationEngine.syncState(
      state: widget.initialState,
      transactions: widget.transactions,
    );
    _state = synced.updatedState;
  }

  String _weekdayShort(int weekday) {
    const idNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const enNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final idx = (weekday - 1).clamp(0, 6);
    return _isEn ? enNames[idx] : idNames[idx];
  }

  void _handleCheckInToday() {
    final checked = GamificationEngine.recordZeroSpendCheckIn(_state);
    final synced = GamificationEngine.syncState(
      state: checked,
      transactions: widget.transactions,
    );
    setState(() {
      _state = synced.updatedState;
    });
    widget.onStateChanged(_state);

    final colors = NectarTheme(widget.isDark);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEn
              ? 'Today checked in! Daily streak updated (${synced.streak.currentStreak}d).'
              : 'Check-in hari ini tersimpan! Streak aktif (${synced.streak.currentStreak} hari).',
        ),
        backgroundColor: colors.green,
      ),
    );
  }

  void _startPresetChallenge(int days) {
    final allowed = _exemptEssentials ? const ['Transport', 'Health'] : const <String>[];
    final title = _isEn ? '$days-Day No-Spend' : 'No-Spend $days Hari';
    final started = GamificationEngine.startChallenge(
      _state,
      title: title,
      targetDays: days,
      dailyCap: 0.0,
      allowedCategories: allowed,
    );
    final synced = GamificationEngine.syncState(
      state: started,
      transactions: widget.transactions,
    );
    setState(() {
      _state = synced.updatedState;
    });
    widget.onStateChanged(_state);
  }

  void _resetChallenge() {
    setState(() {
      _state = _state.copyWith(clearActiveChallenge: true);
    });
    widget.onStateChanged(_state);
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final syncResult = GamificationEngine.syncState(
      state: _state,
      transactions: widget.transactions,
    );
    final streak = syncResult.streak;
    final challengeEval = syncResult.challengeEvaluation;
    final challenge = challengeEval?.updatedChallenge;

    final String statusMessage;
    final Color statusColor;
    if (streak.checkedInToday) {
      statusMessage = _isEn
          ? 'Active today! Streak is safe.'
          : 'Aktif hari ini! Streak kamu aman terjaga.';
      statusColor = colors.green;
    } else if (streak.isAtRiskToday) {
      statusMessage = _isEn
          ? 'At risk today! Record a transaction or Zero-Spend check-in.'
          : 'Streak terancam putus! Catat transaksi atau Check-In hari ini.';
      statusColor = colors.amber;
    } else {
      statusMessage = _isEn
          ? 'Start your daily tracking streak today!'
          : 'Mulai streak catat keuangan pertamamu hari ini!';
      statusColor = colors.accentLight;
    }

    final scaffold = Scaffold(
      backgroundColor: colors.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFF1A3B8B),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _isEn ? 'Streak & No-Spend' : 'Streak & Tantangan Hemat',
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Daily Streak Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.amber.withOpacity(0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '🔥 ${streak.currentStreak} ${_isEn ? 'Days' : 'Hari'}',
                              style: GoogleFonts.outfit(
                                color: colors.text,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colors.amber.withOpacity(0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_isEn ? 'Best' : 'Rekor'}: ${streak.longestStreak} ${_isEn ? 'd' : 'hr'}',
                                style: GoogleFonts.outfit(
                                  color: colors.amber,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    statusMessage,
                    style: GoogleFonts.outfit(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: streak.last7Days.map((day) {
                      return Expanded(
                        child: Column(
                          children: [
                            Text(
                              _weekdayShort(day.weekday),
                              style: GoogleFonts.outfit(
                                color: day.isToday ? colors.accentLight : colors.textMuted,
                                fontSize: 10.5,
                                fontWeight: day.isToday ? FontWeight.bold : FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: day.isActive ? colors.green : colors.bg,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: day.isToday
                                      ? colors.accent
                                      : (day.isActive ? colors.green : colors.border),
                                  width: day.isToday ? 2 : 1,
                                ),
                              ),
                              child: Icon(
                                day.isActive ? Icons.check_rounded : Icons.circle,
                                size: day.isActive ? 16 : 6,
                                color: day.isActive ? Colors.white : colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      key: const ValueKey('zero_spend_checkin_btn'),
                      onPressed: _handleCheckInToday,
                      icon: Icon(
                        streak.checkedInToday
                            ? Icons.verified_rounded
                            : Icons.bolt_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: Text(
                        streak.checkedInToday
                            ? (_isEn ? 'Checked In Today ✓' : 'Sudah Check-In Hari Ini ✓')
                            : (_isEn ? 'Zero-Spend Check-In' : 'Check-In Hari Tanpa Jajan'),
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            streak.checkedInToday ? colors.green : colors.accent,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // No-Spend Challenge Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEn ? 'No-Spend Challenge' : 'Tantangan No-Spend',
                          style: GoogleFonts.outfit(
                            color: colors.text,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: colors.accent.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '🏆 ${_state.completedChallengesCount}x ${_isEn ? 'Won' : 'Selesai'}',
                          style: GoogleFonts.outfit(
                            color: colors.accentLight,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (challenge != null && challengeEval != null) ...[
                    _buildActiveChallengeSection(
                      colors,
                      challenge,
                      challengeEval,
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (challenge == null ||
                      challenge.status != NoSpendChallengeStatus.active) ...[
                    Text(
                      _isEn
                          ? 'Pick a challenge duration to curb impulse spending:'
                          : 'Pilih durasi tantangan untuk menahan belanja impulsif:',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _isEn
                                ? 'Exempt Transport & Health needs'
                                : 'Kecualikan Transport & Kesehatan',
                            style: GoogleFonts.outfit(color: colors.text, fontSize: 12),
                          ),
                        ),
                        Switch(
                          value: _exemptEssentials,
                          activeColor: colors.accent,
                          onChanged: (v) => setState(() => _exemptEssentials = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildPresetChip(
                          colors,
                          key: const ValueKey('start_nospend_1d'),
                          label: _isEn ? '⚡ 1-Day No-Spend' : '⚡ 1 Hari No-Spend',
                          onTap: () => _startPresetChallenge(1),
                        ),
                        _buildPresetChip(
                          colors,
                          key: const ValueKey('start_nospend_3d'),
                          label: _isEn ? '🛡️ 3-Day No-Spend' : '🛡️ 3 Hari No-Spend',
                          onTap: () => _startPresetChallenge(3),
                        ),
                        _buildPresetChip(
                          colors,
                          key: const ValueKey('start_nospend_7d'),
                          label: _isEn ? '🏆 7-Day No-Spend' : '🏆 7 Hari No-Spend',
                          onTap: () => _startPresetChallenge(7),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Badges Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isEn ? 'Milestones & Badges' : 'Lencana Pencapaian',
                    style: GoogleFonts.outfit(
                      color: colors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildBadgePill(
                        colors,
                        emoji: '🌱',
                        title: _isEn ? 'First Step' : 'Langkah Awal',
                        unlocked: streak.totalActiveDays >= 1,
                      ),
                      _buildBadgePill(
                        colors,
                        emoji: '🔥',
                        title: _isEn ? '3-Day Spark' : 'Streak 3 Hari',
                        unlocked: streak.longestStreak >= 3,
                      ),
                      _buildBadgePill(
                        colors,
                        emoji: '⚡',
                        title: _isEn ? '7-Day Habit' : 'Kebiasaan 7 Hari',
                        unlocked: streak.longestStreak >= 7,
                      ),
                      _buildBadgePill(
                        colors,
                        emoji: '🏆',
                        title: _isEn ? '30-Day Legend' : 'Legenda 30 Hari',
                        unlocked: streak.longestStreak >= 30,
                      ),
                      _buildBadgePill(
                        colors,
                        emoji: '🛡️',
                        title: _isEn ? 'No-Spend Champ' : 'Juara No-Spend',
                        unlocked: _state.completedChallengesCount >= 1,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );

    return Container(
      color: colors.bg,
      child: Center(
        child: ClipRect(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: scaffold,
          ),
        ),
      ),
    );
  }

  Widget _buildActiveChallengeSection(
    NectarTheme colors,
    NoSpendChallenge challenge,
    ChallengeEvaluation eval,
  ) {
    final Color pillColor;
    final String statusText;
    switch (challenge.status) {
      case NoSpendChallengeStatus.completed:
        pillColor = colors.green;
        statusText = _isEn ? 'Completed 🏆' : 'Berhasil 🏆';
        break;
      case NoSpendChallengeStatus.failed:
        pillColor = colors.red;
        statusText = _isEn ? 'Failed 😅' : 'Gagal 😅';
        break;
      case NoSpendChallengeStatus.cancelled:
      case NoSpendChallengeStatus.active:
        pillColor = colors.accent;
        statusText = _isEn ? 'Active' : 'Aktif';
        break;
    }

    final double progress = challenge.targetDays > 0
        ? (eval.passedDays / challenge.targetDays).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pillColor.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  challenge.title,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: colors.text,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pillColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusText,
                  style: GoogleFonts.outfit(
                    color: pillColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: colors.card,
              valueColor: AlwaysStoppedAnimation<Color>(pillColor),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isEn
                ? 'Progress: ${eval.passedDays}/${challenge.targetDays} days • Today counted spend: ${formatFullRupiah(eval.todaySpent)}'
                : 'Progres: ${eval.passedDays}/${challenge.targetDays} hari • Pengeluaran hari ini: ${formatFullRupiah(eval.todaySpent)}',
            style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(eval.days.length, (i) {
              final d = eval.days[i];
              Color bg = colors.card;
              Color fg = colors.textMuted;
              String mark = '•';
              if (d.failed) {
                bg = colors.red.withOpacity(0.16);
                fg = colors.red;
                mark = '✗';
              } else if (d.passed) {
                bg = colors.green.withOpacity(0.16);
                fg = colors.green;
                mark = '✓';
              } else if (d.isToday) {
                bg = colors.accent.withOpacity(0.16);
                fg = colors.accentLight;
                mark = '⏳';
              }
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'H${i + 1} $mark',
                  style: GoogleFonts.outfit(
                    color: fg,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('reset_challenge_btn'),
              onPressed: _resetChallenge,
              child: Text(
                _isEn ? 'Reset / Switch Challenge' : 'Reset / Ganti Tantangan',
                style: GoogleFonts.outfit(
                  color: colors.textSub,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetChip(
    NectarTheme colors, {
    required Key key,
    required String label,
    required VoidCallback onTap,
  }) {
    return OutlinedButton(
      key: key,
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: colors.accent.withOpacity(0.45)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          color: colors.accentLight,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildBadgePill(
    NectarTheme colors, {
    required String emoji,
    required String title,
    required bool unlocked,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: unlocked ? colors.amber.withOpacity(0.14) : colors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: unlocked ? colors.amber.withOpacity(0.45) : colors.border,
        ),
      ),
      child: Text(
        '$emoji $title',
        style: GoogleFonts.outfit(
          color: unlocked ? colors.text : colors.textMuted,
          fontSize: 11.5,
          fontWeight: unlocked ? FontWeight.bold : FontWeight.w500,
        ),
      ),
    );
  }
}
