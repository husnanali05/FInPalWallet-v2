import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/input_pickers.dart';
import 'kelola_akun_screen.dart';
import 'manajemen_kategori_screen.dart';

class TambahTransaksiScreen extends StatefulWidget {
  final List<FinAccount> userAccounts;
  final List<Map<String, dynamic>> userCategories;
  final bool isDark;
  final String appLanguage;
  final String initialType;
  final String? activeAccountId;
  final Function(Transaction) onSave;
  final Transaction? initialTransaction; // if set, we are in EDIT mode

  const TambahTransaksiScreen({
    super.key,
    required this.userAccounts,
    required this.userCategories,
    required this.isDark,
    required this.appLanguage,
    required this.initialType,
    this.activeAccountId,
    required this.onSave,
    this.initialTransaction,
  });

  @override
  State<TambahTransaksiScreen> createState() => _TambahTransaksiScreenState();
}

class _TambahTransaksiScreenState extends State<TambahTransaksiScreen> {
  late String _type;
  late double _amount;
  final TextEditingController _amountCtrl = TextEditingController(text: '0');
  final TextEditingController _descriptionCtrl = TextEditingController();
  late String _category;
  late String _accountId;
  late String _transferToAccountId;
  late DateTime _selectedDateTime;
  late bool _excludeFromReports;

  String? _attachedImageBase64;
  String? _attachedImageMime;
  // ignore: unused_field
  XFile? _attachedImage; // lifecycle pair for _attachedImageBase64/_attachedImageMime

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _amount = 0;

    // ── EDIT MODE: pre-fill all fields from the existing transaction
    if (widget.initialTransaction != null) {
      final tx = widget.initialTransaction!;
      _type = tx.type;
      _amount = tx.amount;
      _amountCtrl.text = tx.amount == tx.amount.truncateToDouble()
          ? tx.amount.toInt().toString()
          : tx.amount.toString();
      _descriptionCtrl.text = tx.description;
      _category = tx.category;
      _accountId = tx.accountId ?? (widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : 'bank');
      _transferToAccountId = tx.transferToAccountId ?? 'ewallet';
      _excludeFromReports = tx.excludeFromReports;
      // parse date from tx.date string
      try {
        _selectedDateTime = DateTime.parse(tx.date);
      } catch (_) {
        _selectedDateTime = DateTime.now();
      }
      return; // skip normal init below
    }
    final initialCats = _getFilteredCats(_type);
    _category = initialCats.isNotEmpty ? (initialCats[0]['key'] as String) : 'Food';
    if (_type == 'transfer') {
      _category = 'Transfer';
    }

    if (widget.activeAccountId != null && widget.activeAccountId != 'all') {
      _accountId = widget.activeAccountId!;
    } else {
      _accountId = widget.userAccounts.isNotEmpty ? widget.userAccounts.first.id : 'bank';
    }

    if (widget.userAccounts.length > 1) {
      final otherAcc = widget.userAccounts.firstWhere((a) => a.id != _accountId, orElse: () => widget.userAccounts.first);
      _transferToAccountId = otherAcc.id;
    } else {
      _transferToAccountId = 'ewallet';
    }

    _selectedDateTime = DateTime.now();
    _excludeFromReports = false;
  }

  List<Map<String, dynamic>> _getFilteredCats(String currentType) {
    if (currentType == 'transfer') {
      return widget.userCategories.where((c) => c['key'] == 'Transfer').toList();
    }
    return widget.userCategories.where((c) {
      final cType = c['type'] as String;
      if (currentType == 'expense') {
        return cType == 'expense' || cType == 'both';
      } else {
        return cType == 'income' || cType == 'both';
      }
    }).toList();
  }

  Widget _buildTransferFlow(NectarTheme colors, bool isEn) {
    final fromAcc = widget.userAccounts.firstWhere(
      (a) => a.id == _accountId,
      orElse: () => FinAccount(id: 'temp', name: 'Unknown', balance: 0, emoji: '💳'),
    );
    final toAcc = widget.userAccounts.firstWhere(
      (a) => a.id == _transferToAccountId,
      orElse: () => FinAccount(id: 'temp', name: 'Unknown', balance: 0, emoji: '💳'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEn ? 'TRANSFER FLOW' : 'ALUR TRANSFER',
          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Stack(
          alignment: Alignment.center,
          children: [
            Column(
              children: [
                _buildTransferAccountItemCard(colors, isEn, isSource: true, account: fromAcc),
                const SizedBox(height: 12),
                _buildTransferAccountItemCard(colors, isEn, isSource: false, account: toAcc),
              ],
            ),
            GestureDetector(
              onTap: () {
                setState(() {
                  final temp = _accountId;
                  _accountId = _transferToAccountId;
                  _transferToAccountId = temp;
                });
              },
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.bg, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    )
                  ],
                ),
                child: const Icon(
                  Icons.swap_vert_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          isEn ? 'DATE & TIME' : 'TANGGAL & WAKTU',
          style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.border),
          ),
          child: _buildTanggalWaktuRow(colors),
        ),
      ],
    );
  }

  Widget _buildTransferAccountItemCard(NectarTheme colors, bool isEn, {required bool isSource, required FinAccount account}) {
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showAccountPicker(colors, isSource: isSource),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.isDark ? Colors.white.withOpacity(0.06) : colors.accent.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: buildAccountIcon(account, accentColor: colors.accent, size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isSource
                            ? (isEn ? 'From Account' : 'Dari Akun')
                            : (isEn ? 'To Account' : 'Ke Akun'),
                        style: GoogleFonts.outfit(
                          color: colors.textSub,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              account.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: colors.text,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '•  ${formatFullRupiah(account.balance)}',
                            style: GoogleFonts.outfit(
                              color: colors.textSub,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: colors.textSub,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _changeType(String newType) {
    setState(() {
      _type = newType;
      final cats = _getFilteredCats(newType);
      if (newType == 'transfer') {
        _category = 'Transfer';
      } else {
        final isValid = cats.any((c) => c['key'] == _category);
        if (!isValid) {
          _category = cats.isNotEmpty ? (cats[0]['key'] as String) : 'Food';
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final isEn = widget.appLanguage == 'en';

    Color typeColor;
    if (_type == 'income') {
      typeColor = colors.green;
    } else if (_type == 'expense') {
      typeColor = colors.red;
    } else {
      typeColor = Colors.blue;
    }

    final tabItems = [
      {'type': 'expense', 'label': isEn ? 'Expense' : 'Pengeluaran', 'icon': Icons.arrow_drop_up_rounded},
      {'type': 'income', 'label': isEn ? 'Income' : 'Pemasukan', 'icon': Icons.arrow_circle_down_rounded},
      {'type': 'transfer', 'label': isEn ? 'Transfer' : 'Transfer', 'icon': Icons.upload_rounded},
    ];

    return Scaffold(
      backgroundColor: colors.bg,
      appBar: AppBar(
        backgroundColor: colors.bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.text),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.initialTransaction != null
              ? (isEn ? 'Edit Transaction' : 'Edit Transaksi')
              : (isEn ? 'Add Transaction' : 'Tambah Transaksi'),
          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Segmented tabs
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: tabItems.map((item) {
                  return _buildTabItem(colors, item);
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _type == 'transfer'
                        ? (isEn ? 'Transfer Amount' : 'Jumlah Transfer')
                        : (isEn ? 'Amount' : 'Jumlah'),
                    style: GoogleFonts.outfit(
                      color: colors.textSub,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        globalAppCurrency == 'USD' ? '\$' : 'Rp',
                        style: GoogleFonts.outfit(
                          color: colors.text,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: false),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
                            CurrencyInputFormatter(currency: globalAppCurrency),
                          ],
                          textAlign: TextAlign.right,
                          style: GoogleFonts.outfit(
                            color: colors.text,
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: '0',
                            hintStyle: GoogleFonts.outfit(
                              color: colors.textSub.withOpacity(0.4),
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                            ),
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (val) {
                            setState(() {
                              final clean = val.replaceAll(RegExp(r'[^\d]'), '');
                              _amount = double.tryParse(clean) ?? 0;
                            });
                          },
                        ),
                      ),
                      if (_type != 'transfer') ...[
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () => _showCalculatorSheet(colors),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: colors.isDark ? Colors.white.withOpacity(0.08) : colors.accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.calculate_rounded,
                              color: colors.accent,
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_type == 'transfer') ...[
              _buildTransferFlow(colors, isEn),
            ] else ...[
              // DETAIL TRANSAKSI
              Text(
                isEn ? 'TRANSACTION DETAILS' : 'DETAIL TRANSAKSI',
                style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border),
                ),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  alignment: Alignment.topCenter,
                  child: Column(
                    children: [
                      _buildTitleTextField(colors),
                      const Divider(height: 1),
                      _buildKategoriRow(colors),
                      const Divider(height: 1),
                      _buildAkunRow(colors, isSource: true),
                      const Divider(height: 1),
                      _buildTanggalWaktuRow(colors),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),

            if (_type != 'transfer') ...[
              // PENGATURAN
              Text(
                isEn ? 'SETTINGS' : 'PENGATURAN',
                style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      value: _excludeFromReports,
                      onChanged: (val) {
                        setState(() {
                          _excludeFromReports = val;
                        });
                      },
                      activeColor: colors.accent,
                      title: Text(
                        isEn ? 'Do not include in reports' : 'Jangan masukkan ke laporan',
                        style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: Text(
                        isEn
                            ? 'This transaction won\'t appear in reports, budgets, and exports'
                            : 'Transaksi ini tidak akan muncul di laporan, anggaran, dan ekspor',
                        style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
                      ),
                    ),
                    const Divider(height: 1),
                    _buildPhotoAttachmentTile(colors),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ] else ...[
              const SizedBox(height: 16),
            ],

            // Confirm button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: typeColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                onPressed: () {
                  if (_amount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isEn ? 'Please enter a valid amount' : 'Harap masukkan jumlah saldo yang valid'),
                      ),
                    );
                    return;
                  }

                  if (_type != 'transfer' && _descriptionCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isEn ? 'Please enter a transaction title' : 'Harap masukkan judul transaksi'),
                      ),
                    );
                    return;
                  }

                  final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDateTime);
                  // In edit mode, keep original ID so _updateTransaction can find it
                  final txId = widget.initialTransaction?.id ?? 'tx-fab-${DateTime.now().millisecondsSinceEpoch}';
                  // Preserve existing receipt URL if no new image attached
                  final receiptUrl = _attachedImageBase64 != null
                      ? 'data:$_attachedImageMime;base64,$_attachedImageBase64'
                      : widget.initialTransaction?.receiptUrl;
                  // Preserve existing slangComment in edit mode
                  final slangComment = widget.initialTransaction != null
                      ? widget.initialTransaction!.slangComment
                      : 'Added via screen';
                  final tx = Transaction(
                    id: txId,
                    date: dateStr,
                    category: _category,
                    amount: _amount,
                    description: _type == 'transfer' ? 'Transfer' : _descriptionCtrl.text.trim(),
                    type: _type,
                    accountId: _accountId,
                    transferToAccountId: _type == 'transfer' ? _transferToAccountId : null,
                    excludeFromReports: _excludeFromReports,
                    receiptUrl: receiptUrl,
                    slangComment: slangComment,
                    time: DateFormat('HH:mm').format(_selectedDateTime),
                  );

                  widget.onSave(tx);
                  Navigator.pop(context);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_type == 'transfer') ...[
                      const Icon(Icons.send_rounded, size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      _type == 'transfer'
                          ? (isEn ? 'Save Transfer' : 'Simpan Transfer')
                          : (isEn ? 'Save Transaction' : 'Simpan Transaksi'),
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem(NectarTheme colors, Map<String, dynamic> item) {
    final isSelected = _type == item['type'];
    Color activeColor;
    if (item['type'] == 'income') {
      activeColor = colors.green;
    } else if (item['type'] == 'expense') {
      activeColor = colors.red;
    } else {
      activeColor = Colors.blue;
    }
    return Expanded(
      child: GestureDetector(
        onTap: () => _changeType(item['type'] as String),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                item['icon'] as IconData,
                color: isSelected ? Colors.white : colors.textSub,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                item['label'] as String,
                style: GoogleFonts.outfit(
                  color: isSelected ? Colors.white : colors.textSub,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitleTextField(NectarTheme colors) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.notes_rounded, color: colors.accent, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              controller: _descriptionCtrl,
              style: GoogleFonts.outfit(
                color: colors.text,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                hintText: widget.appLanguage == 'en' ? 'Description (e.g. Lunch)' : 'Judul (Contoh: Makan siang)',
                hintStyle: GoogleFonts.outfit(
                  color: colors.textSub.withOpacity(0.5),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKategoriRow(NectarTheme colors) {
    final catMap = widget.userCategories.firstWhere(
      (c) => c['key'].toString().toLowerCase() == _category.toLowerCase() ||
             c['name'].toString().toLowerCase() == _category.toLowerCase(),
      orElse: () => {'name': _category, 'emoji': '📂'},
    );
    final emoji = catMap['emoji'] as String? ?? '📂';
    final name = catMap['name'] as String? ?? _category;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _showCategoryPicker(colors),
            child: Row(
              children: [
                Icon(Icons.grid_view_rounded, color: colors.accent, size: 20),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.appLanguage == 'en' ? 'Category' : 'Kategori',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$emoji $name',
                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: colors.isDark ? Colors.white.withOpacity(0.08) : colors.textSub.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_downward_rounded,
                    size: 12,
                    color: colors.textSub,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: GestureDetector(
              onTap: () => _showTambahKategoriDialog(colors),
              child: Text(
                widget.appLanguage == 'en' ? 'Can\'t find category? Add new' : 'Tidak menemukan kategori? Tambah baru',
                style: GoogleFonts.outfit(color: Colors.blue, fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCategoryPicker(NectarTheme colors) {
    final cats = _getFilteredCats(_type);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                widget.appLanguage == 'en' ? 'Select Category' : 'Pilih Kategori',
                style: GoogleFonts.outfit(color: colors.text, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: cats.length,
                  itemBuilder: (context, index) {
                    final c = cats[index];
                    final key = c['key'] as String;
                    final name = c['name'] as String;
                    final emoji = c['emoji'] as String? ?? '📂';
                    final isSelected = _category.toLowerCase() == key.toLowerCase();

                    return ListTile(
                      leading: Text(emoji, style: const TextStyle(fontSize: 20)),
                      title: Text(
                        name,
                        style: GoogleFonts.outfit(
                          color: isSelected ? colors.accent : colors.text,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      trailing: isSelected ? Icon(Icons.check_circle_rounded, color: colors.accent) : null,
                      onTap: () {
                        setState(() {
                          _category = key;
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showTambahKategoriDialog(NectarTheme colors) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => TambahKategoriDialog(
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
      ),
    );
    if (result != null) {
      setState(() {
        widget.userCategories.add(result);
        _category = result['key'] as String;
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('finpal_user_categories', jsonEncode(widget.userCategories));
      globalUserCategories = widget.userCategories;
    }
  }

  Widget _buildAkunRow(NectarTheme colors, {required bool isSource}) {
    final accountId = isSource ? _accountId : _transferToAccountId;
    final account = widget.userAccounts.firstWhere(
      (a) => a.id == accountId,
      orElse: () => FinAccount(id: 'temp', name: 'Unknown', balance: 0, emoji: '💳'),
    );

    String label = '';
    if (_type == 'transfer') {
      label = isSource
          ? (widget.appLanguage == 'en' ? 'From Account' : 'Dari Rekening/Dompet')
          : (widget.appLanguage == 'en' ? 'To Account' : 'Ke Rekening/Dompet');
    } else {
      label = _type == 'income'
          ? (widget.appLanguage == 'en' ? 'To Account' : 'Ke Rekening/Dompet')
          : (widget.appLanguage == 'en' ? 'From Account' : 'Dari Rekening/Dompet');
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _showAccountPicker(colors, isSource: isSource),
            child: Row(
              children: [
                Icon(Icons.account_balance_wallet_rounded, color: colors.accent, size: 20),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account.name,
                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: colors.isDark ? Colors.white.withOpacity(0.08) : colors.textSub.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_downward_rounded,
                    size: 12,
                    color: colors.textSub,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: GestureDetector(
              onTap: () => _showTambahAkunDialog(colors),
              child: Text(
                widget.appLanguage == 'en' ? 'Need a new account? Add here' : 'Butuh akun baru? Tambah di sini',
                style: GoogleFonts.outfit(color: Colors.blue, fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAccountPicker(NectarTheme colors, {required bool isSource}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                widget.appLanguage == 'en' ? 'Select Account' : 'Pilih Akun/Dompet',
                style: GoogleFonts.outfit(color: colors.text, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: widget.userAccounts.length,
                  itemBuilder: (context, index) {
                    final acc = widget.userAccounts[index];
                    final isSelected = isSource ? _accountId == acc.id : _transferToAccountId == acc.id;

                    return ListTile(
                      leading: Text(acc.emoji ?? '💳', style: const TextStyle(fontSize: 20)),
                      title: Text(
                        acc.name,
                        style: GoogleFonts.outfit(
                          color: isSelected ? colors.accent : colors.text,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      trailing: isSelected ? Icon(Icons.check_circle_rounded, color: colors.accent) : null,
                      onTap: () {
                        setState(() {
                          if (isSource) {
                            _accountId = acc.id;
                            if (_type == 'transfer' && _transferToAccountId == _accountId) {
                              final otherAcc = widget.userAccounts.firstWhere((a) => a.id != _accountId, orElse: () => widget.userAccounts.first);
                              _transferToAccountId = otherAcc.id;
                            }
                          } else {
                            _transferToAccountId = acc.id;
                            if (_type == 'transfer' && _accountId == _transferToAccountId) {
                              final otherAcc = widget.userAccounts.firstWhere((a) => a.id != _transferToAccountId, orElse: () => widget.userAccounts.first);
                              _accountId = otherAcc.id;
                            }
                          }
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showTambahAkunDialog(NectarTheme colors) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => TambahEditAkunDialog(
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
        currentCalculatedBalance: 0,
      ),
    );
    if (result != null) {
      final newId = 'acc-${DateTime.now().millisecondsSinceEpoch}';
      final newAcc = FinAccount(
        id: newId,
        name: result['name'] as String,
        balance: result['balance'] as double,
        iconCodePoint: result['iconCodePoint'] as int?,
        iconFontFamily: result['iconFontFamily'] as String?,
        emoji: result['emoji'] as String?,
        customIconBase64: result['customIconBase64'] as String?,
      );
      setState(() {
        widget.userAccounts.add(newAcc);
        _accountId = newId;
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('finpal_accounts', jsonEncode(widget.userAccounts));
    }
  }

  Widget _buildTanggalWaktuRow(NectarTheme colors) {
    final formattedDate = DateFormat('EEEE, dd MMMM yyyy • HH:mm', widget.appLanguage == 'en' ? 'en_US' : 'id_ID')
        .format(_selectedDateTime);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: GestureDetector(
        onTap: () => _pickDateTime(colors),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, color: colors.accent, size: 20),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.appLanguage == 'en' ? 'Date & Time' : 'Tanggal & Waktu',
                  style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  formattedDate,
                  style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.isDark ? Colors.white.withOpacity(0.08) : colors.textSub.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_downward_rounded,
                size: 12,
                color: colors.textSub,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pickDateTime(NectarTheme colors) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (context) => CustomDateTimePickerDialog(
        initialDate: _selectedDateTime,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedDateTime = picked;
      });
    }
  }

  Widget _buildPhotoAttachmentTile(NectarTheme colors) {
    final isEn = widget.appLanguage == 'en';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEn ? 'RECEIPT' : 'LAMPIRAN NOTA',
            style: GoogleFonts.outfit(
              color: colors.textSub,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          if (_attachedImageBase64 != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      base64Decode(_attachedImageBase64!),
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEn ? 'Photo Attached' : 'Nota Terlampir',
                          style: GoogleFonts.outfit(
                            color: colors.text,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isEn ? 'Tap receipt icon to replace' : 'Ketuk nota untuk mengganti',
                          style: GoogleFonts.outfit(
                            color: colors.textSub,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: colors.red),
                    onPressed: () {
                      setState(() {
                        _attachedImage = null;
                        _attachedImageBase64 = null;
                        _attachedImageMime = null;
                      });
                    },
                  ),
                ],
              ),
            )
          else
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                decoration: BoxDecoration(
                  color: colors.isDark ? Colors.white.withOpacity(0.02) : colors.accent.withOpacity(0.02),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colors.accent.withOpacity(0.15),
                    style: BorderStyle.solid,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.accent.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.add_a_photo_outlined,
                        color: colors.accent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isEn ? 'Add Receipt Photo' : 'Lampirkan Foto Nota',
                      style: GoogleFonts.outfit(
                        color: colors.accent,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isEn ? 'Supports camera & gallery (Optional)' : 'Mendukung kamera & galeri (Opsional)',
                      style: GoogleFonts.outfit(
                        color: colors.textSub,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    final colors = NectarTheme(widget.isDark);
    final picker = ImagePicker();
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          widget.appLanguage == 'en' ? 'Attach Receipt' : 'Lampirkan Nota',
          style: GoogleFonts.outfit(
            color: colors.text,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        content: Text(
          widget.appLanguage == 'en'
              ? 'Take a photo or pick from gallery to attach.'
              : 'Ambil foto atau pilih dari galeri untuk melampirkan.',
          style: GoogleFonts.outfit(
            color: colors.textSub,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
            child: Text(
              widget.appLanguage == 'en' ? 'Gallery' : 'Galeri',
              style: GoogleFonts.outfit(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ImageSource.camera),
            child: Text(
              widget.appLanguage == 'en' ? 'Camera' : 'Kamera',
              style: GoogleFonts.outfit(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    if (source == null) return;
    try {
      if (source == ImageSource.camera && kIsWeb) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: colors.accent,
            content: Text(
              widget.appLanguage == 'en'
                  ? 'Note: Desktop browsers will open file upload instead of camera.'
                  : 'Catatan: Browser desktop akan membuka unggah berkas sebagai ganti kamera.',
              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );
      if (pickedFile == null) return;
      final bytes = await pickedFile.readAsBytes();
      final base64String = base64Encode(bytes);
      final ext = pickedFile.path.split('.').last.toLowerCase();
      String mime = 'image/jpeg';
      if (ext == 'png') mime = 'image/png';
      if (ext == 'gif') mime = 'image/gif';
      setState(() {
        _attachedImage = pickedFile;
        _attachedImageBase64 = base64String;
        _attachedImageMime = mime;
      });
    } catch (e) {
      debugPrint("Error picking image: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: colors.red,
            content: Text(
              widget.appLanguage == 'en'
                  ? 'Failed to open camera/gallery: $e'
                  : 'Gagal membuka kamera/galeri: $e',
              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
    }
  }

  void _showCalculatorSheet(NectarTheme colors) {
    String expression = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.only(left: 24, right: 24, top: 12, bottom: 24),
          child: StatefulBuilder(
            builder: (sheetCtx, setSheetState) {
              void pressKey(String key) {
                setSheetState(() {
                  if (key == 'C') {
                    expression = '';
                  } else if (key == '=') {
                    try {
                      final res = _evaluateArithmetic(expression);
                      expression = res.toStringAsFixed(2)
                          .replaceAll(RegExp(r'\.00$'), '')
                          .replaceAll(RegExp(r'0$'), '')
                          .replaceAll(RegExp(r'\.$'), '');
                    } catch (_) {
                      expression = 'Error';
                    }
                  } else if (key == 'Done') {
                    double val = 0;
                    try {
                      val = _evaluateArithmetic(expression);
                    } catch (_) {}
                    final formatted = (globalAppCurrency == 'USD'
                            ? NumberFormat.decimalPattern('en_US')
                            : NumberFormat.decimalPattern('id_ID'))
                        .format(val);
                    setState(() {
                      _amount = val;
                      _amountCtrl.text = formatted;
                    });
                    Navigator.pop(sheetCtx);
                  } else {
                    if (expression == 'Error' || expression == '0') {
                      expression = key;
                    } else {
                      expression += key;
                    }
                  }
                });
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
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
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.elevatedCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.border),
                    ),
                    alignment: Alignment.centerRight,
                    child: Text(
                      expression.isEmpty ? '0' : expression,
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    shrinkWrap: true,
                    crossAxisCount: 4,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.8,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (var k in ['7', '8', '9', '/']) _buildCalcButton(k, pressKey, colors),
                      for (var k in ['4', '5', '6', '*']) _buildCalcButton(k, pressKey, colors),
                      for (var k in ['1', '2', '3', '-']) _buildCalcButton(k, pressKey, colors),
                      for (var k in ['C', '0', '=', '+']) _buildCalcButton(k, pressKey, colors),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.accent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      onPressed: () => pressKey('Done'),
                      child: Text(
                        widget.appLanguage == 'en' ? 'Use Value' : 'Gunakan Nilai',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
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

  Widget _buildCalcButton(String val, Function(String) onPressed, NectarTheme colors) {
    final isOperator = ['/', '*', '-', '+', '='].contains(val);
    final isClear = val == 'C';
    Color bg = colors.elevatedCard;
    Color fg = colors.text;
    if (isOperator) {
      bg = colors.accent.withOpacity(0.15);
      fg = colors.accent;
    } else if (isClear) {
      bg = colors.red.withOpacity(0.15);
      fg = colors.red;
    }
    return GestureDetector(
      onTap: () => onPressed(val),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          val,
          style: GoogleFonts.outfit(
            color: fg,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  double _evaluateArithmetic(String expr) {
    if (expr.isEmpty) return 0;
    expr = expr.replaceAll(' ', '');
    try {
      return _parseExpression(expr);
    } catch (_) {
      return 0;
    }
  }

  double _parseExpression(String expr) {
    List<String> parts = [];
    List<String> ops = [];
    int start = 0;

    for (int i = 0; i < expr.length; i++) {
      if (expr[i] == '+' || expr[i] == '-') {
        if (i == 0 || expr[i - 1] == '+' || expr[i - 1] == '-' || expr[i - 1] == '*' || expr[i - 1] == '/') {
          continue;
        }
        parts.add(expr.substring(start, i));
        ops.add(expr[i]);
        start = i + 1;
      }
    }
    parts.add(expr.substring(start));

    double result = _parseTerm(parts[0]);
    for (int i = 0; i < ops.length; i++) {
      double term = _parseTerm(parts[i + 1]);
      if (ops[i] == '+') {
        result += term;
      } else {
        result -= term;
      }
    }
    return result;
  }

  double _parseTerm(String term) {
    List<String> parts = [];
    List<String> ops = [];
    int start = 0;
    for (int i = 0; i < term.length; i++) {
      if (term[i] == '*' || term[i] == '/') {
        parts.add(term.substring(start, i));
        ops.add(term[i]);
        start = i + 1;
      }
    }
    parts.add(term.substring(start));

    double result = double.tryParse(parts[0]) ?? 0;
    for (int i = 0; i < ops.length; i++) {
      double val = double.tryParse(parts[i + 1]) ?? 0;
      if (ops[i] == '*') {
        result *= val;
      } else {
        if (val != 0) {
          result /= val;
        } else {
          result = 0;
        }
      }
    }
    return result;
  }
}
