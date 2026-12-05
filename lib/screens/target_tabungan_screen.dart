import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/input_pickers.dart';
// =====================================================================
// TARGET TABUNGAN SCREENS
// =====================================================================

class TargetTabunganScreen extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final List<FinAccount> userAccounts;
  final Function(List<FinAccount>) onAccountsChanged;

  const TargetTabunganScreen({
    super.key,
    required this.isDark,
    required this.appLanguage,
    required this.userAccounts,
    required this.onAccountsChanged,
  });

  @override
  State<TargetTabunganScreen> createState() => _TargetTabunganScreenState();
}

class _TargetTabunganScreenState extends State<TargetTabunganScreen> {
  List<SavingsGoal> _goals = [];

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final goalsJson = prefs.getString('finpal_savings_goals');
    if (goalsJson != null) {
      try {
        final List<dynamic> list = jsonDecode(goalsJson);
        setState(() {
          _goals = list.map((item) => SavingsGoal.fromJson(item)).toList();
        });
      } catch (_) {}
    }
  }

  Future<void> _saveGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final list = _goals.map((g) => g.toJson()).toList();
    await prefs.setString('finpal_savings_goals', jsonEncode(list));
  }

  void _addSavingsGoal() async {
    final result = await Navigator.push<SavingsGoal>(
      context,
      MaterialPageRoute(
        builder: (context) => TambahEditTabunganScreen(
          isDark: widget.isDark,
          appLanguage: widget.appLanguage,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _goals.add(result);
      });
      _saveGoals();
    }
  }

  void _editSavingsGoal(SavingsGoal goal) async {
    final result = await Navigator.push<SavingsGoal>(
      context,
      MaterialPageRoute(
        builder: (context) => TambahEditTabunganScreen(
          isDark: widget.isDark,
          appLanguage: widget.appLanguage,
          goalToEdit: goal,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        final idx = _goals.indexWhere((g) => g.id == result.id);
        if (idx != -1) _goals[idx] = result;
      });
      _saveGoals();
    }
  }

  void _openDetailTabungan(SavingsGoal goal) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailTabunganScreen(
          isDark: widget.isDark,
          appLanguage: widget.appLanguage,
          goal: goal,
          userAccounts: widget.userAccounts,
          onAccountsChanged: widget.onAccountsChanged,
          onGoalUpdated: (updated) {
            setState(() {
              final idx = _goals.indexWhere((g) => g.id == updated.id);
              if (idx != -1) _goals[idx] = updated;
            });
            _saveGoals();
          },
          onGoalDeleted: (deleted) {
            setState(() {
              _goals.removeWhere((g) => g.id == deleted.id);
            });
            _saveGoals();
          },
        ),
      ),
    );
    _loadGoals(); // refresh after returning
  }

  Widget _buildGoalIconHelper(SavingsGoal goal, NectarTheme colors) {
    if (goal.emoji != null && goal.emoji!.isNotEmpty) {
      return Text(goal.emoji!, style: const TextStyle(fontSize: 22));
    }
    return Icon(
      goal.iconCodePoint != null
          ? IconData(goal.iconCodePoint!, fontFamily: goal.iconFontFamily ?? 'MaterialIcons')
          : Icons.savings_rounded,
      color: colors.accent,
      size: 22,
    );
  }

  Widget _buildGoalCard(SavingsGoal goal, NectarTheme colors) {
    final pct = goal.targetAmount > 0 ? (goal.currentAmount / goal.targetAmount) : 0.0;
    final pctInt = (pct * 100).toInt().clamp(0, 100);

    return GestureDetector(
      onTap: () => _openDetailTabungan(goal),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border.withOpacity(0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: widget.isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: _buildGoalIconHelper(goal, colors),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.name,
                        style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$pctInt% dari ${formatFullRupiah(goal.targetAmount)}',
                        style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded, color: colors.textMuted),
                  color: colors.card,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onSelected: (val) {
                    if (val == 'edit') _editSavingsGoal(goal);
                    if (val == 'delete') {
                      setState(() => _goals.removeWhere((g) => g.id == goal.id));
                      _saveGoals();
                    }
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(children: [
                        Icon(Icons.edit_rounded, color: colors.text, size: 18),
                        const SizedBox(width: 8),
                        Text(widget.appLanguage == 'en' ? 'Edit' : 'Ubah', style: GoogleFonts.outfit(color: colors.text)),
                      ]),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        Icon(Icons.delete_rounded, color: colors.red, size: 18),
                        const SizedBox(width: 8),
                        Text(widget.appLanguage == 'en' ? 'Delete' : 'Hapus', style: GoogleFonts.outfit(color: colors.red)),
                      ]),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: pct.clamp(0.0, 1.0),
                backgroundColor: widget.isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFF1F5F9),
                valueColor: AlwaysStoppedAnimation<Color>(
                  pct >= 1.0 ? colors.green : colors.accent,
                ),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formatFullRupiah(goal.currentAmount),
                  style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600, fontSize: 12),
                ),
                Text(
                  formatFullRupiah(goal.targetAmount),
                  style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    double totalCurrent = _goals.fold(0.0, (sum, g) => sum + g.currentAmount);
    double totalTarget = _goals.fold(0.0, (sum, g) => sum + g.targetAmount);

    final mainWidget = Scaffold(
      backgroundColor: colors.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: BoxDecoration(
              color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFF1A3B8B),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                Text(
                  widget.appLanguage == 'en' ? 'Savings Target' : 'Target Tabungan',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: _goals.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F3F9),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      color: widget.isDark
                          ? const Color(0xFF8B85FF).withOpacity(0.4)
                          : const Color(0xFF1A3B8B).withOpacity(0.4),
                      size: 60,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.appLanguage == 'en' ? 'No Savings Target Yet' : 'Belum Ada Tabungan',
                    style: GoogleFonts.outfit(
                      color: colors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.appLanguage == 'en'
                        ? 'Tap the + button to create your first goal.'
                        : 'Ketuk tombol + untuk membuat tabungan pertama Anda',
                    style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  // Summary card
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1A3B8B), Color(0xFF1E293B)],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(Icons.savings_rounded, color: Colors.white, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.appLanguage == 'en' ? 'Total Savings' : 'Total Tabungan',
                                  style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.6), fontSize: 11),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatFullRupiah(totalCurrent),
                                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  widget.appLanguage == 'en' ? 'Target' : 'Target',
                                  style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.6), fontSize: 11),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatFullRupiah(totalTarget),
                                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: totalTarget > 0 ? (totalCurrent / totalTarget).clamp(0.0, 1.0) : 0,
                            backgroundColor: Colors.white.withOpacity(0.15),
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF4ADE80)),
                            minHeight: 6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: _goals.length,
                    itemBuilder: (context, index) {
                      return _buildGoalCard(_goals[index], colors);
                    },
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: _addSavingsGoal,
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
    );

    return Container(
      color: colors.bg,
      child: Center(
        child: ClipRect(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: mainWidget,
          ),
        ),
      ),
    );
  }
}

class TambahEditTabunganScreen extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final SavingsGoal? goalToEdit;

  const TambahEditTabunganScreen({
    super.key,
    required this.isDark,
    required this.appLanguage,
    this.goalToEdit,
  });

  @override
  State<TambahEditTabunganScreen> createState() => _TambahEditTabunganScreenState();
}

class _TambahEditTabunganScreenState extends State<TambahEditTabunganScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  DateTime? _selectedDate;
  IconData? _selectedIcon;
  String? _selectedEmoji;
  String _namePreview = '';
  String _selectedTab = 'icons';

  final List<IconData> iconList = [
    Icons.flight_rounded,
    Icons.beach_access_rounded,
    Icons.home_rounded,
    Icons.directions_car_rounded,
    Icons.sports_esports_rounded,
    Icons.computer_rounded,
    Icons.school_rounded,
    Icons.favorite_rounded,
    Icons.child_care_rounded,
    Icons.fitness_center_rounded,
    Icons.restaurant_rounded,
    Icons.motorcycle_rounded,
    Icons.phone_android_rounded,
    Icons.savings_rounded,
    Icons.credit_card_rounded,
    Icons.wallet_rounded,
    Icons.local_mall_rounded,
    Icons.menu_book_rounded,
    Icons.apartment_rounded,
    Icons.airplane_ticket_rounded,
  ];

  final List<String> emojiList = [
    '✈️', '🏝️', '🏠', '🚗', '🎮', '💻', '🎓', '💍', '🎁', '📱', '🚲', '👟', '🍕', '🏋️', '📚', '💰'
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(() {
      setState(() { _namePreview = _nameCtrl.text; });
    });
    _amountCtrl.addListener(() {
      setState(() {});
    });
    if (widget.goalToEdit != null) {
      final g = widget.goalToEdit!;
      _nameCtrl.text = g.name;
      _amountCtrl.text = g.targetAmount.toInt().toString();
      _noteCtrl.text = g.note ?? '';
      _selectedDate = g.targetDate;
      if (g.iconCodePoint != null) {
        _selectedIcon = IconData(g.iconCodePoint!, fontFamily: g.iconFontFamily ?? 'MaterialIcons');
      }
      _selectedEmoji = g.emoji;
      _namePreview = g.name;
      if (g.emoji != null) {
        _selectedTab = 'emojis';
      }
    } else {
      _selectedIcon = Icons.wallet_rounded;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Widget _buildBannerIconHelper() {
    if (_selectedEmoji != null && _selectedEmoji!.isNotEmpty) {
      return Text(_selectedEmoji!, style: const TextStyle(fontSize: 28));
    }
    return Icon(_selectedIcon ?? Icons.savings_rounded, color: Colors.white, size: 28);
  }

  void _pickDate() async {
    final now = DateTime.now();
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (context) => CustomDatePickerDialog(
        initialDate: _selectedDate ?? now,
        firstDate: now,
        lastDate: DateTime(now.year + 20),
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
      ),
    );
    if (picked != null) {
      setState(() { _selectedDate = picked; });
    }
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    final amtStr = _amountCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.appLanguage == 'en' ? 'Goal name cannot be empty' : 'Nama tujuan tidak boleh kosong'),
        ),
      );
      return;
    }
    final amt = double.tryParse(amtStr) ?? 0.0;
    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.appLanguage == 'en' ? 'Target amount must be greater than 0' : 'Target harus lebih dari 0'),
        ),
      );
      return;
    }

    final goal = SavingsGoal(
      id: widget.goalToEdit?.id ?? 'goal-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      targetAmount: amt,
      currentAmount: widget.goalToEdit?.currentAmount ?? 0,
      targetDate: _selectedDate,
      iconCodePoint: _selectedIcon?.codePoint,
      iconFontFamily: _selectedIcon?.fontFamily,
      emoji: _selectedEmoji,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      history: widget.goalToEdit?.history ?? [],
    );

    Navigator.pop(context, goal);
  }

  String _getMonthName(int month) {
    const idMonths = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    if (month >= 1 && month <= 12) return idMonths[month - 1];
    return '';
  }

  String _formatSavingsTargetRate(double value) {
    if (value >= 1000000) {
      double val = value / 1000000;
      if (val >= 10) {
        return '${val.toStringAsFixed(val % 1 == 0 ? 0 : 1)}M';
      } else {
        return '${val.toStringAsFixed(val % 1 == 0 ? 0 : 2)}M';
      }
    } else if (value >= 1000) {
      double val = value / 1000;
      if (val >= 100) {
        return '${val.toStringAsFixed(0)}K';
      } else if (val >= 10) {
        return '${val.toStringAsFixed(val % 1 == 0 ? 0 : 1)}K';
      } else {
        return '${val.toStringAsFixed(val % 1 == 0 ? 0 : 2)}K';
      }
    } else {
      return value.toStringAsFixed(0);
    }
  }

  Widget _buildFormLabel({
    required NectarTheme colors,
    required String text,
    required IconData icon,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            color: colors.accent,
            size: 16,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: GoogleFonts.outfit(
            color: colors.accent,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);

    double targetAmt = double.tryParse(_amountCtrl.text) ?? 0.0;
    int daysRemaining = 0;
    if (_selectedDate != null) {
      final now = DateTime.now();
      final todayMidnight = DateTime(now.year, now.month, now.day);
      final targetMidnight = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day);
      daysRemaining = targetMidnight.difference(todayMidnight).inDays;
      if (daysRemaining < 0) {
        daysRemaining = 0;
      }
    }

    Widget? targetVibesCard;
    if (_selectedDate != null && targetAmt > 0 && daysRemaining > 0) {
      final dailyRate = targetAmt / daysRemaining;
      final weeklyRate = dailyRate * 7;
      final monthlyRate = dailyRate * 30;

      final dailyStr = _formatSavingsTargetRate(dailyRate);
      final weeklyStr = _formatSavingsTargetRate(weeklyRate);
      final monthlyDisplayStr = _formatSavingsTargetRate(monthlyRate > targetAmt ? targetAmt : monthlyRate);

      targetVibesCard = Container(
        margin: const EdgeInsets.only(top: 16, bottom: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.elevatedCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.wallet_rounded, color: colors.accent, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      widget.appLanguage == 'en' ? 'To reach target' : 'Untuk mencapai target',
                      style: GoogleFonts.outfit(
                        color: colors.accent,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Text(
                  widget.appLanguage == 'en' ? '$daysRemaining days' : '$daysRemaining hari',
                  style: GoogleFonts.outfit(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                // Per Hari
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F4EA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF1E8E3E).withOpacity(0.3)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.wb_sunny_rounded, color: Color(0xFF1E8E3E), size: 16),
                        const SizedBox(height: 8),
                        Text(
                          dailyStr,
                          style: GoogleFonts.outfit(
                            color: const Color(0xFF1E8E3E),
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.appLanguage == 'en' ? 'per day' : 'per hari',
                          style: GoogleFonts.outfit(
                            color: const Color(0xFF1E8E3E).withOpacity(0.7),
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Per Minggu
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F0FE),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF1A73E8).withOpacity(0.3)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.date_range_rounded, color: Color(0xFF1A73E8), size: 16),
                        const SizedBox(height: 8),
                        Text(
                          weeklyStr,
                          style: GoogleFonts.outfit(
                            color: const Color(0xFF1A73E8),
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.appLanguage == 'en' ? 'per week' : 'per minggu',
                          style: GoogleFonts.outfit(
                            color: const Color(0xFF1A73E8).withOpacity(0.7),
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Per Bulan
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF7E0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF9AB00).withOpacity(0.3)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.calendar_today_rounded, color: Color(0xFFF9AB00), size: 16),
                        const SizedBox(height: 8),
                        Text(
                          monthlyDisplayStr,
                          style: GoogleFonts.outfit(
                            color: const Color(0xFFF9AB00),
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.appLanguage == 'en' ? 'per month' : 'per bulan',
                          style: GoogleFonts.outfit(
                            color: const Color(0xFFF9AB00).withOpacity(0.7),
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final mainWidget = Scaffold(
      backgroundColor: colors.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: BoxDecoration(
              color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFF1A3B8B),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                Text(
                  widget.goalToEdit == null
                      ? (widget.appLanguage == 'en' ? 'New Savings Goal' : 'Tambah Target Tabungan')
                      : (widget.appLanguage == 'en' ? 'Edit Goal' : 'Ubah Target Tabungan'),
                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Banner preview
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFF1A3B8B),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: _buildBannerIconHelper(),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.appLanguage == 'en' ? 'New Savings' : 'Tabungan Baru',
                          style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.6), fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _namePreview.isEmpty
                              ? (widget.appLanguage == 'en' ? 'Example: Liburan Bali' : 'Contoh: Liburan Bali')
                              : _namePreview,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFormLabel(
                    colors: colors,
                    text: widget.appLanguage == 'en' ? 'Goal Name' : 'Nama Tujuan',
                    icon: Icons.title_rounded,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameCtrl,
                    style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: widget.appLanguage == 'en' ? 'Example: Liburan Bali' : 'Contoh: Liburan Bali',
                      hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                      prefixIcon: Icon(Icons.mode_edit_outline_rounded, color: colors.textMuted, size: 20),
                      filled: true,
                      fillColor: colors.elevatedCard,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: colors.accent, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFormLabel(
                    colors: colors,
                    text: widget.appLanguage == 'en' ? 'Target Amount' : 'Target Nominal',
                    icon: Icons.account_balance_wallet_rounded,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _amountCtrl,
                    keyboardType: TextInputType.number,
                    style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                      prefixIcon: Icon(Icons.payments_rounded, color: colors.textMuted, size: 20),
                      filled: true,
                      fillColor: colors.elevatedCard,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: colors.accent, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFormLabel(
                    colors: colors,
                    text: widget.appLanguage == 'en' ? 'Target Date' : 'Target Tanggal',
                    icon: Icons.calendar_month_rounded,
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: colors.elevatedCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_rounded, color: colors.textMuted, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedDate == null
                                  ? (widget.appLanguage == 'en' ? 'Date not set yet' : 'Tanggal belum diatur')
                                  : '${_selectedDate!.day} ${_getMonthName(_selectedDate!.month)} ${_selectedDate!.year}',
                              style: GoogleFonts.outfit(
                                color: _selectedDate == null ? colors.textMuted : colors.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (_selectedDate != null)
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedDate = null;
                                });
                              },
                              child: Icon(Icons.close_rounded, color: colors.textMuted, size: 18),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: colors.border.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                widget.appLanguage == 'en' ? 'Optional' : 'Opsional',
                                style: GoogleFonts.outfit(
                                  color: colors.textMuted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (targetVibesCard != null) targetVibesCard,
                  const SizedBox(height: 20),
                  _buildFormLabel(
                    colors: colors,
                    text: widget.appLanguage == 'en' ? 'Select Icon' : 'Pilih Ikon:',
                    icon: Icons.emoji_emotions_rounded,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      // Icons Tab
                      GestureDetector(
                        onTap: () => setState(() => _selectedTab = 'icons'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          decoration: BoxDecoration(
                            color: _selectedTab == 'icons' ? colors.accent : colors.card,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _selectedTab == 'icons' ? colors.accent : colors.border,
                            ),
                          ),
                          child: Text(
                            'Icons',
                            style: GoogleFonts.outfit(
                              color: _selectedTab == 'icons' ? Colors.white : colors.textMuted,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Emoji Tab
                      GestureDetector(
                        onTap: () => setState(() => _selectedTab = 'emojis'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          decoration: BoxDecoration(
                            color: _selectedTab == 'emojis' ? colors.accent : colors.card,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _selectedTab == 'emojis' ? colors.accent : colors.border,
                            ),
                          ),
                          child: Text(
                            'Emoji',
                            style: GoogleFonts.outfit(
                              color: _selectedTab == 'emojis' ? Colors.white : colors.textMuted,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_selectedTab == 'icons')
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: iconList.map((icon) {
                        final isSelected = _selectedIcon == icon && _selectedEmoji == null;
                        return GestureDetector(
                          onTap: () => setState(() {
                            _selectedIcon = icon;
                            _selectedEmoji = null;
                          }),
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: isSelected ? colors.accent : colors.elevatedCard,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: isSelected ? colors.accent : colors.border),
                            ),
                            child: Icon(
                              icon,
                              color: isSelected ? Colors.white : colors.textSub,
                              size: 24,
                            ),
                          ),
                        );
                      }).toList(),
                    )
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: emojiList.map((emoji) {
                        final isSelected = _selectedEmoji == emoji;
                        return GestureDetector(
                          onTap: () => setState(() {
                            _selectedEmoji = emoji;
                            _selectedIcon = null;
                          }),
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: isSelected ? colors.accent : colors.elevatedCard,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: isSelected ? colors.accent : colors.border),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 24),
                  _buildFormLabel(
                    colors: colors,
                    text: widget.appLanguage == 'en' ? 'Note' : 'Catatan',
                    icon: Icons.event_note_rounded,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _noteCtrl,
                    maxLines: 2,
                    style: GoogleFonts.outfit(color: colors.text),
                    decoration: InputDecoration(
                      hintText: widget.appLanguage == 'en' ? 'Optional' : 'Opsional',
                      hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Icon(Icons.event_note_rounded, color: colors.textMuted, size: 20),
                      ),
                      filled: true,
                      fillColor: colors.elevatedCard,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: colors.accent, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.accent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      onPressed: _save,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            widget.goalToEdit == null ? Icons.add_circle_outline_rounded : Icons.save_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.goalToEdit == null
                                ? (widget.appLanguage == 'en' ? 'Create' : 'Buat')
                                : (widget.appLanguage == 'en' ? 'Save' : 'Simpan'),
                            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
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
            child: mainWidget,
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// DETAIL TABUNGAN SCREEN
// =====================================================================

class DetailTabunganScreen extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final SavingsGoal goal;
  final List<FinAccount> userAccounts;
  final Function(List<FinAccount>) onAccountsChanged;
  final Function(SavingsGoal) onGoalUpdated;
  final Function(SavingsGoal) onGoalDeleted;

  const DetailTabunganScreen({
    super.key,
    required this.isDark,
    required this.appLanguage,
    required this.goal,
    required this.userAccounts,
    required this.onAccountsChanged,
    required this.onGoalUpdated,
    required this.onGoalDeleted,
  });

  @override
  State<DetailTabunganScreen> createState() => _DetailTabunganScreenState();
}

class _DetailTabunganScreenState extends State<DetailTabunganScreen> {
  late SavingsGoal _goal;
  bool _isFabMenuOpen = false;

  @override
  void initState() {
    super.initState();
    _goal = widget.goal;
  }

  void _editSavingsGoal() async {
    final result = await Navigator.push<SavingsGoal>(
      context,
      MaterialPageRoute(
        builder: (context) => TambahEditTabunganScreen(
          isDark: widget.isDark,
          appLanguage: widget.appLanguage,
          goalToEdit: _goal,
        ),
      ),
    );
    if (result != null) {
      setState(() { _goal = result; });
      widget.onGoalUpdated(result);
    }
  }

  void _deleteSavingsGoal() {
    showDialog(
      context: context,
      builder: (ctx) {
        final colors = NectarTheme(widget.isDark);
        return AlertDialog(
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            widget.appLanguage == 'en' ? 'Delete Goal?' : 'Hapus Tabungan?',
            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
          ),
          content: Text(
            widget.appLanguage == 'en'
                ? 'This action cannot be undone.'
                : 'Tindakan ini tidak dapat dibatalkan.',
            style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                widget.appLanguage == 'en' ? 'Cancel' : 'Batal',
                style: GoogleFonts.outfit(color: colors.textMuted),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.red,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                widget.onGoalDeleted(_goal);
                Navigator.pop(context);
              },
              child: Text(
                widget.appLanguage == 'en' ? 'Delete' : 'Hapus',
                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _addSavingsBalance() {
    final colors = NectarTheme(widget.isDark);
    final TextEditingController amountCtrl = TextEditingController();
    String? selectedAccId = widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : null;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
              child: Container(
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.appLanguage == 'en' ? 'Add to Savings' : 'Tambah Tabungan',
                      style: GoogleFonts.outfit(color: colors.text, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _goal.name,
                      style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      widget.appLanguage == 'en' ? 'Amount' : 'Jumlah',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: amountCtrl,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 18),
                      decoration: InputDecoration(
                        prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',
                        prefixStyle: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.w600),
                        filled: true,
                        fillColor: colors.bg,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                    if (widget.userAccounts.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        widget.appLanguage == 'en' ? 'From Account' : 'Dari Akun',
                        style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      ...widget.userAccounts.map((acc) {
                        return GestureDetector(
                          onTap: () => setSheetState(() => selectedAccId = acc.id),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: selectedAccId == acc.id ? colors.accent.withOpacity(0.1) : colors.bg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selectedAccId == acc.id ? colors.accent : colors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                buildAccountIcon(acc, accentColor: colors.accent),
                                const SizedBox(width: 10),
                                Text(acc.name, style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600)),
                                const Spacer(),
                                if (selectedAccId == acc.id)
                                  Icon(Icons.check_circle_rounded, color: colors.accent, size: 18),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.accent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          final amt = double.tryParse(amountCtrl.text.trim());
                          if (amt == null || amt <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(widget.appLanguage == 'en' ? 'Invalid amount' : 'Jumlah tidak valid')),
                            );
                            return;
                          }
                          if (selectedAccId != null) {
                            final accIdx = widget.userAccounts.indexWhere((a) => a.id == selectedAccId);
                            if (accIdx != -1) {
                              widget.userAccounts[accIdx].balance -= amt;
                              widget.onAccountsChanged(widget.userAccounts);
                            }
                          }
                          setState(() {
                            _goal.currentAmount += amt;
                            _goal.history.insert(0, SavingsHistoryLog(
                              id: 'log-${DateTime.now().millisecondsSinceEpoch}',
                              amount: amt,
                              date: DateTime.now(),
                              note: widget.appLanguage == 'en' ? 'Added to savings' : 'Ditambahkan ke tabungan',
                            ));
                          });
                          widget.onGoalUpdated(_goal);
                          Navigator.pop(sheetCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                widget.appLanguage == 'en'
                                    ? 'Added ${formatFullRupiah(amt)} to ${_goal.name}'
                                    : 'Berhasil menambahkan ${formatFullRupiah(amt)} ke ${_goal.name}',
                              ),
                              backgroundColor: colors.green,
                            ),
                          );
                        },
                        child: Text(
                          widget.appLanguage == 'en' ? 'Save' : 'Simpan',
                          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _withdrawSavingsBalance() {
    final colors = NectarTheme(widget.isDark);
    final TextEditingController amountCtrl = TextEditingController();
    String? selectedAccId = widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : null;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
              child: Container(
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.appLanguage == 'en' ? 'Withdraw Savings' : 'Tarik Tabungan',
                      style: GoogleFonts.outfit(color: colors.text, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _goal.name,
                      style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      widget.appLanguage == 'en' ? 'Amount' : 'Jumlah',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: amountCtrl,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 18),
                      decoration: InputDecoration(
                        prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',
                        prefixStyle: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.w600),
                        filled: true,
                        fillColor: colors.bg,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                    if (widget.userAccounts.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        widget.appLanguage == 'en' ? 'To Account' : 'Ke Akun',
                        style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      ...widget.userAccounts.map((acc) {
                        return GestureDetector(
                          onTap: () => setSheetState(() => selectedAccId = acc.id),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: selectedAccId == acc.id ? colors.accent.withOpacity(0.1) : colors.bg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selectedAccId == acc.id ? colors.accent : colors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                buildAccountIcon(acc, accentColor: colors.accent),
                                const SizedBox(width: 10),
                                Text(acc.name, style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600)),
                                const Spacer(),
                                if (selectedAccId == acc.id)
                                  Icon(Icons.check_circle_rounded, color: colors.accent, size: 18),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF9AB00),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          final amt = double.tryParse(amountCtrl.text.trim());
                          if (amt == null || amt <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(widget.appLanguage == 'en' ? 'Invalid amount' : 'Jumlah tidak valid')),
                            );
                            return;
                          }
                          if (amt > _goal.currentAmount) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(widget.appLanguage == 'en' ? 'Insufficient savings' : 'Tabungan tidak mencukupi')),
                            );
                            return;
                          }
                          if (selectedAccId != null) {
                            final accIdx = widget.userAccounts.indexWhere((a) => a.id == selectedAccId);
                            if (accIdx != -1) {
                              widget.userAccounts[accIdx].balance += amt;
                              widget.onAccountsChanged(widget.userAccounts);
                            }
                          }
                          setState(() {
                            _goal.currentAmount -= amt;
                            _goal.history.insert(0, SavingsHistoryLog(
                              id: 'log-${DateTime.now().millisecondsSinceEpoch}',
                              amount: -amt, // negative for withdrawal!
                              date: DateTime.now(),
                              note: widget.appLanguage == 'en' ? 'Withdrawn from savings' : 'Ditarik dari tabungan',
                            ));
                          });
                          widget.onGoalUpdated(_goal);
                          Navigator.pop(sheetCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                widget.appLanguage == 'en'
                                    ? 'Withdrawn ${formatFullRupiah(amt)} from ${_goal.name}'
                                    : 'Berhasil menarik ${formatFullRupiah(amt)} dari ${_goal.name}',
                              ),
                              backgroundColor: const Color(0xFFF9AB00),
                            ),
                          );
                        },
                        child: Text(
                          widget.appLanguage == 'en' ? 'Withdraw' : 'Tarik',
                          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildGoalIconHelper(NectarTheme colors) {
    if (_goal.emoji != null && _goal.emoji!.isNotEmpty) {
      return Text(_goal.emoji!, style: const TextStyle(fontSize: 32));
    }
    return Icon(
      _goal.iconCodePoint != null
          ? IconData(_goal.iconCodePoint!, fontFamily: _goal.iconFontFamily ?? 'MaterialIcons')
          : Icons.wallet_rounded,
      color: Colors.white,
      size: 32,
    );
  }

  String _getMonthName(int month) {
    const idMonths = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    if (month >= 1 && month <= 12) return idMonths[month - 1];
    return '';
  }

  Widget _buildDetailRowItem({
    required NectarTheme colors,
    required String label,
    required String value,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.outfit(
                  color: colors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final pct = _goal.targetAmount > 0 ? (_goal.currentAmount / _goal.targetAmount) : 0.0;
    final remaining = _goal.targetAmount - _goal.currentAmount;

    double targetAmt = _goal.targetAmount;
    int daysRemaining = 0;
    if (_goal.targetDate != null) {
      final now = DateTime.now();
      final todayMidnight = DateTime(now.year, now.month, now.day);
      final targetMidnight = DateTime(_goal.targetDate!.year, _goal.targetDate!.month, _goal.targetDate!.day);
      daysRemaining = targetMidnight.difference(todayMidnight).inDays;
      if (daysRemaining < 0) {
        daysRemaining = 0;
      }
    }

    String dailyStr = '-';
    String weeklyStr = '-';
    String monthlyDisplayStr = '-';
    if (_goal.targetDate != null && daysRemaining > 0) {
      final dailyRate = targetAmt / daysRemaining;
      final weeklyRate = dailyRate * 7;
      final monthlyRate = dailyRate * 30;

      dailyStr = formatFullRupiah(dailyRate.roundToDouble());
      weeklyStr = formatFullRupiah(weeklyRate.roundToDouble());
      monthlyDisplayStr = formatFullRupiah((monthlyRate > targetAmt ? targetAmt : monthlyRate).roundToDouble());
    }

    final mainWidget = Scaffold(
      backgroundColor: colors.bg,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
          children: [
            // Header Card with Blue Gradient
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: widget.isDark
                      ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                      : [const Color(0xFF1A3B8B), const Color(0xFF2E5BBA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _goal.name,
                            style: GoogleFonts.outfit(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${(pct * 100).toStringAsFixed(1)}% · ${formatFullRupiah(_goal.currentAmount)}',
                            style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.7), fontSize: 11),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Theme(
                        data: Theme.of(context).copyWith(
                          cardColor: colors.card,
                        ),
                        child: PopupMenuButton<String>(
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.more_vert_rounded, color: Colors.white, size: 20),
                          ),
                          onSelected: (val) {
                            if (val == 'edit') {
                              _editSavingsGoal();
                            } else if (val == 'delete') {
                              _deleteSavingsGoal();
                            }
                          },
                          itemBuilder: (ctx) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_rounded, color: colors.text, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    widget.appLanguage == 'en' ? 'Edit' : 'Ubah',
                                    style: GoogleFonts.outfit(color: colors.text),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_rounded, color: colors.red, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    widget.appLanguage == 'en' ? 'Delete' : 'Hapus',
                                    style: GoogleFonts.outfit(color: colors.red),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      // Double ring circle avatar
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.12), width: 6),
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: _buildGoalIconHelper(colors),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Progress Pill
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                widget.appLanguage == 'en' ? '${(pct * 100).toStringAsFixed(1)}% Completed' : '${(pct * 100).toStringAsFixed(1)}% Selesai',
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              formatFullRupiah(_goal.currentAmount),
                              style: GoogleFonts.outfit(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'dari ${formatFullRupiah(_goal.targetAmount)}',
                              style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.7), fontSize: 12),
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: pct.clamp(0.0, 1.0),
                                backgroundColor: Colors.white.withOpacity(0.2),
                                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                minHeight: 6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Container(
                    margin: const EdgeInsets.only(top: 24),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.wb_sunny_rounded, color: Colors.white.withOpacity(0.7), size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    widget.appLanguage == 'en' ? 'per day' : 'per hari',
                                    style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.7), fontSize: 10),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                dailyStr,
                                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 32, color: Colors.white.withOpacity(0.15)),
                        Expanded(
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.date_range_rounded, color: Colors.white.withOpacity(0.7), size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    widget.appLanguage == 'en' ? 'per week' : 'per minggu',
                                    style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.7), fontSize: 10),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                weeklyStr,
                                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 32, color: Colors.white.withOpacity(0.15)),
                        Expanded(
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.calendar_today_rounded, color: Colors.white.withOpacity(0.7), size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    widget.appLanguage == 'en' ? 'per month' : 'per bulan',
                                    style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.7), fontSize: 10),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                monthlyDisplayStr,
                                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDetailRowItem(
                    colors: colors,
                    label: widget.appLanguage == 'en' ? 'Remaining' : 'Sisa',
                    value: formatFullRupiah(remaining > 0 ? remaining : 0),
                    icon: Icons.payments_rounded,
                    iconBgColor: const Color(0xFFFEF7E0),
                    iconColor: const Color(0xFFF9AB00),
                  ),
                  _buildDetailRowItem(
                    colors: colors,
                    label: widget.appLanguage == 'en' ? 'Target Date' : 'Target Tanggal',
                    value: _goal.targetDate == null
                        ? (widget.appLanguage == 'en' ? 'Not set' : 'Belum diatur')
                        : '${_goal.targetDate!.day} ${_getMonthName(_goal.targetDate!.month)} ${_goal.targetDate!.year}',
                    icon: Icons.calendar_today_rounded,
                    iconBgColor: const Color(0xFFE8F0FE),
                    iconColor: const Color(0xFF1A73E8),
                  ),
                  _buildDetailRowItem(
                    colors: colors,
                    label: widget.appLanguage == 'en' ? 'Days Remaining' : 'Hari Tersisa',
                    value: _goal.targetDate == null
                        ? (widget.appLanguage == 'en' ? 'No deadline' : 'Tanpa tenggat waktu')
                        : (widget.appLanguage == 'en' ? '$daysRemaining days' : '$daysRemaining hari'),
                    icon: Icons.access_time_filled_rounded,
                    iconBgColor: const Color(0xFFE6F4EA),
                    iconColor: const Color(0xFF1E8E3E),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 18,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.appLanguage == 'en' ? 'Deposit History' : 'Riwayat Setoran',
                        style: GoogleFonts.outfit(
                          color: colors.text,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_goal.history.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40.0),
                        child: Text(
                          widget.appLanguage == 'en' ? 'No history yet' : 'Belum ada setoran',
                          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    ...(_goal.history.take(20).map((log) {
                      final isWithdrawal = log.amount < 0;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: colors.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colors.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: isWithdrawal ? const Color(0xFFFEF7E0) : const Color(0xFFE6F4EA),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                isWithdrawal ? Icons.remove_rounded : Icons.add_rounded,
                                color: isWithdrawal ? const Color(0xFFF9AB00) : const Color(0xFF1E8E3E),
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log.note ?? (isWithdrawal 
                                        ? (widget.appLanguage == 'en' ? 'Withdrawn' : 'Ditarik')
                                        : (widget.appLanguage == 'en' ? 'Deposited' : 'Disetor')),
                                    style: GoogleFonts.outfit(
                                      color: colors.text,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${log.date.day} ${_getMonthName(log.date.month)} ${log.date.year}',
                                    style: GoogleFonts.outfit(
                                      color: colors.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              isWithdrawal 
                                  ? '-${formatFullRupiah(log.amount.abs())}'
                                  : '+${formatFullRupiah(log.amount)}',
                              style: GoogleFonts.outfit(
                                color: isWithdrawal ? const Color(0xFFF9AB00) : const Color(0xFF1E8E3E),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    })),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
      if (_isFabMenuOpen)
        Positioned.fill(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _isFabMenuOpen = false;
              });
            },
            child: Container(
              color: Colors.black.withOpacity(0.4),
            ),
          ),
        ),
    ],),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_isFabMenuOpen) ...[
            // Tarik Option
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() => _isFabMenuOpen = false);
                    _withdrawSavingsBalance();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9AB00),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        )
                      ],
                    ),
                    child: Text(
                      widget.appLanguage == 'en' ? 'Withdraw' : 'Tarik',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FloatingActionButton(
                  heroTag: 'fab_withdraw',
                  mini: true,
                  backgroundColor: const Color(0xFFF9AB00),
                  onPressed: () {
                    setState(() => _isFabMenuOpen = false);
                    _withdrawSavingsBalance();
                  },
                  child: const Icon(Icons.remove_rounded, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Tambah Option
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() => _isFabMenuOpen = false);
                    _addSavingsBalance();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        )
                      ],
                    ),
                    child: Text(
                      widget.appLanguage == 'en' ? 'Deposit' : 'Tambah',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FloatingActionButton(
                  heroTag: 'fab_deposit',
                  mini: true,
                  backgroundColor: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),
                  onPressed: () {
                    setState(() => _isFabMenuOpen = false);
                    _addSavingsBalance();
                  },
                  child: const Icon(Icons.add_rounded, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          // Main FAB Toggle
          FloatingActionButton(
            heroTag: 'fab_main',
            backgroundColor: widget.isDark ? const Color(0xFF334155) : const Color(0xFF1C3A70),
            onPressed: () {
              setState(() {
                _isFabMenuOpen = !_isFabMenuOpen;
              });
            },
            child: Icon(
              _isFabMenuOpen ? Icons.close_rounded : Icons.add_rounded,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );

    return Container(
      color: colors.bg,
      child: Center(
        child: ClipRect(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: mainWidget,
          ),
        ),
      ),
    );
  }
}
