import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/account.dart';
import '../utils/amount_parser.dart';
import '../utils/formatters.dart';
import '../utils/split_bill_calculator.dart';
import '../utils/theme.dart';

class _ParticipantRowControllers {
  final String id;
  final bool isSelf;
  final TextEditingController nameCtrl;
  final TextEditingController amountCtrl;

  _ParticipantRowControllers({
    required this.id,
    required this.isSelf,
    required String name,
    String amountText = '',
  })  : nameCtrl = TextEditingController(text: name),
        amountCtrl = TextEditingController(text: amountText);

  void dispose() {
    nameCtrl.dispose();
    amountCtrl.dispose();
  }
}

/// Interactive Split Bill Nongkrong screen that integrates with Debts/Loans and Wallet.
class SplitBillScreen extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final List<FinAccount> userAccounts;
  final double Function(String accountId)? getAccountBalance;

  const SplitBillScreen({
    super.key,
    required this.isDark,
    required this.appLanguage,
    required this.userAccounts,
    this.getAccountBalance,
  });

  @override
  State<SplitBillScreen> createState() => _SplitBillScreenState();
}

class _SplitBillScreenState extends State<SplitBillScreen> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _equalSubtotalCtrl = TextEditingController();
  final TextEditingController _taxCtrl = TextEditingController(text: '0');
  final TextEditingController _serviceCtrl = TextEditingController(text: '0');
  final TextEditingController _discountCtrl = TextEditingController(text: '0');

  SplitBillMode _mode = SplitBillMode.equal;
  bool _discountIsPercent = false;
  String _paidById = 'self';
  SplitBillExpenseMode _expenseMode = SplitBillExpenseMode.fullBill;
  String? _selectedAccountId;
  int _nextFriendSeq = 2;

  late final List<_ParticipantRowControllers> _rows;

  bool get _isEn => widget.appLanguage == 'en';

  @override
  void initState() {
    super.initState();
    _rows = [
      _ParticipantRowControllers(
        id: 'self',
        isSelf: true,
        name: _isEn ? 'You' : 'Kamu',
      ),
      _ParticipantRowControllers(
        id: 'p-1',
        isSelf: false,
        name: _isEn ? 'Friend 1' : 'Teman 1',
      ),
    ];
    if (widget.userAccounts.isNotEmpty) {
      _selectedAccountId = widget.userAccounts.first.id;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _equalSubtotalCtrl.dispose();
    _taxCtrl.dispose();
    _serviceCtrl.dispose();
    _discountCtrl.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  double _parsePercent(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized) ?? 0.0;
    if (!parsed.isFinite || parsed < 0) return 0.0;
    return parsed > 100 ? 100.0 : parsed;
  }

  SplitBillResult _computeCurrentResult() {
    final participants = _rows.map((r) {
      final rawName = r.nameCtrl.text.trim();
      final fallbackName = r.isSelf
          ? (_isEn ? 'You' : 'Kamu')
          : (_isEn ? 'Friend' : 'Teman');
      return SplitBillParticipant(
        id: r.id,
        name: rawName.isEmpty ? fallbackName : rawName,
        subtotal: parseRupiahAmount(r.amountCtrl.text),
        isSelf: r.isSelf,
      );
    }).toList();

    final discountVal = _discountIsPercent
        ? _parsePercent(_discountCtrl.text)
        : parseRupiahAmount(_discountCtrl.text);

    return SplitBillCalculator.calculate(
      SplitBillInput(
        title: _titleCtrl.text.trim().isEmpty
            ? (_isEn ? 'Hangout Split Bill' : 'Split Bill Nongkrong')
            : _titleCtrl.text.trim(),
        mode: _mode,
        equalSubtotal: parseRupiahAmount(_equalSubtotalCtrl.text),
        participants: participants,
        paidById: _paidById,
        taxPercent: _parsePercent(_taxCtrl.text),
        servicePercent: _parsePercent(_serviceCtrl.text),
        discountValue: discountVal,
        discountIsPercent: _discountIsPercent,
        decimalDigits: globalAppCurrency == 'USD' ? 2 : 0,
      ),
    );
  }

  void _addParticipant() {
    setState(() {
      final seq = _nextFriendSeq++;
      _rows.add(
        _ParticipantRowControllers(
          id: 'p-$seq',
          isSelf: false,
          name: _isEn ? 'Friend $seq' : 'Teman $seq',
        ),
      );
    });
  }

  void _removeParticipant(int index) {
    if (index <= 0 || _rows.length <= 2) return;
    setState(() {
      final removed = _rows.removeAt(index);
      if (_paidById == removed.id) {
        _paidById = 'self';
      }
      removed.dispose();
    });
  }

  Future<void> _copyBreakdown(SplitBillResult result) async {
    final text = SplitBillCalculator.formatShareText(
      result,
      formatAmount: formatFullRupiah,
      appLanguage: widget.appLanguage,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEn
              ? 'Split bill summary copied to clipboard!'
              : 'Rincian Split Bill disalin ke clipboard!',
        ),
      ),
    );
  }

  void _handleSave(SplitBillResult result) {
    final otherNamed = _rows.where((r) => !r.isSelf && r.nameCtrl.text.trim().isNotEmpty).toList();
    if (result.grandTotal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEn
                ? 'Please enter a valid bill amount greater than 0.'
                : 'Masukkan nominal tagihan yang valid lebih dari 0.',
          ),
        ),
      );
      return;
    }
    if (otherNamed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEn
                ? 'Please fill at least one friend\'s name.'
                : 'Harap isi minimal 1 nama teman.',
          ),
        ),
      );
      return;
    }

    final payload = SplitBillCalculator.buildSavePayload(
      result: result,
      expenseMode: _paidById == 'self' ? _expenseMode : SplitBillExpenseMode.none,
      walletAccountId: _selectedAccountId,
      category: 'Food',
      appLanguage: widget.appLanguage,
    );
    Navigator.pop(context, payload);
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final result = _computeCurrentResult();
    final isSelfPayer = _paidById == 'self';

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
                    _isEn ? 'Split Bill Nongkrong' : 'Split Bill Nongkrong',
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 18,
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
            // Title & Mode card
            _buildSectionCard(
              colors,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isEn ? 'Hangout / Bill Title' : 'Judul Nongkrong / Tagihan',
                    style: GoogleFonts.outfit(
                      color: colors.textSub,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    key: const ValueKey('split_bill_title_field'),
                    controller: _titleCtrl,
                    onChanged: (_) => setState(() {}),
                    style: GoogleFonts.outfit(color: colors.text, fontSize: 14),
                    decoration: _inputDecoration(
                      colors,
                      hintText: _isEn
                          ? 'e.g. Coffee Night, Ramen Dinner'
                          : 'cth. Nongkrong Kopi, Makan Bareng',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _isEn ? 'Split Method' : 'Metode Bagi',
                    style: GoogleFonts.outfit(
                      color: colors.textSub,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildModeButton(
                          colors,
                          label: _isEn ? 'Split Equally' : 'Bagi Rata',
                          selected: _mode == SplitBillMode.equal,
                          onTap: () => setState(() => _mode = SplitBillMode.equal),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildModeButton(
                          colors,
                          label: _isEn ? 'By Person / Item' : 'Per Item',
                          selected: _mode == SplitBillMode.byItem,
                          onTap: () => setState(() => _mode = SplitBillMode.byItem),
                        ),
                      ),
                    ],
                  ),
                  if (_mode == SplitBillMode.equal) ...[
                    const SizedBox(height: 14),
                    Text(
                      _isEn
                          ? 'Subtotal Before Tax/Service ($globalAppCurrency)'
                          : 'Subtotal Sebelum Pajak/Service ($globalAppCurrency)',
                      style: GoogleFonts.outfit(
                        color: colors.textSub,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      key: const ValueKey('split_bill_equal_subtotal_field'),
                      controller: _equalSubtotalCtrl,
                      keyboardType: TextInputType.text,
                      onChanged: (_) => setState(() {}),
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: _inputDecoration(
                        colors,
                        hintText: _isEn ? 'e.g. 250k or 250000' : 'cth. 250k atau 250.000',
                        prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Tax, Service, Discount card
            _buildSectionCard(
              colors,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isEn ? 'Tax, Service & Discount' : 'Pajak, Service & Diskon',
                    style: GoogleFonts.outfit(
                      color: colors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isEn ? 'Tax / PB1 (%)' : 'Pajak / PB1 (%)',
                              style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11),
                            ),
                            const SizedBox(height: 4),
                            TextField(
                              controller: _taxCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              onChanged: (_) => setState(() {}),
                              style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                              decoration: _inputDecoration(colors, suffixText: '%'),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              children: ['0', '10', '11'].map((pct) {
                                return _buildQuickChip(
                                  colors,
                                  label: '$pct%',
                                  active: _taxCtrl.text.trim() == pct,
                                  onTap: () => setState(() => _taxCtrl.text = pct),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isEn ? 'Service (%)' : 'Service Charge (%)',
                              style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11),
                            ),
                            const SizedBox(height: 4),
                            TextField(
                              controller: _serviceCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              onChanged: (_) => setState(() {}),
                              style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                              decoration: _inputDecoration(colors, suffixText: '%'),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              children: ['0', '5', '10'].map((pct) {
                                return _buildQuickChip(
                                  colors,
                                  label: '$pct%',
                                  active: _serviceCtrl.text.trim() == pct,
                                  onTap: () => setState(() => _serviceCtrl.text = pct),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEn ? 'Discount / Promo' : 'Diskon / Promo',
                          style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                        ),
                      ),
                      _buildQuickChip(
                        colors,
                        label: _discountIsPercent
                            ? (_isEn ? 'Mode: %' : 'Mode: %')
                            : (_isEn ? 'Mode: $globalAppCurrency' : 'Mode: Rp'),
                        active: true,
                        onTap: () => setState(() {
                          _discountIsPercent = !_discountIsPercent;
                          _discountCtrl.text = '0';
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _discountCtrl,
                    keyboardType: TextInputType.text,
                    onChanged: (_) => setState(() {}),
                    style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                    decoration: _inputDecoration(
                      colors,
                      hintText: _discountIsPercent ? '0 - 100' : 'cth. 20k',
                      prefixText: _discountIsPercent
                          ? null
                          : (globalAppCurrency == 'USD' ? '\$ ' : 'Rp '),
                      suffixText: _discountIsPercent ? '%' : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Participants card
            _buildSectionCard(
              colors,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEn ? 'Participants (${_rows.length})' : 'Peserta (${_rows.length})',
                          style: GoogleFonts.outfit(
                            color: colors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _addParticipant,
                        icon: Icon(Icons.person_add_alt_1_rounded, size: 16, color: colors.accent),
                        label: Text(
                          _isEn ? 'Add Friend' : 'Tambah Teman',
                          style: GoogleFonts.outfit(
                            color: colors.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(_rows.length, (index) {
                    final row = _rows[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(
                              color: row.isSelf
                                  ? colors.accent.withOpacity(0.15)
                                  : colors.bg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              row.isSelf ? Icons.person_rounded : Icons.group_rounded,
                              size: 16,
                              color: row.isSelf ? colors.accent : colors.textSub,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: _mode == SplitBillMode.byItem ? 5 : 8,
                            child: TextField(
                              controller: row.nameCtrl,
                              onChanged: (_) => setState(() {}),
                              style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                              decoration: _inputDecoration(
                                colors,
                                hintText: row.isSelf
                                    ? (_isEn ? 'You' : 'Kamu')
                                    : (_isEn ? 'Friend name' : 'Nama teman'),
                              ),
                            ),
                          ),
                          if (_mode == SplitBillMode.byItem) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 4,
                              child: TextField(
                                controller: row.amountCtrl,
                                keyboardType: TextInputType.text,
                                onChanged: (_) => setState(() {}),
                                style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                                decoration: _inputDecoration(
                                  colors,
                                  hintText: '50k',
                                ),
                              ),
                            ),
                          ],
                          if (!row.isSelf && _rows.length > 2) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _removeParticipant(index),
                              icon: Icon(Icons.close_rounded, color: colors.red, size: 18),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  Text(
                    _isEn ? 'Who paid the bill?' : 'Siapa yang bayar / talangi?',
                    style: GoogleFonts.outfit(
                      color: colors.textSub,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _rows.map((r) {
                      final label = r.nameCtrl.text.trim().isEmpty
                          ? (r.isSelf ? (_isEn ? 'You' : 'Kamu') : (_isEn ? 'Friend' : 'Teman'))
                          : r.nameCtrl.text.trim();
                      final isSelected = _paidById == r.id;
                      return GestureDetector(
                        onTap: () => setState(() => _paidById = r.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: isSelected ? colors.accent : colors.bg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected ? colors.accent : colors.border,
                            ),
                          ),
                          child: Text(
                            label,
                            style: GoogleFonts.outfit(
                              color: isSelected ? Colors.white : colors.textSub,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Wallet Integration option (when self pays)
            if (isSelfPayer && widget.userAccounts.isNotEmpty) ...[
              _buildSectionCard(
                colors,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEn ? 'Record Expense to Wallet' : 'Catat Pengeluaran ke Wallet',
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isEn
                          ? 'When friends settle later, their payment is added back to your Wallet.'
                          : 'Saat teman menandai lunas nanti, uang mereka otomatis masuk kembali ke Wallet.',
                      style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildQuickChip(
                          colors,
                          label: _isEn ? 'Full Bill (Paid upfront)' : 'Total Tagihan (Ditalangi)',
                          active: _expenseMode == SplitBillExpenseMode.fullBill,
                          onTap: () => setState(() => _expenseMode = SplitBillExpenseMode.fullBill),
                        ),
                        _buildQuickChip(
                          colors,
                          label: _isEn ? 'My Share Only' : 'Porsi Saya Saja',
                          active: _expenseMode == SplitBillExpenseMode.myShareOnly,
                          onTap: () => setState(() => _expenseMode = SplitBillExpenseMode.myShareOnly),
                        ),
                        _buildQuickChip(
                          colors,
                          label: _isEn ? 'Debts Only (No Wallet tx)' : 'Hanya Catat Piutang',
                          active: _expenseMode == SplitBillExpenseMode.none,
                          onTap: () => setState(() => _expenseMode = SplitBillExpenseMode.none),
                        ),
                      ],
                    ),
                    if (_expenseMode != SplitBillExpenseMode.none) ...[
                      const SizedBox(height: 12),
                      Text(
                        _isEn ? 'Select Wallet' : 'Pilih Akun Wallet',
                        style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.userAccounts.map((acc) {
                          final bal = widget.getAccountBalance?.call(acc.id) ?? acc.balance;
                          final isSelected = _selectedAccountId == acc.id;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedAccountId = acc.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected ? colors.accent.withOpacity(0.14) : colors.bg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? colors.accent : colors.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  buildAccountIcon(acc, accentColor: colors.accent, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${acc.name} (${formatRupiah(bal)})',
                                    style: GoogleFonts.outfit(
                                      color: isSelected ? colors.accent : colors.text,
                                      fontSize: 12,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Live Breakdown Summary card
            _buildSectionCard(
              colors,
              borderColor: colors.accent.withOpacity(0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEn ? 'Live Breakdown' : 'Ringkasan Split Bill',
                          style: GoogleFonts.outfit(
                            color: colors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: result.grandTotal > 0 ? () => _copyBreakdown(result) : null,
                        icon: Icon(Icons.copy_rounded, size: 15, color: colors.accent),
                        label: Text(
                          _isEn ? 'Copy' : 'Salin Rincian',
                          style: GoogleFonts.outfit(
                            color: colors.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _buildSummaryRow(colors, _isEn ? 'Subtotal' : 'Subtotal', formatFullRupiah(result.subtotal)),
                  if (result.discountAmount > 0)
                    _buildSummaryRow(
                      colors,
                      _isEn ? 'Discount' : 'Diskon',
                      '-${formatFullRupiah(result.discountAmount)}',
                      valueColor: colors.green,
                    ),
                  if (result.serviceChargeAmount > 0)
                    _buildSummaryRow(
                      colors,
                      _isEn ? 'Service Charge' : 'Service Charge',
                      formatFullRupiah(result.serviceChargeAmount),
                    ),
                  if (result.taxAmount > 0)
                    _buildSummaryRow(
                      colors,
                      _isEn ? 'Tax' : 'Pajak / PB1',
                      formatFullRupiah(result.taxAmount),
                    ),
                  Divider(color: colors.divider, height: 18),
                  _buildSummaryRow(
                    colors,
                    _isEn ? 'Grand Total' : 'Total Tagihan',
                    formatFullRupiah(result.grandTotal),
                    isBold: true,
                    valueColor: colors.accent,
                  ),
                  const SizedBox(height: 10),
                  ...result.shares.map((share) {
                    final isPayer = share.participantId == result.paidById;
                    String badgeText;
                    Color badgeColor;
                    if (isPayer) {
                      badgeText = _isEn ? 'Payer' : 'Pembayar';
                      badgeColor = colors.accent;
                    } else if (isSelfPayer && !share.isSelf) {
                      badgeText = _isEn ? 'Receivable' : 'Piutang';
                      badgeColor = colors.green;
                    } else if (!isSelfPayer && share.isSelf) {
                      badgeText = _isEn ? 'Your Debt' : 'Hutangmu';
                      badgeColor = colors.red;
                    } else {
                      badgeText = _isEn ? 'Share' : 'Porsi';
                      badgeColor = colors.textMuted;
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              share.name,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: colors.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: badgeColor.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              badgeText,
                              style: GoogleFonts.outfit(
                                color: badgeColor,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatFullRupiah(share.finalShare),
                            style: GoogleFonts.outfit(
                              color: colors.text,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const ValueKey('split_bill_save_btn'),
                onPressed: () => _handleSave(result),
                icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.white),
                label: Text(
                  _isEn ? 'Save to Debts & Loans' : 'Simpan ke Hutang/Piutang',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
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

  Widget _buildSectionCard(
    NectarTheme colors, {
    required Widget child,
    Color? borderColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? colors.border),
      ),
      child: child,
    );
  }

  InputDecoration _inputDecoration(
    NectarTheme colors, {
    String? hintText,
    String? prefixText,
    String? suffixText,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),
      prefixText: prefixText,
      prefixStyle: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
      suffixText: suffixText,
      suffixStyle: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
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

  Widget _buildModeButton(
    NectarTheme colors, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? colors.accent : colors.bg,
          borderRadius: BorderRadius.circular(10),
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

  Widget _buildQuickChip(
    NectarTheme colors, {
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? colors.accent.withOpacity(0.16) : colors.bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: active ? colors.accent : colors.border),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: active ? colors.accent : colors.textSub,
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(
    NectarTheme colors,
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                color: isBold ? colors.text : colors.textSub,
                fontSize: isBold ? 14 : 12,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: valueColor ?? colors.text,
              fontSize: isBold ? 15 : 12,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
