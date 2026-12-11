import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Semi-circular animated download throughput speedometer gauge (Mbps).
class SpeedGauge extends StatelessWidget {
  const SpeedGauge({
    super.key,
    required this.mbps,
    required this.isRunning,
    this.maxScaleMbps = 200.0,
  });

  final double mbps;
  final bool isRunning;
  final double maxScaleMbps;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final norm = (mbps / maxScaleMbps).clamp(0.0, 1.0);
    final accent = mbps >= 50
        ? const Color(0xFF10B981)
        : (mbps >= 15 ? const Color(0xFF38BDF8) : const Color(0xFFF59E0B));

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: norm),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          width: 220,
          height: 132,
          child: CustomPaint(
            painter: _GaugePainter(
              progress: value,
              accentColor: accent,
              trackColor: scheme.surfaceContainerHighest,
            ),
            child: Align(
              alignment: const Alignment(0, 0.72),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    mbps > 0 ? mbps.toStringAsFixed(1) : '0.0',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: mbps > 0 ? accent : scheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    isRunning ? 'Mbps (midiendo...)' : 'Mbps descarga',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
  });

  final double progress;
  final Color accentColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 14);
    final radius = math.min(size.width / 2 - 14, size.height - 24);
    const stroke = 14.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke
        ..color = trackColor,
    );

    if (progress > 0) {
      canvas.drawArc(
        rect,
        math.pi,
        math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke
          ..color = accentColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor;
  }
}
