import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/savings.dart';
import '../models/transaction.dart';
import '../utils/financial_health_calculator.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../utils/web_file_helper.dart';

/// Financial Health Score (0–100) & Shareable Monthly FinPal Wrapped screen (`T-015`).
class FinPalWrappedScreen extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final List<Transaction> transactions;
  final List<Budget> budgets;
  final List<Map<String, dynamic>> hutangPiutang;
  final double totalAssets;
  final double currentSavings;
  final DateTime? initialMonth;

  const FinPalWrappedScreen({
    super.key,
    required this.isDark,
    required this.appLanguage,
    required this.transactions,
    required this.budgets,
    required this.hutangPiutang,
    required this.totalAssets,
    required this.currentSavings,
    this.initialMonth,
  });

  @override
  State<FinPalWrappedScreen> createState() => _FinPalWrappedScreenState();
}

class _FinPalWrappedScreenState extends State<FinPalWrappedScreen> {
  final GlobalKey _wrappedCardKey = GlobalKey();
  late DateTime _selectedMonth;
  bool _isExportingPng = false;

  bool get _isEn => widget.appLanguage == 'en';

  @override
  void initState() {
    super.initState();
    final ref = widget.initialMonth ?? DateTime.now();
    _selectedMonth = DateTime(ref.year, ref.month, 1);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + delta, 1);
    });
  }

  Color _scoreColor(NectarTheme colors, FinancialHealthReport report) {
    if (!report.hasActivity) return colors.textMuted;
    if (report.score >= 80) return colors.green;
    if (report.score >= 65) return const Color(0xFF10B981);
    if (report.score >= 45) return colors.amber;
    return colors.red;
  }

  Future<void> _downloadWrappedPng(MonthlyWrappedReport report) async {
    if (_isExportingPng) return;
    setState(() => _isExportingPng = true);
    try {
      final renderObject = _wrappedCardKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEn
                  ? 'Wrapped card is not ready to export yet.'
                  : 'Kartu Wrapped belum siap untuk diekspor.',
            ),
          ),
        );
        return;
      }

      final ui.Image image = await renderObject.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();

      final fileName =
          'finpal-wrapped-${report.year}-${report.month.toString().padLeft(2, '0')}.png';
      final ok = downloadBinaryFile(fileName, bytes, mimeType: 'image/png');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? (_isEn
                    ? 'Saved $fileName!'
                    : 'Berhasil mengunduh $fileName!')
                : (_isEn
                    ? 'Image rendered (${(bytes.length / 1024).toStringAsFixed(0)} KB). Direct file download is available on Web; use Copy Summary here.'
                    : 'Gambar siap (${(bytes.length / 1024).toStringAsFixed(0)} KB). Unduhan langsung aktif di Web; gunakan Salin Ringkasan di perangkat ini.'),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEn
                ? 'Could not export PNG. Try Copy Summary instead.'
                : 'Gagal mengekspor PNG. Coba gunakan Salin Ringkasan.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExportingPng = false);
      }
    }
  }

  Future<void> _copyWrappedSummary(MonthlyWrappedReport report) async {
    final text = FinancialHealthCalculator.formatWrappedShareText(
      report,
      formatAmount: formatFullRupiah,
      appLanguage: widget.appLanguage,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEn
              ? 'FinPal Wrapped summary copied to clipboard!'
              : 'Ringkasan FinPal Wrapped disalin ke clipboard!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final wrapped = FinancialHealthCalculator.computeMonthlyWrapped(
      transactions: widget.transactions,
      budgets: widget.budgets,
      hutangPiutang: widget.hutangPiutang,
      totalAssets: widget.totalAssets,
      currentSavings: widget.currentSavings,
      targetMonth: _selectedMonth,
    );
    final health = wrapped.healthReport;
    final scoreTint = _scoreColor(colors, health);
    final monthLabel = _isEn ? wrapped.monthLabelEn : wrapped.monthLabelId;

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
                    _isEn ? 'Health Score & Wrapped' : 'Skor Finansial & Wrapped',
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
            // Month switcher bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('wrapped_prev_month'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _shiftMonth(-1),
                    icon: Icon(Icons.chevron_left_rounded, color: colors.text),
                  ),
                  Expanded(
                    child: Text(
                      monthLabel,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('wrapped_next_month'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _shiftMonth(1),
                    icon: Icon(Icons.chevron_right_rounded, color: colors.text),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Financial Health Score (0-100) card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: scoreTint.withOpacity(0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 82,
                        height: 82,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 78,
                              height: 78,
                              child: CircularProgressIndicator(
                                value: health.hasActivity
                                    ? (health.score / 100.0).clamp(0.0, 1.0)
                                    : 0.0,
                                strokeWidth: 7,
                                backgroundColor: colors.bg,
                                valueColor: AlwaysStoppedAnimation<Color>(scoreTint),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${health.score}',
                                  style: GoogleFonts.outfit(
                                    color: colors.text,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    height: 1.0,
                                  ),
                                ),
                                Text(
                                  '/100',
                                  style: GoogleFonts.outfit(
                                    color: colors.textMuted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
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
                                  '${health.emoji} ${_isEn ? health.statusEn : health.statusId}',
                                  style: GoogleFonts.outfit(
                                    color: scoreTint,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scoreTint.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Grade ${health.grade}',
                                    style: GoogleFonts.outfit(
                                      color: scoreTint,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _isEn ? health.adviceEn : health.adviceId,
                              style: GoogleFonts.outfit(
                                color: colors.textSub,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isEn ? 'Score Breakdown' : 'Rincian 4 Pilar Kesehatan',
                    style: GoogleFonts.outfit(
                      color: colors.text,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...health.pillars.map((pillar) {
                    final double pct = pillar.maxScore > 0
                        ? (pillar.score / pillar.maxScore).clamp(0.0, 1.0)
                        : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _isEn ? pillar.labelEn : pillar.labelId,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    color: colors.text,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                '${pillar.score}/${pillar.maxScore}',
                                style: GoogleFonts.outfit(
                                  color: scoreTint,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 6,
                              backgroundColor: colors.bg,
                              valueColor: AlwaysStoppedAnimation<Color>(scoreTint),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _isEn ? pillar.detailEn : pillar.detailId,
                            style: GoogleFonts.outfit(
                              color: colors.textMuted,
                              fontSize: 10.5,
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

            // Shareable Monthly FinPal Wrapped Card
            RepaintBoundary(
              key: _wrappedCardKey,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1E1B4B),
                      Color(0xFF4C1D95),
                      Color(0xFF0F766E),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: colors.accent.withOpacity(0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'FINPAL WRAPPED',
                            style: GoogleFonts.outfit(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            monthLabel,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          wrapped.personaEmoji,
                          style: const TextStyle(fontSize: 34),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isEn ? wrapped.personaTitleEn : wrapped.personaTitleId,
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _isEn ? wrapped.personaTaglineEn : wrapped.personaTaglineId,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withOpacity(0.85),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildWrappedMetricTile(
                            label: _isEn ? 'Income' : 'Pemasukan',
                            value: formatFullRupiah(wrapped.totalIncome),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildWrappedMetricTile(
                            label: _isEn ? 'Expenses' : 'Pengeluaran',
                            value: formatFullRupiah(wrapped.totalExpense),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _buildWrappedMetricTile(
                            label: _isEn ? 'Net Savings' : 'Net Tabungan',
                            value: formatFullRupiah(wrapped.netSavings),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildWrappedMetricTile(
                            label: _isEn ? 'Health Score' : 'Skor Sehat',
                            value: '${health.score}/100 (${health.grade})',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.22),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: wrapped.hasData
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${_isEn ? 'Top Category' : 'Kategori Terbesar'}: ${wrapped.topCategory}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${wrapped.topCategorySharePercent.toStringAsFixed(0)}%',
                                      style: GoogleFonts.outfit(
                                        color: const Color(0xFF6EE7B7),
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  wrapped.biggestExpenseAmount > 0
                                      ? '${_isEn ? 'Biggest Expense' : 'Pengeluaran Terbesar'}: ${wrapped.biggestExpenseDescription} (${formatFullRupiah(wrapped.biggestExpenseAmount)})'
                                      : '${_isEn ? 'Active Days' : 'Hari Aktif Mencatat'}: ${wrapped.activeTrackingDays} (${wrapped.totalTransactions} tx)',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              _isEn
                                  ? 'No transactions recorded in $monthLabel yet.'
                                  : 'Belum ada transaksi tercatat di $monthLabel.',
                              style: GoogleFonts.outfit(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Share / Export Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    key: const ValueKey('wrapped_download_png_btn'),
                    onPressed: _isExportingPng ? null : () => _downloadWrappedPng(wrapped),
                    icon: const Icon(Icons.download_rounded, color: Colors.white, size: 18),
                    label: Text(
                      _isEn ? 'Download PNG' : 'Unduh Kartu PNG',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.accent,
                      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('wrapped_copy_text_btn'),
                    onPressed: () => _copyWrappedSummary(wrapped),
                    icon: Icon(Icons.copy_rounded, color: colors.accent, size: 18),
                    label: Text(
                      _isEn ? 'Copy Summary' : 'Salin Ringkasan',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: colors.accent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: colors.accent),
                      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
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

  Widget _buildWrappedMetricTile({
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.11),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              color: Colors.white70,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
