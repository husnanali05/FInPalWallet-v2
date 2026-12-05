import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
class LaporanLineChartPainter extends CustomPainter {
  final List<double> weeklyValues;
  final NectarTheme colors;
  final bool isExpense;
  final List<String> xLabels;

  LaporanLineChartPainter({
    required this.weeklyValues,
    required this.colors,
    required this.isExpense,
    required this.xLabels,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const marginX = 42.0;
    const marginY = 16.0;
    final w = size.width - marginX - 10;
    final h = size.height - marginY - 20;

    final maxVal = weeklyValues.reduce(math.max);
    final scaleMax = maxVal == 0 ? 100000.0 : maxVal * 1.15;

    // Draw horizontal grid lines and Y labels
    final gridPaint = Paint()
      ..color = colors.border.withValues(alpha: 0.15)
      ..strokeWidth = 1.0;

    final linePaint = Paint()
      ..color = isExpense ? colors.red : colors.green;

    final textStyle = GoogleFonts.outfit(
      color: colors.textMuted,
      fontSize: 9,
    );

    // 4 vertical divisions (5 lines)
    for (var i = 0; i <= 4; i++) {
      final y = marginY + i * h / 4;
      canvas.drawLine(
        Offset(marginX, y),
        Offset(size.width - 10, y),
        gridPaint,
      );

      // Y value label
      final val = scaleMax - i * scaleMax / 4;
      final label = formatRupiah(val);
      final tp = TextPainter(
        text: TextSpan(text: label, style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(marginX - tp.width - 8, y - tp.height / 2));
    }

    // X axis labels
    final points = <Offset>[];
    for (var i = 0; i < 5; i++) {
      final x = marginX + i * w / 4;
      final tp = TextPainter(
        text: TextSpan(text: xLabels[i], style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, marginY + h + 6));

      final y = marginY + h - (weeklyValues[i] / scaleMax) * h;
      points.add(Offset(x, y));
    }

    // Draw lines and areas
    if (points.isNotEmpty) {
      // Shaded area & stroke line using smooth bezier curves
      final strokePath = Path()..moveTo(points[0].dx, points[0].dy);
      final areaPath = Path()..moveTo(points[0].dx, marginY + h);
      areaPath.lineTo(points[0].dx, points[0].dy);

      for (var i = 1; i < points.length; i++) {
        final pPrev = points[i - 1];
        final pCurr = points[i];
        final cp1 = Offset(pPrev.dx + (pCurr.dx - pPrev.dx) / 2, pPrev.dy);
        final cp2 = Offset(pPrev.dx + (pCurr.dx - pPrev.dx) / 2, pCurr.dy);

        strokePath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, pCurr.dx, pCurr.dy);
        areaPath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, pCurr.dx, pCurr.dy);
      }

      areaPath.lineTo(points.last.dx, marginY + h);
      areaPath.close();

      final areaPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            linePaint.color.withValues(alpha: 0.18),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTRB(marginX, marginY, size.width, marginY + h));
      canvas.drawPath(areaPath, areaPaint);

      // Stroke line
      final strokePaint = Paint()
        ..color = linePaint.color
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(strokePath, strokePaint);

      // Circles on points
      for (var i = 0; i < points.length; i++) {
        final dotPaint = Paint()..color = linePaint.color;
        final bgDotPaint = Paint()..color = colors.card;
        canvas.drawCircle(points[i], 5.5, dotPaint);
        canvas.drawCircle(points[i], 2.5, bgDotPaint);
      }

      // Draw value labels above each dot
      for (var i = 0; i < points.length; i++) {
        final val = weeklyValues[i];
        if (val > 0) {
          final label = formatRupiah(val);
          final labelPainter = TextPainter(
            text: TextSpan(
              text: label,
              style: GoogleFonts.outfit(
                color: isExpense ? colors.red : colors.green,
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();

          final rectWidth = labelPainter.width + 8;
          final rectHeight = labelPainter.height + 4;
          final rectOffset = Offset(points[i].dx - rectWidth / 2, points[i].dy - rectHeight - 8);

          final bgPaint = Paint()
            ..color = colors.card.withValues(alpha: 0.9)
            ..style = PaintingStyle.fill;
          final borderPaint = Paint()
            ..color = (isExpense ? colors.red : colors.green).withValues(alpha: 0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8;

          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(rectOffset.dx, rectOffset.dy, rectWidth, rectHeight),
              const Radius.circular(5),
            ),
            bgPaint,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(rectOffset.dx, rectOffset.dy, rectWidth, rectHeight),
              const Radius.circular(5),
            ),
            borderPaint,
          );

          labelPainter.paint(
            canvas,
            Offset(rectOffset.dx + 4, rectOffset.dy + 2),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class DonutChartPainter extends CustomPainter {
  final Map<String, double> data;
  final double total;
  final NectarTheme colors;

  DonutChartPainter({
    required this.data,
    required this.total,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final categoryColors = {
      'Food': colors.yellow,
      'Fashion': colors.pink,
      'Entertainment': colors.purple,
      'Transport': colors.cyan,
      'Tech': colors.green,
      'Shopping': colors.orange,
      'Others': colors.textMuted,
    };

    double startAngle = -math.pi / 2;
    for (var entry in data.entries.where((e) => e.value > 0)) {
      final sweepAngle = (entry.value / total) * 2 * math.pi;
      final color =
          categoryColors[entry.key] ?? colors.textMuted;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      canvas.drawArc(rect, startAngle, sweepAngle, true, paint);
      startAngle += sweepAngle;
    }

    // Inner circle for donut effect
    final innerPaint = Paint()
      ..color = colors.elevatedCard
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.62, innerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class SpendingTrendPainter extends CustomPainter {
  final List<double> dailySpends;
  final double dailyLimit;
  final List<String> dayLabels;
  final NectarTheme colors;

  SpendingTrendPainter({
    required this.dailySpends,
    required this.dailyLimit,
    required this.dayLabels,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const marginX = 36.0;
    const marginY = 16.0;
    final w = size.width - marginX;
    final h = size.height - marginY;

    final gridPaint = Paint()
      ..color = colors.border.withValues(alpha: 0.15)
      ..strokeWidth = 1.0;
    for (var i = 0; i <= 4; i++) {
      final y = marginY + i * (h - marginY) / 4;
      canvas.drawLine(
          Offset(marginX, y), Offset(size.width, y), gridPaint);
    }

    for (var i = 0; i < dayLabels.length; i++) {
      final x = marginX + i * (w - marginX) / 4;
      final tp = TextPainter(
        text: TextSpan(
            text: dayLabels[i],
            style: TextStyle(
                color: colors.textMuted, fontSize: 8)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas,
          Offset(x - tp.width / 2, h + 4));
    }

    final maxSpend = dailySpends.isEmpty
        ? dailyLimit
        : dailySpends.reduce(math.max);
    final maxVal =
        math.max(dailyLimit * 1.2, maxSpend * 1.1);

    final limitY =
        h - (dailyLimit / maxVal) * (h - marginY);
    final limitPaint = Paint()
      ..color = colors.red.withValues(alpha: 0.5)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    double curX = marginX;
    while (curX < size.width) {
      canvas.drawLine(Offset(curX, limitY),
          Offset(curX + 4, limitY), limitPaint);
      curX += 8;
    }

    final points = <Offset>[];
    for (var i = 0; i < dailySpends.length; i++) {
      final x = marginX + i * (w - marginX) / 4;
      final y =
          h - (dailySpends[i] / maxVal) * (h - marginY);
      points.add(Offset(x, y));
    }

    if (points.isNotEmpty) {
      final areaPath = Path()
        ..moveTo(points[0].dx, h);
      for (var p in points) {
        areaPath.lineTo(p.dx, p.dy);
      }
      areaPath.lineTo(points.last.dx, h);
      areaPath.close();

      final areaPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.accent.withValues(alpha: 0.2),
            Colors.transparent
          ],
        ).createShader(
            Rect.fromLTRB(marginX, marginY, size.width, h));
      canvas.drawPath(areaPath, areaPaint);

      final linePaint = Paint()
        ..color = colors.accent
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final linePath = Path()
        ..moveTo(points[0].dx, points[0].dy);
      for (var i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(linePath, linePaint);

      for (var i = 0; i < points.length; i++) {
        final isOver = dailySpends[i] > dailyLimit;
        final dotPaint = Paint()
          ..color = isOver ? colors.red : colors.green;
        canvas.drawCircle(points[i], 4.0, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class SavingsTrajectoryPainter extends CustomPainter {
  final double currentSavings;
  final double savingsTarget;
  final NectarTheme colors;

  SavingsTrajectoryPainter({
    required this.currentSavings,
    required this.savingsTarget,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const marginX = 36.0;
    const marginY = 16.0;
    final w = size.width - marginX;
    final h = size.height - marginY;

    final gridPaint = Paint()
      ..color = colors.border.withValues(alpha: 0.1)
      ..strokeWidth = 1.0;
    for (var i = 0; i <= 4; i++) {
      final y = marginY + i * (h - marginY) / 4;
      canvas.drawLine(
          Offset(marginX, y), Offset(size.width, y), gridPaint);
    }

    final maxVal =
        math.max(savingsTarget, currentSavings * 1.2);
    final targetY =
        h - (savingsTarget / maxVal) * (h - marginY);
    final targetPaint = Paint()
      ..color = colors.red.withValues(alpha: 0.4)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    double curX = marginX;
    while (curX < size.width) {
      canvas.drawLine(Offset(curX, targetY),
          Offset(curX + 4, targetY), targetPaint);
      curX += 8;
    }

    final factors = [0.42, 0.52, 0.64, 0.76, 0.88, 1.00];
    final points = <Offset>[];
    for (var i = 0; i < factors.length; i++) {
      final val = currentSavings * factors[i];
      final x = marginX + i * (w - marginX) / 5;
      final y =
          h - (val / maxVal) * (h - marginY);
      points.add(Offset(x, y));
    }

    final areaPath = Path()
      ..moveTo(points[0].dx, h);
    for (var p in points) {
      areaPath.lineTo(p.dx, p.dy);
    }
    areaPath.lineTo(points.last.dx, h);
    areaPath.close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          colors.accent.withValues(alpha: 0.25),
          Colors.transparent
        ],
      ).createShader(
          Rect.fromLTRB(marginX, marginY, size.width, h));
    canvas.drawPath(areaPath, areaPaint);

    final linePaint = Paint()
      ..color = colors.accent
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final linePath = Path()
      ..moveTo(points[0].dx, points[0].dy);
    for (var i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(linePath, linePaint);

    final dotPaint = Paint()..color = colors.green;
    canvas.drawCircle(points.last, 4.0, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// Donut Chart segment painter kustom
class LaporanDonutChartPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;

  LaporanDonutChartPainter({required this.values, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final double total = values.fold(0.0, (sum, val) => sum + val);
    if (total == 0) {
      final paint = Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22;
      canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width / 2 - 12, paint);
      return;
    }

    final double center = size.width / 2;
    final double radius = size.width / 2 - 12;
    final Rect rect = Rect.fromCircle(center: Offset(center, center), radius: radius);

    double startAngle = -math.pi / 2;

    for (int i = 0; i < values.length; i++) {
      if (values[i] == 0) continue;
      final double sweepAngle = (values[i] / total) * 2 * math.pi;
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant LaporanDonutChartPainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.colors != colors;
  }
}
