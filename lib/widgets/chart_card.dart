/// Komponen kartu grafik garis/area 5 bulan terakhir beserta legenda dinamis.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/report_store.dart';
import 'panel_card.dart';

class ChartCard extends StatelessWidget {
  final VoidCallback onTap;
  final String title;
  final FiveMonthChartData? data;

  const ChartCard({
    super.key,
    required this.onTap,
    this.title = 'Chart Obat Keluar Dalam 5 Bulan Terakhir',
    this.data,
  });

  @override
  Widget build(BuildContext context) {
    final chartData =
        data ?? ReportStore.instance.getChartData('apotek_pemakaian_obat');
    return PanelCard(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
        child: Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 149,
              child: CustomPaint(
                size: Size.infinite,
                painter: ChartPainter(data: chartData),
              ),
            ),
            const SizedBox(height: 6),
            ChartLegend(series: chartData.series),
          ],
        ),
      ),
    );
  }
}

class ChartPainter extends CustomPainter {
  final FiveMonthChartData data;

  const ChartPainter({required this.data});

  static const colors = [
    Color(0xff6968ff),
    Color(0xff41bfaa),
    Color(0xffff7d79),
    Color(0xff29b9dc),
    Color(0xffffa13d),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTWH(34, 6, size.width - 44, size.height - 28);
    final line = Paint()
      ..color = const Color(0xffd5d5d5)
      ..strokeWidth = 1;

    double maxVal = 100;
    for (final s in data.series) {
      for (final v in s.values) {
        if (v > maxVal) maxVal = v;
      }
    }
    // Bulatkan ke kelipatan 20 atau 50 terdekat agar sumbu Y rapi
    final step = maxVal <= 100 ? 20.0 : (maxVal / 5).ceilToDouble();
    final yMax = step * 5;

    final monthCount = math.max(2, data.monthLabels.length);
    for (var i = 0; i <= 5; i++) {
      final y = plot.top + plot.height * i / 5;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), line);

      final labelVal = (yMax - step * i).round();
      final value = TextPainter(
        text: TextSpan(
          text: '$labelVal',
          style: const TextStyle(fontSize: 9, color: Color(0xff555555)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      value.paint(canvas, Offset(2, y - 5));
    }

    for (var i = 0; i < monthCount; i++) {
      final x = plot.left + plot.width * i / (monthCount - 1);
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), line);
    }

    for (var sIdx = 0; sIdx < data.series.length; sIdx++) {
      final series = data.series[sIdx];
      final color = colors[sIdx % colors.length];
      final pts = <Offset>[];
      for (var i = 0; i < series.values.length && i < monthCount; i++) {
        final x = plot.left + plot.width * i / (monthCount - 1);
        final norm = (series.values[i] / yMax).clamp(0.0, 1.0);
        final y = plot.bottom - plot.height * norm;
        pts.add(Offset(x, y));
      }
      if (pts.isEmpty) continue;

      final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
      final areaPath = Path()..moveTo(pts.first.dx, plot.bottom);
      for (final p in pts) {
        linePath.lineTo(p.dx, p.dy);
        areaPath.lineTo(p.dx, p.dy);
      }
      areaPath
        ..lineTo(pts.last.dx, plot.bottom)
        ..close();

      canvas.drawPath(
        areaPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.20),
              color.withValues(alpha: 0.02),
            ],
          ).createShader(plot),
      );
      canvas.drawPath(
        linePath,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      for (final p in pts) {
        canvas.drawCircle(p, 3.2, Paint()..color = Colors.white);
        canvas.drawCircle(
          p,
          3.2,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }

    for (var i = 0; i < data.monthLabels.length; i++) {
      final month = TextPainter(
        text: TextSpan(
          text: data.monthLabels[i],
          style: const TextStyle(fontSize: 9, color: Color(0xff555555)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = plot.left + plot.width * i / (monthCount - 1);
      month.paint(canvas, Offset(x - month.width / 2, plot.bottom + 5));
    }
  }

  @override
  bool shouldRepaint(covariant ChartPainter oldDelegate) =>
      oldDelegate.data != data;
}

class ChartLegend extends StatelessWidget {
  final List<ChartSeriesPoint> series;

  const ChartLegend({super.key, required this.series});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 4,
      children: List.generate(series.length, (i) {
        final color = ChartPainter.colors[i % ChartPainter.colors.length];
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 2,
              color: color,
            ),
            const SizedBox(width: 4),
            Text(
              series[i].label,
              style: const TextStyle(fontSize: 8.5, color: Color(0xff444444)),
            ),
          ],
        );
      }),
    );
  }
}
