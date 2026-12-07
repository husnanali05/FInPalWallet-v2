import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/account.dart';
import '../models/recurring_rule.dart';
import '../models/transaction.dart';
import '../utils/amount_parser.dart';
import '../utils/formatters.dart';
import '../utils/recurring_scheduler.dart';
import '../utils/theme.dart';

/// Recurring Transactions & Bill Reminders screen (`T-014`).
class RecurringBillsScreen extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final List<RecurringRule> initialRules;
  final List<FinAccount> userAccounts;
  final List<Map<String, dynamic>> userCategories;
  final List<Transaction> existingTransactions;
  final void Function(List<RecurringRule> updatedRules) onRulesChanged;
  final void Function(Transaction tx) onRecordTransaction;
  final double Function(String accountId)? getAccountBalance;

  const RecurringBillsScreen({
    super.key,
    required this.isDark,
    required this.appLanguage,
    required this.initialRules,
    required this.userAccounts,
    required this.userCategories,
    required this.existingTransactions,
    required this.onRulesChanged,
    required this.onRecordTransaction,
    this.getAccountBalance,
  });

  @override
  State<RecurringBillsScreen> createState() => _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends State<RecurringBillsScreen> {
  late List<RecurringRule> _rules;
  late List<Transaction> _localTransactions;
  String _filter = 'all'; // 'all', 'due_soon', 'expense', 'income'

  bool get _isEn => widget.appLanguage == 'en';

  @override
  void initState() {
    super.initState();
    _rules = List<RecurringRule>.from(widget.initialRules);
    _localTransactions = List<Transaction>.from(widget.existingTransactions);
  }

  List<String> _availableCategories(String type) {
    final Set<String> cats = {};
    for (final c in widget.userCategories) {
      final cType = (c['type'] ?? 'both').toString();
      if (cType == 'both' || cType == type) {
        final name = (c['key'] ?? c['name'] ?? '').toString().trim();
        if (name.isNotEmpty) cats.add(name);
      }
    }
    if (type == 'expense') {
      cats.addAll(['Food', 'Transport', 'Entertainment', 'Shopping', 'Health', 'Others']);
    } else {
      cats.addAll(['Income', 'Savings', 'Others']);
    }
    return cats.toList();
  }

  String _frequencyLabel(RecurringFrequency freq) {
    switch (freq) {
      case RecurringFrequency.daily:
        return _isEn ? 'Daily' : 'Harian';
      case RecurringFrequency.weekly:
        return _isEn ? 'Weekly' : 'Mingguan';
      case RecurringFrequency.monthly:
        return _isEn ? 'Monthly' : 'Bulanan';
      case RecurringFrequency.yearly:
        return _isEn ? 'Yearly' : 'Tahunan';
    }
  }

  Future<void> _openRuleDialog({
    RecurringRule? existing,
    String? presetTitle,
    String? presetCategory,
    String? presetType,
    RecurringFrequency? presetFrequency,
  }) async {
    final colors = NectarTheme(widget.isDark);
    final isEdit = existing != null;

    String type = existing?.type ?? presetType ?? 'expense';
    final titleCtrl = TextEditingController(text: existing?.title ?? presetTitle ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null && existing.amount > 0
          ? existing.amount.toStringAsFixed(0)
          : '',
    );
    final noteCtrl = TextEditingController(text: existing?.note ?? '');

    final initialCategories = _availableCategories(type);
    String category = existing?.category ??
        presetCategory ??
        (initialCategories.isNotEmpty ? initialCategories.first : 'Others');
    if (!initialCategories.contains(category) && initialCategories.isNotEmpty) {
      category = initialCategories.first;
    }

    String? accountId = existing?.accountId ??
        (widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : null);
    RecurringFrequency frequency =
        existing?.frequency ?? presetFrequency ?? RecurringFrequency.monthly;

    final now = DateTime.now();
    DateTime nextDue = existing != null
        ? RecurringScheduler.parseLocalDate(existing.nextDueDate, fallback: now)
        : DateTime(now.year, now.month, now.day);
    int anchorDay = existing?.anchorDay ?? nextDue.day;
    bool autoCreate = existing?.autoCreate ?? true;
    int remindDays = existing?.remindDaysBefore ?? 3;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return _DialogLifecycleHost(
          onDispose: () {
            titleCtrl.dispose();
            amountCtrl.dispose();
            noteCtrl.dispose();
          },
          child: StatefulBuilder(
          builder: (context, setDialogState) {
            final cats = _availableCategories(type);
            if (!cats.contains(category) && cats.isNotEmpty) {
              category = cats.first;
            }

            return AlertDialog(
              backgroundColor: colors.card,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                isEdit
                    ? (_isEn ? 'Edit Recurring Rule' : 'Edit Jadwal Berulang')
                    : (_isEn ? 'Add Recurring / Bill' : 'Tambah Transaksi Berulang'),
                style: GoogleFonts.outfit(
                  color: colors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setDialogState(() => type = 'expense'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: type == 'expense' ? colors.red : colors.bg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: type == 'expense' ? colors.red : colors.border,
                                ),
                              ),
                              child: Text(
                                _isEn ? 'Expense / Bill' : 'Pengeluaran / Tagihan',
                                style: GoogleFonts.outfit(
                                  color: type == 'expense' ? Colors.white : colors.textMuted,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setDialogState(() => type = 'income'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: type == 'income' ? colors.green : colors.bg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: type == 'income' ? colors.green : colors.border,
                                ),
                              ),
                              child: Text(
                                _isEn ? 'Income' : 'Pemasukan',
                                style: GoogleFonts.outfit(
                                  color: type == 'income' ? Colors.white : colors.textMuted,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _isEn ? 'Title / Bill Name' : 'Nama Tagihan / Jadwal',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      key: const ValueKey('recurring_title_field'),
                      controller: titleCtrl,
                      style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                      decoration: _dialogInputDeco(
                        colors,
                        hintText: _isEn
                            ? 'e.g. Internet WiFi, Rent, Salary'
                            : 'cth. WiFi Rumah, Bayar Kos, Gaji',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isEn
                          ? 'Amount ($globalAppCurrency)'
                          : 'Nominal ($globalAppCurrency)',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      key: const ValueKey('recurring_amount_field'),
                      controller: amountCtrl,
                      keyboardType: TextInputType.text,
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: _dialogInputDeco(
                        colors,
                        hintText: _isEn ? 'e.g. 350k or 350000' : 'cth. 350k atau 350.000',
                        prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isEn ? 'Category' : 'Kategori',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: category,
                      isExpanded: true,
                      dropdownColor: colors.card,
                      style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                      decoration: _dialogInputDeco(colors),
                      items: cats
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(
                                '${getCategoryEmoji(c)} $c',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => category = val);
                      },
                    ),
                    if (widget.userAccounts.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        _isEn ? 'Wallet Account' : 'Akun Wallet',
                        style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: accountId,
                        isExpanded: true,
                        dropdownColor: colors.card,
                        style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                        decoration: _dialogInputDeco(colors),
                        items: widget.userAccounts.map((acc) {
                          return DropdownMenuItem(
                            value: acc.id,
                            child: Text(acc.name, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (val) => setDialogState(() => accountId = val),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      _isEn ? 'Frequency' : 'Frekuensi',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: RecurringFrequency.values.map((f) {
                        final selected = frequency == f;
                        return GestureDetector(
                          onTap: () => setDialogState(() => frequency = f),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: selected ? colors.accent : colors.bg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected ? colors.accent : colors.border,
                              ),
                            ),
                            child: Text(
                              _frequencyLabel(f),
                              style: GoogleFonts.outfit(
                                color: selected ? Colors.white : colors.textSub,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isEn ? 'Next Due Date' : 'Jatuh Tempo Berikutnya',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: nextDue,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            nextDue = DateTime(picked.year, picked.month, picked.day);
                            anchorDay = picked.day;
                          });
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        decoration: BoxDecoration(
                          color: colors.bg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_rounded, size: 16, color: colors.accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${RecurringScheduler.formatLocalDate(nextDue)} (${_isEn ? 'Anchor day' : 'Patokan tgl'} $anchorDay)',
                                style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (frequency == RecurringFrequency.monthly && anchorDay >= 29) ...[
                      const SizedBox(height: 4),
                      Text(
                        _isEn
                            ? 'Short months (e.g. Feb) automatically adjust to month-end and return to day $anchorDay next month.'
                            : 'Bulan pendek (mis. Feb) otomatis menyesuaikan akhir bulan dan kembali ke tgl $anchorDay bulan berikutnya.',
                        style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 10),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _isEn ? 'Auto-create on due date' : 'Catat otomatis saat jatuh tempo',
                            style: GoogleFonts.outfit(color: colors.text, fontSize: 12),
                          ),
                        ),
                        Switch(
                          value: autoCreate,
                          activeColor: colors.accent,
                          onChanged: (val) => setDialogState(() => autoCreate = val),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isEn ? 'Remind before due' : 'Ingatkan sebelum jatuh tempo',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [0, 1, 3, 7].map((days) {
                        final selected = remindDays == days;
                        final label = days == 0
                            ? (_isEn ? 'Same day' : 'Hari H')
                            : 'H-$days';
                        return GestureDetector(
                          onTap: () => setDialogState(() => remindDays = days),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: selected ? colors.accent.withOpacity(0.16) : colors.bg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected ? colors.accent : colors.border,
                              ),
                            ),
                            child: Text(
                              label,
                              style: GoogleFonts.outfit(
                                color: selected ? colors.accent : colors.textSub,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: noteCtrl,
                      style: GoogleFonts.outfit(color: colors.text, fontSize: 12),
                      decoration: _dialogInputDeco(
                        colors,
                        hintText: _isEn ? 'Optional note' : 'Catatan opsional',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    _isEn ? 'Cancel' : 'Batal',
                    style: GoogleFonts.outfit(color: colors.textMuted),
                  ),
                ),
                ElevatedButton(
                  key: const ValueKey('recurring_save_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    final title = titleCtrl.text.trim();
                    final parsed = parseRupiahAmount(amountCtrl.text.trim());
                    final amt = parsed > 0
                        ? parsed
                        : (double.tryParse(amountCtrl.text.trim()) ?? 0.0);

                    if (title.isEmpty || amt <= 0) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text(
                            _isEn
                                ? 'Please enter a valid title and amount.'
                                : 'Isi nama dan nominal yang valid lebih dari 0.',
                          ),
                        ),
                      );
                      return;
                    }

                    final nextDueStr = RecurringScheduler.formatLocalDate(nextDue);
                    final rule = RecurringRule(
                      id: existing?.id ?? 'rec-${DateTime.now().millisecondsSinceEpoch}',
                      title: title,
                      amount: amt,
                      category: category,
                      type: type,
                      accountId: accountId,
                      frequency: frequency,
                      anchorDay: anchorDay,
                      startDate: existing?.startDate ?? nextDueStr,
                      nextDueDate: nextDueStr,
                      lastGeneratedDate: existing?.lastGeneratedDate,
                      autoCreate: autoCreate,
                      remindDaysBefore: remindDays,
                      isActive: existing?.isActive ?? true,
                      note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                    );

                    setState(() {
                      if (isEdit) {
                        final idx = _rules.indexWhere((r) => r.id == existing.id);
                        if (idx != -1) {
                          _rules[idx] = rule;
                        }
                      } else {
                        _rules.insert(0, rule);
                      }
                    });
                    widget.onRulesChanged(_rules);
                    Navigator.pop(ctx);
                  },
                  child: Text(
                    _isEn ? 'Save' : 'Simpan',
                    style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        ),
        );
      },
    );
  }

  void _payOrRecordNow(RecurringRule rule) {
    final res = RecurringScheduler.payOrRecordNow(
      rule: rule,
      existingTransactions: _localTransactions,
      overrideAccountId: rule.accountId ??
          (widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : null),
      appLanguage: widget.appLanguage,
    );

    setState(() {
      final idx = _rules.indexWhere((r) => r.id == rule.id);
      if (idx != -1) {
        _rules[idx] = res.updatedRule;
      }
      if (res.generatedTransaction != null) {
        _localTransactions.insert(0, res.generatedTransaction!);
      }
    });
    widget.onRulesChanged(_rules);
    if (res.generatedTransaction != null) {
      widget.onRecordTransaction(res.generatedTransaction!);
    }

    final colors = NectarTheme(widget.isDark);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.created
              ? (_isEn
                  ? 'Recorded "${rule.title}" & scheduled next due ${res.updatedRule.nextDueDate}.'
                  : '"${rule.title}" tercatat & jadwal maju ke ${res.updatedRule.nextDueDate}.')
              : (_isEn
                  ? 'This cycle was already recorded; moved to ${res.updatedRule.nextDueDate}.'
                  : 'Periode ini sudah tercatat; jadwal dimajukan ke ${res.updatedRule.nextDueDate}.'),
        ),
        backgroundColor: res.created ? colors.green : colors.amber,
      ),
    );
  }

  void _toggleActive(RecurringRule rule) {
    setState(() {
      final idx = _rules.indexWhere((r) => r.id == rule.id);
      if (idx != -1) {
        _rules[idx] = rule.copyWith(isActive: !rule.isActive);
      }
    });
    widget.onRulesChanged(_rules);
  }

  void _deleteRule(RecurringRule rule) {
    setState(() {
      _rules.removeWhere((r) => r.id == rule.id);
    });
    widget.onRulesChanged(_rules);
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcomingAlerts = RecurringScheduler.getUpcomingReminders(
      rules: _rules,
      now: today,
    );
    final dueSoonIds = upcomingAlerts.map((a) => a.rule.id).toSet();
    final monthlyEstimate = RecurringScheduler.estimateMonthlyExpense(_rules);

    final filtered = _rules.where((rule) {
      if (_filter == 'due_soon') return dueSoonIds.contains(rule.id);
      if (_filter == 'expense') return rule.type == 'expense';
      if (_filter == 'income') return rule.type == 'income';
      return true;
    }).toList();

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
                    _isEn ? 'Recurring & Bills' : 'Transaksi Berulang & Tagihan',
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.accent.withOpacity(widget.isDark ? 0.16 : 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.accent.withOpacity(0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEn ? 'Est. Monthly Bills' : 'Estimasi Tagihan/Bln',
                          style: GoogleFonts.outfit(
                            color: colors.accentLight,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatFullRupiah(monthlyEstimate),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            color: colors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.amber.withOpacity(widget.isDark ? 0.16 : 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.amber.withOpacity(0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEn ? 'Due Soon / Overdue' : 'Jatuh Tempo / Segera',
                          style: GoogleFonts.outfit(
                            color: colors.amber,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isEn
                              ? '${upcomingAlerts.length} bill${upcomingAlerts.length == 1 ? '' : 's'}'
                              : '${upcomingAlerts.length} tagihan',
                          style: GoogleFonts.outfit(
                            color: colors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip(colors, 'all', _isEn ? 'All' : 'Semua'),
                  const SizedBox(width: 8),
                  _buildFilterChip(colors, 'due_soon', _isEn ? 'Due Soon' : 'Segera'),
                  const SizedBox(width: 8),
                  _buildFilterChip(colors, 'expense', _isEn ? 'Expenses' : 'Pengeluaran'),
                  const SizedBox(width: 8),
                  _buildFilterChip(colors, 'income', _isEn ? 'Income' : 'Pemasukan'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.event_repeat_rounded, size: 54, color: colors.textMuted),
                          const SizedBox(height: 10),
                          Text(
                            _isEn
                                ? 'No recurring rules yet'
                                : 'Belum ada transaksi berulang',
                            style: GoogleFonts.outfit(color: colors.textSub, fontSize: 14),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              _buildPresetButton(
                                colors,
                                label: _isEn ? '🏠 Rent / Kos' : '🏠 Bayar Kos',
                                title: _isEn ? 'Monthly Rent' : 'Bayar Kos',
                                category: 'Others',
                                type: 'expense',
                              ),
                              _buildPresetButton(
                                colors,
                                label: '📶 WiFi',
                                title: 'WiFi / Internet',
                                category: 'Tech',
                                type: 'expense',
                              ),
                              _buildPresetButton(
                                colors,
                                label: _isEn ? '💼 Monthly Salary' : '💼 Gaji Bulanan',
                                title: _isEn ? 'Monthly Salary' : 'Gaji Bulanan',
                                category: 'Income',
                                type: 'income',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => _buildRuleCard(filtered[index], colors, today),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('add_recurring_fab'),
        backgroundColor: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () => _openRuleDialog(),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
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

  Widget _buildPresetButton(
    NectarTheme colors, {
    required String label,
    required String title,
    required String category,
    required String type,
  }) {
    return OutlinedButton(
      onPressed: () => _openRuleDialog(
        presetTitle: title,
        presetCategory: category,
        presetType: type,
        presetFrequency: RecurringFrequency.monthly,
      ),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: colors.accent.withOpacity(0.4)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(color: colors.accent, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildFilterChip(NectarTheme colors, String key, String label) {
    final selected = _filter == key;
    return GestureDetector(
      onTap: () => setState(() => _filter = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? colors.accent : colors.border),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: selected ? Colors.white : colors.textSub,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildRuleCard(RecurringRule rule, NectarTheme colors, DateTime today) {
    final isExpense = rule.type == 'expense';
    final accent = isExpense ? colors.red : colors.green;
    final due = RecurringScheduler.parseLocalDate(rule.nextDueDate, fallback: today);
    final daysLeft = due.difference(today).inDays;

    String dueText;
    Color dueColor;
    if (!rule.isActive) {
      dueText = _isEn ? 'Paused' : 'Dijeda';
      dueColor = colors.textMuted;
    } else if (daysLeft < 0) {
      dueText = _isEn ? 'Overdue ${-daysLeft}d' : 'Telat ${-daysLeft}h';
      dueColor = colors.red;
    } else if (daysLeft == 0) {
      dueText = _isEn ? 'Due Today' : 'Hari Ini';
      dueColor = colors.amber;
    } else {
      dueText = 'H-$daysLeft';
      dueColor = daysLeft <= rule.remindDaysBefore ? colors.amber : colors.accentLight;
    }

    final accName = widget.userAccounts
        .where((a) => a.id == rule.accountId)
        .map((a) => a.name)
        .firstOrNull;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: rule.isActive ? colors.border : colors.border.withOpacity(0.4),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              getCategoryEmoji(rule.category),
              style: const TextStyle(fontSize: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      rule.title,
                      style: GoogleFonts.outfit(
                        color: rule.isActive ? colors.text : colors.textMuted,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: colors.bg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _frequencyLabel(rule.frequency),
                        style: GoogleFonts.outfit(
                          color: colors.textSub,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: dueColor.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        dueText,
                        style: GoogleFonts.outfit(
                          color: dueColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${_isEn ? 'Next' : 'Jadwal'}: ${rule.nextDueDate}${accName != null ? ' • $accName' : ''} • ${rule.autoCreate ? (_isEn ? 'Auto' : 'Auto-Catat') : (_isEn ? 'Reminder' : 'Pengingat')}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatFullRupiah(rule.amount),
                        style: GoogleFonts.outfit(
                          color: rule.isActive ? accent : colors.textMuted,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (rule.isActive)
                      GestureDetector(
                        onTap: () => _payOrRecordNow(rule),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: colors.accent.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: colors.accent.withOpacity(0.35)),
                          ),
                          child: Text(
                            _isEn ? 'Record Now' : 'Bayar / Catat',
                            style: GoogleFonts.outfit(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: colors.textMuted, size: 20),
            color: colors.card,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (val) {
              if (val == 'edit') _openRuleDialog(existing: rule);
              if (val == 'toggle') _toggleActive(rule);
              if (val == 'delete') _deleteRule(rule);
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'edit',
                child: Text(
                  _isEn ? 'Edit' : 'Edit',
                  style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                ),
              ),
              PopupMenuItem(
                value: 'toggle',
                child: Text(
                  rule.isActive
                      ? (_isEn ? 'Pause' : 'Jeda')
                      : (_isEn ? 'Resume' : 'Aktifkan'),
                  style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  _isEn ? 'Delete' : 'Hapus',
                  style: GoogleFonts.outfit(color: colors.red, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _dialogInputDeco(
    NectarTheme colors, {
    String? hintText,
    String? prefixText,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),
      prefixText: prefixText,
      prefixStyle: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
      filled: true,
      fillColor: colors.bg,
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    );
  }
}

class _DialogLifecycleHost extends StatefulWidget {
  final VoidCallback onDispose;
  final Widget child;

  const _DialogLifecycleHost({
    required this.onDispose,
    required this.child,
  });

  @override
  State<_DialogLifecycleHost> createState() => _DialogLifecycleHostState();
}

class _DialogLifecycleHostState extends State<_DialogLifecycleHost> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
