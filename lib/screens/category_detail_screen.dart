import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../models/models.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
// Halaman Detail Transaksi per Kategori kustom
class CategoryDetailScreen extends StatelessWidget {
  final String category;
  final String type; // 'income' or 'expense'
  final List<Transaction> transactions;
  final String periodLabel;
  final List<FinAccount> userAccounts;
  final NectarTheme colors;

  const CategoryDetailScreen({
    super.key,
    required this.category,
    required this.type,
    required this.transactions,
    required this.periodLabel,
    required this.userAccounts,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final double totalAmount = transactions.fold(0.0, (sum, t) => sum + t.amount);
    final isExpense = type == 'expense';

    final mainWidget = Scaffold(
      backgroundColor: colors.bg,
      appBar: AppBar(
        backgroundColor: colors.bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.text),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              category,
              style: GoogleFonts.outfit(
                color: colors.text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              periodLabel,
              style: GoogleFonts.outfit(
                color: colors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Premium Header Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isExpense
                    ? [colors.red.withValues(alpha: 0.8), colors.red]
                    : [colors.green.withValues(alpha: 0.8), colors.green],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: (isExpense ? colors.red : colors.green).withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: CategoryIconWidget(
                    categoryName: category,
                    size: 28,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${transactions.length} transaksi',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${isExpense ? '-' : '+'}${formatFullRupiah(totalAmount)}',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Section Title
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(
              'Daftar Transaksi',
              style: GoogleFonts.outfit(
                color: colors.text,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          // Transaction List
          if (transactions.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: Column(
                  children: [
                    const Text('📭', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 10),
                    Text(
                      'Belum ada transaksi di kategori ini!',
                      style: GoogleFonts.outfit(
                        color: colors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(transactions.length, (index) {
              final tx = transactions[index];
              final txExpense = tx.type == 'expense';
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (txExpense ? colors.red : colors.green).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        txExpense ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                        color: txExpense ? colors.red : colors.green,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.description.isEmpty ? tx.category : tx.description,
                            style: GoogleFonts.outfit(
                              color: colors.text,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Text(
                                _formatTxDateTime(tx.date),
                                style: GoogleFonts.outfit(
                                  color: colors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 3, height: 3,
                                decoration: BoxDecoration(
                                  color: colors.textMuted.withValues(alpha: 0.5),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _getAccountName(tx.accountId),
                                  style: GoogleFonts.outfit(
                                    color: colors.textMuted,
                                    fontSize: 10,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${txExpense ? '-' : '+'}${formatFullRupiah(tx.amount)}',
                      style: GoogleFonts.outfit(
                        color: txExpense ? colors.red : colors.green,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            }),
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

  String _formatTxDateTime(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final hasTime = dateStr.contains(' ') || dateStr.contains('T') || dateStr.contains(':');
      return DateFormat(hasTime ? 'd MMM yyyy, HH:mm' : 'd MMM yyyy').format(date);
    } catch (_) {
      return dateStr;
    }
  }

  String _getAccountName(String? accountId) {
    if (accountId == null) return 'Dana Pribadi';
    try {
      final acc = userAccounts.firstWhere((a) => a.id == accountId);
      return acc.name;
    } catch (_) {
      return 'Dana Pribadi';
    }
  }
}
