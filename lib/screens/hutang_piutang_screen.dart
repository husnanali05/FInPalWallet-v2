import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../utils/amount_parser.dart';
import '../utils/debt_settlement_engine.dart';
import '../utils/formatters.dart';
import '../utils/split_bill_calculator.dart';
import '../utils/theme.dart';
import 'split_bill_screen.dart';
// =====================================================================
// HUTANG PIUTANG SCREEN
// =====================================================================

class HutangPiutangScreen extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final List<Map<String, dynamic>> initialList;
  final Function(List<Map<String, dynamic>>) onListChanged;
  final List<FinAccount> userAccounts;
  final double Function(String accountId)? getAccountBalance;
  final void Function(Transaction tx)? onRecordTransaction;
  final void Function(String txId)? onDeleteTransaction;

  const HutangPiutangScreen({
    super.key,
    required this.isDark,
    required this.appLanguage,
    required this.initialList,
    required this.onListChanged,
    this.userAccounts = const [],
    this.getAccountBalance,
    this.onRecordTransaction,
    this.onDeleteTransaction,
  });

  @override
  State<HutangPiutangScreen> createState() => _HutangPiutangScreenState();
}

class _HutangPiutangScreenState extends State<HutangPiutangScreen> {
  late List<Map<String, dynamic>> _list;
  String _searchQuery = '';
  String _filterType = 'all'; // 'all', 'hutang', 'piutang'
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _list = widget.initialList
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    _searchCtrl.addListener(() {
      setState(() { _searchQuery = _searchCtrl.text.trim(); });
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAddDialog() {
    final colors = NectarTheme(widget.isDark);
    String type = 'piutang';
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: colors.card,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                widget.appLanguage == 'en' ? 'Add Debt/Receivable' : 'Catat Hutang/Piutang',
                style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w700),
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
                            onTap: () => setDialogState(() => type = 'piutang'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: type == 'piutang' ? colors.green : colors.bg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: type == 'piutang' ? colors.green : colors.border),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                widget.appLanguage == 'en' ? 'Receivable' : 'Piutang',
                                style: GoogleFonts.outfit(
                                  color: type == 'piutang' ? Colors.white : colors.textMuted,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setDialogState(() => type = 'hutang'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: type == 'hutang' ? colors.red : colors.bg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: type == 'hutang' ? colors.red : colors.border),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                widget.appLanguage == 'en' ? 'Debt' : 'Hutang',
                                style: GoogleFonts.outfit(
                                  color: type == 'hutang' ? Colors.white : colors.textMuted,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.appLanguage == 'en' ? 'Person Name' : 'Nama Orang',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameCtrl,
                      style: GoogleFonts.outfit(color: colors.text),
                      decoration: InputDecoration(
                        hintText: widget.appLanguage == 'en' ? 'e.g. Budi, Siti' : 'cth. Budi, Siti',
                        hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                        filled: true,
                        fillColor: colors.bg,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.appLanguage == 'en' ? 'Amount ($globalAppCurrency)' : 'Jumlah ($globalAppCurrency)',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.outfit(color: colors.text),
                      decoration: InputDecoration(
                        prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',
                        prefixStyle: GoogleFonts.outfit(color: colors.textSub),
                        filled: true,
                        fillColor: colors.bg,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.appLanguage == 'en' ? 'Note' : 'Keterangan',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: noteCtrl,
                      style: GoogleFonts.outfit(color: colors.text),
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: widget.appLanguage == 'en' ? 'e.g. for rent, birthday' : 'cth. untuk bayar kos, ulang tahun',
                        hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                        filled: true,
                        fillColor: colors.bg,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ],
                ),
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
                    backgroundColor: type == 'piutang' ? colors.green : colors.red,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final parsed = parseRupiahAmount(amountCtrl.text.trim());
                    final amt = parsed > 0
                        ? parsed
                        : (double.tryParse(amountCtrl.text.trim()) ?? 0.0);
                    if (name.isEmpty || amt <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(widget.appLanguage == 'en' ? 'Please fill all fields correctly' : 'Harap isi semua kolom dengan benar')),
                      );
                      return;
                    }
                    final newItem = {
                      'id': 'hp-${DateTime.now().millisecondsSinceEpoch}',
                      'friend': name,
                      'amount': amt,
                      'type': type,
                      'note': noteCtrl.text.trim(),
                      'date': DateTime.now().toIso8601String(),
                      'lunas': false,
                    };
                    setState(() { _list.add(newItem); });
                    widget.onListChanged(_list);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(widget.appLanguage == 'en' ? 'Record added' : 'Catatan berhasil ditambahkan'),
                        backgroundColor: type == 'piutang' ? colors.green : colors.red,
                      ),
                    );
                  },
                  child: Text(
                    widget.appLanguage == 'en' ? 'Save' : 'Simpan',
                    style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openSplitBillScreen() async {
    final payload = await Navigator.push<SplitBillSavePayload>(
      context,
      MaterialPageRoute(
        builder: (ctx) => SplitBillScreen(
          isDark: widget.isDark,
          appLanguage: widget.appLanguage,
          userAccounts: widget.userAccounts,
          getAccountBalance: widget.getAccountBalance,
        ),
      ),
    );
    if (payload == null) return;

    setState(() {
      _list.insertAll(0, payload.debtEntries);
    });
    widget.onListChanged(_list);
    if (payload.walletTransaction != null) {
      widget.onRecordTransaction?.call(payload.walletTransaction!);
    }

    if (!mounted) return;
    final colors = NectarTheme(widget.isDark);
    final isEn = widget.appLanguage == 'en';
    final count = payload.debtEntries.length;
    final walletNote = payload.walletTransaction != null
        ? (isEn ? ' + Wallet updated' : ' + Wallet tercatat')
        : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEn
              ? 'Split bill saved ($count entry)$walletNote'
              : 'Split bill tersimpan ($count catatan)$walletNote',
        ),
        backgroundColor: colors.green,
      ),
    );
  }

  Future<void> _showSettleDialog(Map<String, dynamic> item) async {
    final isLunas = item['lunas'] as bool? ?? false;
    if (isLunas) {
      _unmarkLunas(item);
      return;
    }

    final colors = NectarTheme(widget.isDark);
    final isEn = widget.appLanguage == 'en';
    final isPiutang = item['type'] == 'piutang';
    final amount = (item['amount'] as num?)?.toDouble() ?? 0.0;
    final friend = (item['friend'] as String? ?? '').trim();

    bool syncToWallet = widget.userAccounts.isNotEmpty;
    String? selectedAccountId =
        widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : null;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: colors.card,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                isEn ? 'Settle to Wallet' : 'Tandai Lunas ke Wallet',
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
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (isPiutang ? colors.green : colors.red).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (isPiutang ? colors.green : colors.red).withOpacity(0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            friend,
                            style: GoogleFonts.outfit(
                              color: colors.text,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatFullRupiah(amount),
                            style: GoogleFonts.outfit(
                              color: isPiutang ? colors.green : colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isPiutang
                                ? (isEn
                                    ? 'Adds money (+) into your selected Wallet.'
                                    : 'Uang masuk (+) ke akun Wallet yang dipilih.')
                                : (isEn
                                    ? 'Deducts money (-) from your selected Wallet.'
                                    : 'Uang keluar (-) dari akun Wallet yang dipilih.'),
                            style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isEn ? 'Sync with Wallet balance' : 'Catat ke saldo Wallet',
                            style: GoogleFonts.outfit(
                              color: colors.text,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Switch(
                          value: syncToWallet,
                          activeColor: colors.accent,
                          onChanged: widget.userAccounts.isEmpty
                              ? null
                              : (val) => setDialogState(() => syncToWallet = val),
                        ),
                      ],
                    ),
                    if (syncToWallet && widget.userAccounts.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        isEn ? 'Select Wallet Account' : 'Pilih Akun Wallet',
                        style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      ...widget.userAccounts.map((acc) {
                        final bal = widget.getAccountBalance?.call(acc.id) ?? acc.balance;
                        final selected = selectedAccountId == acc.id;
                        return GestureDetector(
                          onTap: () => setDialogState(() => selectedAccountId = acc.id),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: selected ? colors.accent.withOpacity(0.14) : colors.bg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected ? colors.accent : colors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                buildAccountIcon(acc, accentColor: colors.accent, size: 18),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        acc.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.outfit(
                                          color: colors.text,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                      Text(
                                        formatFullRupiah(bal),
                                        style: GoogleFonts.outfit(
                                          color: colors.textSub,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  selected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  color: selected ? colors.accent : colors.textMuted,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    isEn ? 'Cancel' : 'Batal',
                    style: GoogleFonts.outfit(color: colors.textMuted),
                  ),
                ),
                ElevatedButton(
                  key: const ValueKey('confirm_settle_wallet_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPiutang ? colors.green : colors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    FinAccount? selectedAcc;
                    if (syncToWallet && selectedAccountId != null) {
                      for (final acc in widget.userAccounts) {
                        if (acc.id == selectedAccountId) {
                          selectedAcc = acc;
                          break;
                        }
                      }
                    }

                    final result = DebtSettlementEngine.settle(
                      item: item,
                      syncToWallet: syncToWallet,
                      accountId: selectedAcc?.id,
                      accountName: selectedAcc?.name,
                      appLanguage: widget.appLanguage,
                    );

                    if (result.changed) {
                      setState(() {
                        final idx = _list.indexWhere((e) => e['id'] == item['id']);
                        if (idx != -1) {
                          _list[idx] = result.updatedItem;
                        }
                      });
                      widget.onListChanged(_list);
                      if (result.transaction != null) {
                        widget.onRecordTransaction?.call(result.transaction!);
                      }
                    }

                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(
                        content: Text(
                          result.transaction != null
                              ? (isEn
                                  ? 'Marked settled & synced to ${selectedAcc?.name ?? 'Wallet'}!'
                                  : 'Ditandai lunas & saldo ${selectedAcc?.name ?? 'Wallet'} diperbarui!')
                              : (isEn ? 'Marked as settled.' : 'Ditandai lunas.'),
                        ),
                        backgroundColor: colors.green,
                      ),
                    );
                  },
                  child: Text(
                    isEn ? 'Confirm Settled' : 'Konfirmasi Lunas',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _unmarkLunas(Map<String, dynamic> item) {
    final result = DebtSettlementEngine.unsettle(item: item);
    if (!result.changed) return;

    setState(() {
      final idx = _list.indexWhere((e) => e['id'] == item['id']);
      if (idx != -1) {
        _list[idx] = result.updatedItem;
      }
    });
    widget.onListChanged(_list);
    if (result.removedTxId != null) {
      widget.onDeleteTransaction?.call(result.removedTxId!);
    }

    final isEn = widget.appLanguage == 'en';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.removedTxId != null
              ? (isEn
                  ? 'Marked unpaid & Wallet settlement transaction reversed.'
                  : 'Status batal lunas & transaksi Wallet dikembalikan.')
              : (isEn ? 'Marked as unpaid.' : 'Status dikembalikan ke belum lunas.'),
        ),
      ),
    );
  }

  void _deleteItem(Map<String, dynamic> item) {
    setState(() { _list.removeWhere((e) => e['id'] == item['id']); });
    widget.onListChanged(_list);
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);

    // Filter and search
    final filtered = _list.where((item) {
      final friend = (item['friend'] as String? ?? '').toLowerCase();
      final note = (item['note'] as String? ?? '').toLowerCase();
      final matchSearch = _searchQuery.isEmpty || friend.contains(_searchQuery.toLowerCase()) || note.contains(_searchQuery.toLowerCase());
      final matchFilter = _filterType == 'all' || item['type'] == _filterType;
      return matchSearch && matchFilter;
    }).toList();

    final totalPiutang = _list.where((e) => e['type'] == 'piutang' && !(e['lunas'] as bool? ?? false))
        .fold(0.0, (sum, e) => sum + (e['amount'] as num).toDouble());
    final totalHutang = _list.where((e) => e['type'] == 'hutang' && !(e['lunas'] as bool? ?? false))
        .fold(0.0, (sum, e) => sum + (e['amount'] as num).toDouble());

    final mainWidget = Scaffold(
      backgroundColor: colors.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
                    widget.appLanguage == 'en' ? 'Debt & Receivable' : 'Hutang Piutang',
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('open_split_bill_btn'),
                  onPressed: _openSplitBillScreen,
                  icon: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 16),
                  label: Text(
                    'Split Bill',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.16),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Summary cards
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.green.withOpacity(widget.isDark ? 0.15 : 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.green.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.arrow_downward_rounded, color: colors.green, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              widget.appLanguage == 'en' ? 'Receivable' : 'Piutang',
                              style: GoogleFonts.outfit(color: colors.green, fontWeight: FontWeight.w600, fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatFullRupiah(totalPiutang),
                          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          widget.appLanguage == 'en' ? 'Money owed to you' : 'Orang berhutang ke kamu',
                          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.red.withOpacity(widget.isDark ? 0.15 : 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.red.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.arrow_upward_rounded, color: colors.red, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              widget.appLanguage == 'en' ? 'Debt' : 'Hutang',
                              style: GoogleFonts.outfit(color: colors.red, fontWeight: FontWeight.w600, fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatFullRupiah(totalHutang),
                          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          widget.appLanguage == 'en' ? 'You owe others' : 'Kamu berhutang ke orang',
                          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              style: GoogleFonts.outfit(color: colors.text),
              decoration: InputDecoration(
                hintText: widget.appLanguage == 'en' ? 'Search by name or note...' : 'Cari nama atau keterangan...',
                hintStyle: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),
                prefixIcon: Icon(Icons.search_rounded, color: colors.textMuted, size: 20),
                filled: true,
                fillColor: colors.card,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Filter chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildFilterChip(colors, 'all', widget.appLanguage == 'en' ? 'All' : 'Semua'),
                const SizedBox(width: 8),
                _buildFilterChip(colors, 'piutang', widget.appLanguage == 'en' ? 'Receivable' : 'Piutang'),
                const SizedBox(width: 8),
                _buildFilterChip(colors, 'hutang', widget.appLanguage == 'en' ? 'Debt' : 'Hutang'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_alt_rounded, color: colors.textMuted, size: 56),
                        const SizedBox(height: 12),
                        Text(
                          widget.appLanguage == 'en' ? 'No records found' : 'Tidak ada catatan',
                          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 14),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _openSplitBillScreen,
                          icon: Icon(Icons.receipt_long_rounded, size: 16, color: colors.accent),
                          label: Text(
                            widget.appLanguage == 'en' ? 'Create Split Bill' : 'Buat Split Bill Nongkrong',
                            style: GoogleFonts.outfit(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: colors.accent.withOpacity(0.5)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      return _buildItemCard(filtered[index], colors);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: _showAddDialog,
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

  Widget _buildFilterChip(NectarTheme colors, String type, String label) {
    final isSelected = _filterType == type;
    return GestureDetector(
      onTap: () => setState(() => _filterType = type),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? colors.accent : colors.border),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: isSelected ? Colors.white : colors.textSub,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildItemCard(Map<String, dynamic> item, NectarTheme colors) {
    final isPiutang = item['type'] == 'piutang';
    final isLunas = item['lunas'] as bool? ?? false;
    final accentColor = isPiutang ? colors.green : colors.red;
    final settlementWalletName = item['settlementAccountName'] as String?;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLunas ? colors.border.withOpacity(0.3) : accentColor.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isLunas ? colors.bg : accentColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: isLunas
                ? Icon(Icons.check_circle_rounded, color: colors.textMuted, size: 22)
                : Icon(
                    isPiutang ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                    color: accentColor,
                    size: 22,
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
                      item['friend'] as String? ?? '',
                      style: GoogleFonts.outfit(
                        color: isLunas ? colors.textMuted : colors.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        decoration: isLunas ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isLunas ? colors.bg : accentColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isLunas
                            ? (settlementWalletName != null && settlementWalletName.isNotEmpty
                                ? '✓ ${widget.appLanguage == 'en' ? 'Settled' : 'Lunas'} • $settlementWalletName'
                                : (widget.appLanguage == 'en' ? 'Settled' : 'Lunas'))
                            : (isPiutang
                                ? (widget.appLanguage == 'en' ? 'Receivable' : 'Piutang')
                                : (widget.appLanguage == 'en' ? 'Debt' : 'Hutang')),
                        style: GoogleFonts.outfit(
                          color: isLunas ? colors.textMuted : accentColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                if (item['note'] != null && (item['note'] as String).isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item['note'] as String,
                    style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatFullRupiah((item['amount'] as num).toDouble()),
                        style: GoogleFonts.outfit(
                          color: isLunas ? colors.textMuted : accentColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          decoration: isLunas ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                    if (!isLunas)
                      GestureDetector(
                        onTap: () => _showSettleDialog(item),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: colors.green.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: colors.green.withOpacity(0.35)),
                          ),
                          child: Text(
                            widget.appLanguage == 'en' ? 'Settle' : 'Tandai Lunas',
                            style: GoogleFonts.outfit(
                              color: colors.green,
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
              if (val == 'lunas') _showSettleDialog(item);
              if (val == 'delete') _deleteItem(item);
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'lunas',
                child: Row(children: [
                  Icon(
                    isLunas ? Icons.remove_circle_outline_rounded : Icons.check_circle_outline_rounded,
                    color: isLunas ? colors.red : colors.green,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isLunas
                        ? (widget.appLanguage == 'en' ? 'Mark Unpaid' : 'Batal Lunas')
                        : (widget.appLanguage == 'en' ? 'Mark Settled' : 'Tandai Lunas'),
                    style: GoogleFonts.outfit(color: colors.text, fontSize: 13),
                  ),
                ]),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(children: [
                  Icon(Icons.delete_rounded, color: colors.red, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    widget.appLanguage == 'en' ? 'Delete' : 'Hapus',
                    style: GoogleFonts.outfit(color: colors.red, fontSize: 13),
                  ),
                ]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
