import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';

/// Real-time sparkline chart plotting sequential RTT samples (ms) and packet drops.
class LatencySparkline extends StatelessWidget {
  const LatencySparkline({
    super.key,
    required this.samples,
    this.height = 140,
  });

  final List<PingSample> samples;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (samples.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Ejecuta la prueba para graficar la latencia en tiempo real',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SparklinePainter(
          samples: samples,
          lineColor: const Color(0xFF38BDF8),
          errorColor: const Color(0xFFF87171),
          gridColor: scheme.outlineVariant.withValues(alpha: 0.3),
          labelColor: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.samples,
    required this.lineColor,
    required this.errorColor,
    required this.gridColor,
    required this.labelColor,
  });

  final List<PingSample> samples;
  final Color lineColor;
  final Color errorColor;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 36.0;
    const rightPad = 12.0;
    const topPad = 14.0;
    const bottomPad = 18.0;

    final chartW = size.width - leftPad - rightPad;
    final chartH = size.height - topPad - bottomPad;
    if (chartW <= 0 || chartH <= 0) return;

    final rtts = samples
        .where((s) => s.success && s.rttMs != null)
        .map((s) => s.rttMs!)
        .toList();
    final maxVal = rtts.isEmpty
        ? 100.0
        : math.max(50.0, rtts.reduce(math.max) * 1.2);

    // Horizontal guide lines (0%, 50%, 100%)
    final gridPaint = Paint()
      ..strokeWidth = 1
      ..color = gridColor;
    for (final frac in [0.0, 0.5, 1.0]) {
      final y = topPad + chartH * (1 - frac);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartW, y),
        gridPaint,
      );
      final msLabel = '${(maxVal * frac).round()}';
      final tp = TextPainter(
        text: TextSpan(
          text: msLabel,
          style: TextStyle(color: labelColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 6, y - tp.height / 2));
    }

    final count = math.max(samples.length, 2);
    final stepX = chartW / math.max(1, count - 1);

    final linePath = Path();
    final areaPath = Path();
    var hasStarted = false;
    Offset? firstPt;
    Offset? lastPt;

    for (var i = 0; i < samples.length; i++) {
      final sample = samples[i];
      final x = leftPad + i * stepX;

      if (!sample.success || sample.rttMs == null) {
        // Draw packet loss marker near bottom
        final dropY = topPad + chartH - 6;
        canvas.drawCircle(
          Offset(x, dropY),
          4.5,
          Paint()..color = errorColor,
        );
        continue;
      }

      final normY = (sample.rttMs! / maxVal).clamp(0.0, 1.0);
      final y = topPad + chartH * (1 - normY);
      final pt = Offset(x, y);

      if (!hasStarted) {
        linePath.moveTo(pt.dx, pt.dy);
        areaPath.moveTo(pt.dx, topPad + chartH);
        areaPath.lineTo(pt.dx, pt.dy);
        firstPt = pt;
        hasStarted = true;
      } else {
        linePath.lineTo(pt.dx, pt.dy);
        areaPath.lineTo(pt.dx, pt.dy);
      }
      lastPt = pt;
    }

    if (hasStarted && firstPt != null && lastPt != null) {
      areaPath.lineTo(lastPt.dx, topPad + chartH);
      areaPath.close();

      canvas.drawPath(
        areaPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lineColor.withValues(alpha: 0.30),
              lineColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH)),
      );

      canvas.drawPath(
        linePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = lineColor,
      );

      // Draw data points
      for (var i = 0; i < samples.length; i++) {
        final s = samples[i];
        if (!s.success || s.rttMs == null) continue;
        final x = leftPad + i * stepX;
        final y = topPad + chartH * (1 - (s.rttMs! / maxVal).clamp(0.0, 1.0));
        canvas.drawCircle(Offset(x, y), 3.6, Paint()..color = lineColor);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.samples != samples;
  }
}
