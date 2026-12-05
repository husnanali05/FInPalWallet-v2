import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
// =====================================================================
// KELOLA AKUN SCREENS
// =====================================================================

class _KelolaAkunTranslation {
  final String lang;
  _KelolaAkunTranslation(this.lang);

  String get(String key, {Map<String, String>? args}) {
    if (key == 'saldo_awal') {
      return lang == 'en' ? 'Current Balance ($globalAppCurrency)' : 'Saldo Saat Ini ($globalAppCurrency)';
    }
    final map = _strings[lang] ?? _strings['id']!;
    String val = map[key] ?? key;
    if (args != null) {
      args.forEach((k, v) {
        val = val.replaceAll('{$k}', v);
      });
    }
    return val;
  }

  static const _strings = {
    'id': {
      'title': 'Kelola Akun',
      'tutup_buku_title': 'Tutup Buku & Verifikasi Saldo',
      'tutup_buku_desc': 'Verifikasi saldo bulan lalu untuk memulai awal yang baru...',
      'edit': 'Ubah Saldo & Nama',
      'hapus': 'Hapus Akun',
      'batal': 'Batal',
      'simpan': 'Simpan',
      'tambah_akun_ketiga': 'Tambah akun ketiga dan seterusnya',
      'tambah_akun_default': 'Tambah Akun Baru',
      'hapus_title': 'Hapus Akun?',
      'hapus_desc': 'Apakah Anda yakin ingin menghapus akun "{name}"? Transaksi yang terkait dengan akun ini tidak akan ikut terhapus.',
      'edit_title': 'Ubah Saldo & Nama Akun',
      'nama_akun': 'Nama Akun',
      'saldo_awal': 'Saldo Saat Ini (IDR)',
      'tambah_title': 'Tambah Akun Baru',
      'error_empty_name': 'Nama akun tidak boleh kosong',
      'error_invalid_balance': 'Nilai saldo tidak valid',
      'sukses_tambah': 'Akun baru berhasil ditambahkan',
      'sukses_edit': 'Informasi akun berhasil diperbarui',
      'sukses_hapus': 'Akun berhasil dihapus',
      'tutup_buku_modal_title': 'Verifikasi Saldo Akhir',
      'tutup_buku_modal_desc': 'Silakan periksa saldo akun Anda di bawah ini dan pastikan sudah sesuai dengan saldo rekening/dompet fisik Anda.',
      'tutup_buku_confirm': 'Verifikasi & Tutup Buku',
      'tutup_buku_sukses': 'Berhasil tutup buku dan memverifikasi saldo akhir!',
      'income': 'Kas Masuk',
      'expense': 'Kas Keluar',
      'net': 'Kas Bersih',
      'ikon_kustom': 'Ikon Kustom',
      'ikon_kustom_dipilih': 'Ikon Kustom Dipilih',
      'unggah_ikon_kustom': 'Unggah Ikon Kustom',
      'pilih_ikon': 'Pilih Ikon:',
    },
    'en': {
      'title': 'Manage Accounts',
      'tutup_buku_title': 'Closing Books & Balance Verification',
      'tutup_buku_desc': 'Verify last month\'s balance to start fresh...',
      'edit': 'Edit Name & Balance',
      'hapus': 'Delete Account',
      'batal': 'Cancel',
      'simpan': 'Save',
      'tambah_akun_ketiga': 'Add a third account and so on',
      'tambah_akun_default': 'Add New Account',
      'hapus_title': 'Delete Account?',
      'hapus_desc': 'Are you sure you want to delete account "{name}"? Recorded transactions with this account won\'t be deleted.',
      'edit_title': 'Edit Account Balance & Name',
      'nama_akun': 'Account Name',
      'saldo_awal': 'Current Balance (IDR)',
      'tambah_title': 'Add New Account',
      'error_empty_name': 'Account name cannot be empty',
      'error_invalid_balance': 'Invalid balance value',
      'sukses_tambah': 'New account successfully added',
      'sukses_edit': 'Account info successfully updated',
      'sukses_hapus': 'Account successfully deleted',
      'tutup_buku_modal_title': 'Verify End Balance',
      'tutup_buku_modal_desc': 'Please check your account balances below and make sure they match your actual bank statements or physical wallets.',
      'tutup_buku_confirm': 'Verify & Close Books',
      'tutup_buku_sukses': 'Successfully closed books and verified end balances!',
      'income': 'Total Income',
      'expense': 'Total Expenses',
      'net': 'Net Income',
      'ikon_kustom': 'Custom Icon',
      'ikon_kustom_dipilih': 'Custom Icon Selected',
      'unggah_ikon_kustom': 'Upload Custom Icon',
      'pilih_ikon': 'Select Icon:',
    }
  };
}

class KelolaAkunScreen extends StatefulWidget {
  final List<FinAccount> userAccounts;
  final bool isDark;
  final String appLanguage;
  final List<Transaction> transactions;
  final Function(List<FinAccount>) onAccountsChanged;

  const KelolaAkunScreen({
    super.key,
    required this.userAccounts,
    required this.isDark,
    required this.appLanguage,
    required this.transactions,
    required this.onAccountsChanged,
  });

  @override
  State<KelolaAkunScreen> createState() => _KelolaAkunScreenState();
}

class _KelolaAkunScreenState extends State<KelolaAkunScreen> {
  late List<FinAccount> _localAccounts;

  @override
  void initState() {
    super.initState();
    _localAccounts = List<FinAccount>.from(widget.userAccounts);
  }

  _KelolaAkunTranslation get _t => _KelolaAkunTranslation(widget.appLanguage);

  void _triggerUpdate() {
    widget.onAccountsChanged(_localAccounts);
  }

  String _getTxAccountIdLocal(Transaction tx) {
    if (tx.accountId != null) {
      if (_localAccounts.any((a) => a.id == tx.accountId)) {
        return tx.accountId!;
      }
    }
    return _localAccounts.isNotEmpty ? _localAccounts.first.id : 'bank';
  }

  double _getAccountBalanceInScreen(String accountId) {
    final account = _localAccounts.firstWhere(
      (a) => a.id == accountId,
      orElse: () => FinAccount(id: 'temp', name: 'temp', balance: 0, emoji: ''),
    );
    double txDiff = 0;
    for (var tx in widget.transactions) {
      if (tx.type == 'transfer') {
        if (tx.accountId == accountId) {
          txDiff -= tx.amount;
        } else if (tx.transferToAccountId == accountId) {
          txDiff += tx.amount;
        }
      } else {
        final txAccId = _getTxAccountIdLocal(tx);
        if (txAccId == accountId) {
          if (tx.type == 'income') {
            txDiff += tx.amount;
          } else {
            txDiff -= tx.amount;
          }
        }
      }
    }
    return account.balance + txDiff;
  }

  double _getTxDiff(String accountId) {
    double txDiff = 0;
    for (var tx in widget.transactions) {
      if (tx.type == 'transfer') {
        if (tx.accountId == accountId) {
          txDiff -= tx.amount;
        } else if (tx.transferToAccountId == accountId) {
          txDiff += tx.amount;
        }
      } else {
        final txAccId = _getTxAccountIdLocal(tx);
        if (txAccId == accountId) {
          if (tx.type == 'income') {
            txDiff += tx.amount;
          } else {
            txDiff -= tx.amount;
          }
        }
      }
    }
    return txDiff;
  }

  void _showAddAccountDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => TambahEditAkunDialog(
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
        currentCalculatedBalance: 0,
      ),
    );

    if (result != null) {
      setState(() {
        final newId = 'acc-${DateTime.now().millisecondsSinceEpoch}';
        _localAccounts.add(
          FinAccount(
            id: newId,
            name: result['name'] as String,
            balance: result['balance'] as double,
            iconCodePoint: result['iconCodePoint'] as int?,
            iconFontFamily: result['iconFontFamily'] as String?,
            emoji: result['emoji'] as String?,
            customIconBase64: result['customIconBase64'] as String?,
          ),
        );
      });
      _triggerUpdate();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_t.get('sukses_tambah'))),
        );
      }
    }
  }

  void _showEditAccountDialog(FinAccount acc, double currentCalculatedBalance) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => TambahEditAkunDialog(
        accountToEdit: acc,
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
        currentCalculatedBalance: currentCalculatedBalance,
      ),
    );

    if (result != null) {
      setState(() {
        acc.name = result['name'] as String;
        final targetBalance = result['balance'] as double;
        final txDiff = _getTxDiff(acc.id);
        acc.balance = targetBalance - txDiff;
        acc.iconCodePoint = result['iconCodePoint'] as int?;
        acc.iconFontFamily = result['iconFontFamily'] as String?;
        acc.emoji = result['emoji'] as String?;
        acc.customIconBase64 = result['customIconBase64'] as String?;
      });
      _triggerUpdate();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_t.get('sukses_edit'))),
        );
      }
    }
  }

  void _showDeleteAccountConfirm(FinAccount acc) {
    final colors = NectarTheme(widget.isDark);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t.get('hapus_title'),
          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
        ),
        content: Text(
          _t.get('hapus_desc', args: {'name': acc.name}),
          style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_t.get('batal'), style: GoogleFonts.outfit(color: colors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: () {
              setState(() {
                _localAccounts.removeWhere((a) => a.id == acc.id);
              });
              _triggerUpdate();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(_t.get('sukses_hapus'))),
              );
            },
            child: Text(_t.get('hapus'), style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showTutupBukuDetails(BuildContext context, NectarTheme colors) {
    double totalIncome = 0;
    double totalExpense = 0;
    for (var tx in widget.transactions) {
      if (tx.type == 'income') {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
    }
    double netSavings = totalIncome - totalExpense;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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
              _t.get('tutup_buku_modal_title'),
              style: GoogleFonts.outfit(color: colors.text, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _t.get('tutup_buku_modal_desc'),
              style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border.withOpacity(0.5)),
              ),
              child: Column(
                children: [
                  _buildSummaryRow(colors, _t.get('income'), totalIncome, colors.green),
                  const SizedBox(height: 8),
                  _buildSummaryRow(colors, _t.get('expense'), totalExpense, colors.red),
                  const Divider(height: 20, thickness: 1),
                  _buildSummaryRow(
                    colors,
                    _t.get('net'),
                    netSavings,
                    netSavings >= 0 ? colors.green : colors.red,
                    isBold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ..._localAccounts.map((acc) {
              final balance = _getAccountBalanceInScreen(acc.id);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: colors.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border.withValues(alpha: 0.5)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        buildAccountIcon(acc, accentColor: colors.accent),
                        const SizedBox(width: 8),
                        Text(acc.name, style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600, fontSize: 13)),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          formatFullRupiah(balance),
                          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.check_circle_rounded, color: colors.green, size: 18),
                      ],
                    ),
                  ],
                ),
              );
            }),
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
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_t.get('tutup_buku_sukses')),
                      backgroundColor: colors.green,
                    ),
                  );
                },
                child: Text(
                  _t.get('tutup_buku_confirm'),
                  style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(NectarTheme colors, String label, double val, Color valColor, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            color: colors.textSub,
            fontSize: 12,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          formatFullRupiah(val),
          style: GoogleFonts.outfit(
            color: valColor,
            fontSize: 12,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildAccountItem(NectarTheme colors, FinAccount acc, double balance) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.border.withOpacity(0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: widget.isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFF1F3F5),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: buildAccountIcon(acc, accentColor: colors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  acc.name,
                  style: GoogleFonts.outfit(
                    color: colors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatFullRupiah(balance),
                  style: GoogleFonts.outfit(
                    color: colors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: colors.textMuted),
            color: colors.card,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (val) {
              if (val == 'edit') {
                _showEditAccountDialog(acc, balance);
              } else if (val == 'delete') {
                _showDeleteAccountConfirm(acc);
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_rounded, color: colors.text, size: 18),
                    const SizedBox(width: 8),
                    Text(_t.get('edit'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),
                  ],
                ),
              ),
              if (_localAccounts.length > 2)
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_rounded, color: colors.red, size: 18),
                      const SizedBox(width: 8),
                      Text(_t.get('hapus'), style: GoogleFonts.outfit(color: colors.red, fontSize: 13)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton(NectarTheme colors) {
    String buttonText = _t.get('tambah_akun_default');
    if (_localAccounts.length == 2) {
      buttonText = _t.get('tambah_akun_ketiga');
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: _showAddAccountDialog,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              buttonText,
              style: GoogleFonts.outfit(
                color: widget.isDark ? const Color(0xFF8B85FF) : const Color(0xFF1A3B8B),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);

    final mainWidget = Scaffold(
      backgroundColor: colors.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back_rounded, color: colors.text),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                Text(
                  _t.get('title'),
                  style: GoogleFonts.outfit(
                    color: colors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            GestureDetector(
              onTap: () => _showTutupBukuDetails(context, colors),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFFEBF1FA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: widget.isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFD3E2F4),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: widget.isDark
                            ? Colors.white.withOpacity(0.05)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.event_available_rounded,
                        color: widget.isDark ? const Color(0xFF8B85FF) : const Color(0xFF1A3B8B),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t.get('tutup_buku_title'),
                            style: GoogleFonts.outfit(
                              color: widget.isDark ? Colors.white : const Color(0xFF1A3B8B),
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _t.get('tutup_buku_desc'),
                            style: GoogleFonts.outfit(
                              color: widget.isDark
                                  ? Colors.white.withOpacity(0.6)
                                  : const Color(0xFF1A3B8B).withOpacity(0.7),
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: widget.isDark ? const Color(0xFF6C63FF) : const Color(0xFF1A3B8B),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _localAccounts.length,
              itemBuilder: (context, index) {
                final acc = _localAccounts[index];
                final balance = _getAccountBalanceInScreen(acc.id);
                return _buildAccountItem(colors, acc, balance);
              },
            ),
            _buildAddButton(colors),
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

class TambahEditAkunDialog extends StatefulWidget {
  final FinAccount? accountToEdit;
  final bool isDark;
  final String appLanguage;
  final double currentCalculatedBalance;

  const TambahEditAkunDialog({
    super.key,
    this.accountToEdit,
    required this.isDark,
    required this.appLanguage,
    required this.currentCalculatedBalance,
  });

  @override
  State<TambahEditAkunDialog> createState() => _TambahEditAkunDialogState();
}

class _TambahEditAkunDialogState extends State<TambahEditAkunDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _balanceController = TextEditingController();
  String? customIconBase64;
  IconData? selectedIcon;
  String? selectedEmoji;
  String activeTab = 'icons';

  final List<IconData> iconList = [
    Icons.account_balance_wallet_rounded,
    Icons.credit_card_rounded,
    Icons.account_balance_rounded,
    Icons.payments_rounded,
    Icons.monetization_on_rounded,
    Icons.savings_rounded,
    Icons.currency_lira_rounded,
    Icons.currency_yen_rounded,
    Icons.paid_rounded,
    Icons.wallet_rounded,
    Icons.storefront_rounded,
    Icons.attach_money_rounded,
    Icons.home_rounded,
    Icons.work_rounded,
    Icons.stars_rounded,
  ];

  final List<String> emojiList = [
    '🏦', '💵', '💳', '📱', '💰', '👛', '🐷', '🛍️', '💼', '🏡', '🪙', '📊', '📈', '🔑', '💎'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.accountToEdit != null) {
      final acc = widget.accountToEdit!;
      _nameController.text = acc.name;
      _balanceController.text = widget.currentCalculatedBalance.toInt().toString();
      customIconBase64 = acc.customIconBase64;
      if (acc.iconCodePoint != null) {
        selectedIcon = IconData(
          acc.iconCodePoint!,
          fontFamily: acc.iconFontFamily ?? 'MaterialIcons',
        );
      }
      selectedEmoji = acc.emoji;
      if (selectedEmoji != null && selectedIcon == null && customIconBase64 == null) {
        activeTab = 'emoji';
      }
    } else {
      selectedIcon = Icons.account_balance_wallet_rounded;
      _balanceController.text = '0';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  _KelolaAkunTranslation get _t => _KelolaAkunTranslation(widget.appLanguage);

  void _save() {
    final name = _nameController.text.trim();
    final balStr = _balanceController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t.get('error_empty_name'))),
      );
      return;
    }
    final bal = double.tryParse(balStr);
    if (bal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t.get('error_invalid_balance'))),
      );
      return;
    }

    Navigator.pop(context, {
      'name': name,
      'balance': bal,
      'iconCodePoint': selectedIcon?.codePoint,
      'iconFontFamily': selectedIcon?.fontFamily,
      'emoji': selectedEmoji,
      'customIconBase64': customIconBase64,
    });
  }

  Widget _buildTabItem(NectarTheme colors, String key, String label) {
    final isSelected = activeTab == key;
    return GestureDetector(
      onTap: () => setState(() => activeTab = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? colors.accent : colors.border,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: isSelected ? Colors.white : colors.textSub,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(24),
        ),
        width: 400,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.accent, colors.accentLight],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.account_balance_wallet_rounded, color: colors.accent, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        widget.accountToEdit != null ? _t.get('edit_title') : _t.get('tambah_title'),
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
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
                      Text(_t.get('nama_akun'), style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _nameController,
                        style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          hintText: widget.appLanguage == 'en' ? 'e.g. BCA, GoPay, Cash' : 'cth. BCA, GoPay, Kas',
                          hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                          filled: true,
                          fillColor: colors.bg,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(_t.get('saldo_awal'), style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _balanceController,
                        keyboardType: TextInputType.number,
                        style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          prefixText: globalAppCurrency == 'USD' ? '\$ ' : 'Rp ',
                          prefixStyle: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.w600),
                          filled: true,
                          fillColor: colors.bg,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(_t.get('pilih_ikon'), style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _buildTabItem(colors, 'icons', widget.appLanguage == 'en' ? 'Icons' : 'Ikon'),
                          const SizedBox(width: 8),
                          _buildTabItem(colors, 'emoji', 'Emoji'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (activeTab == 'icons')
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: iconList.map((icon) {
                            final isSelected = selectedIcon == icon && selectedEmoji == null;
                            return GestureDetector(
                              onTap: () => setState(() {
                                selectedIcon = icon;
                                selectedEmoji = null;
                                customIconBase64 = null;
                              }),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isSelected ? colors.accent : colors.bg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: isSelected ? colors.accent : colors.border),
                                ),
                                child: Icon(
                                  icon,
                                  color: isSelected ? Colors.white : colors.textSub,
                                  size: 20,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      if (activeTab == 'emoji')
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: emojiList.map((emoji) {
                            final isSelected = selectedEmoji == emoji;
                            return GestureDetector(
                              onTap: () => setState(() {
                                selectedEmoji = emoji;
                                selectedIcon = null;
                                customIconBase64 = null;
                              }),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isSelected ? colors.accent.withOpacity(0.15) : colors.bg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: isSelected ? colors.accent : colors.border),
                                ),
                                alignment: Alignment.center,
                                child: Text(emoji, style: const TextStyle(fontSize: 22)),
                              ),
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: colors.border),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                _t.get('batal'),
                                style: GoogleFonts.outfit(
                                  color: colors.textSub,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colors.accent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                elevation: 0,
                              ),
                              onPressed: _save,
                              child: Text(
                                _t.get('simpan'),
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
