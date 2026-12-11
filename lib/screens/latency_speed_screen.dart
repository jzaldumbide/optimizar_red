import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';
import '../services/latency_service.dart';
import '../widgets/latency_sparkline.dart';
import '../widgets/speed_gauge.dart';

/// Real-time Latency, Jitter, Packet Loss, and Download Speed (Mbps) lab screen.
class LatencySpeedScreen extends StatelessWidget {
  const LatencySpeedScreen({
    super.key,
    required this.selectedTarget,
    required this.onSelectTarget,
    required this.liveSamples,
    required this.latencyReport,
    required this.isTestingLatency,
    required this.onRunLatencyTest,
    required this.speedResult,
    required this.liveMbps,
    required this.speedProgress,
    required this.isTestingSpeed,
    required this.onRunSpeedTest,
  });

  final LatencyTarget selectedTarget;
  final ValueChanged<LatencyTarget> onSelectTarget;
  final List<PingSample> liveSamples;
  final LatencyReport? latencyReport;
  final bool isTestingLatency;
  final VoidCallback onRunLatencyTest;

  final SpeedTestResult? speedResult;
  final double liveMbps;
  final double speedProgress;
  final bool isTestingSpeed;
  final VoidCallback onRunSpeedTest;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final displayMbps = isTestingSpeed
        ? liveMbps
        : (speedResult?.downloadMbps ?? 0.0);

    return Scaffold(
      appBar: AppBar(title: const Text('Latencia y Velocidad')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Speedometer Card
              Card(
                color: scheme.surfaceContainerHigh,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      SpeedGauge(
                        mbps: displayMbps,
                        isRunning: isTestingSpeed,
                      ),
                      if (isTestingSpeed) ...[
                        const SizedBox(height: 10),
                        LinearProgressIndicator(value: speedProgress),
                      ],
                      const SizedBox(height: 12),
                      if (speedResult != null)
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            _StatBadge(
                              label: 'Pico',
                              value:
                                  '${speedResult!.peakMbps.toStringAsFixed(1)} Mbps',
                            ),
                            _StatBadge(
                              label: 'Transferido',
                              value:
                                  '${(speedResult!.bytesTransferred / (1024 * 1024)).toStringAsFixed(1)} MB',
                            ),
                            if (speedResult!.loadedLatencyMs != null)
                              _StatBadge(
                                label: 'Ping bajo carga',
                                value:
                                    '${speedResult!.loadedLatencyMs!.toStringAsFixed(0)} ms',
                              ),
                          ],
                        ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: isTestingSpeed ? null : onRunSpeedTest,
                        icon: isTestingSpeed
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.download_outlined),
                        label: Text(
                          isTestingSpeed
                              ? 'Midiendo descarga...'
                              : 'Probar velocidad de descarga',
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Latency / Jitter / Packet Loss Card
              Card(
                color: scheme.surfaceContainerHigh,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.show_chart,
                            size: 20,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Latencia, Jitter y Pérdida (10 sondas)',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (latencyReport != null)
                            Chip(
                              label: Text(latencyReport!.qualityLabel),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: LatencyTarget.presets.map((t) {
                          return ChoiceChip(
                            label: Text(t.label),
                            selected: t.host == selectedTarget.host,
                            onSelected: isTestingLatency
                                ? null
                                : (_) => onSelectTarget(t),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      LatencySparkline(samples: liveSamples),
                      const SizedBox(height: 12),
                      if (latencyReport != null)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _MetricColumn(
                              label: 'Promedio',
                              value: latencyReport!.avgMs != null
                                  ? '${latencyReport!.avgMs!.toStringAsFixed(1)} ms'
                                  : '—',
                            ),
                            _MetricColumn(
                              label: 'Mín / Máx',
                              value: latencyReport!.minMs != null
                                  ? '${latencyReport!.minMs!.toStringAsFixed(0)}/${latencyReport!.maxMs!.toStringAsFixed(0)}'
                                  : '—',
                            ),
                            _MetricColumn(
                              label: 'Jitter',
                              value: latencyReport!.jitterMs != null
                                  ? '${latencyReport!.jitterMs!.toStringAsFixed(1)} ms'
                                  : '—',
                            ),
                            _MetricColumn(
                              label: 'Pérdida',
                              value:
                                  '${latencyReport!.packetLossPct.toStringAsFixed(0)}%',
                            ),
                          ],
                        ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: isTestingLatency ? null : onRunLatencyTest,
                        icon: isTestingLatency
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.radar),
                        label: Text(
                          isTestingLatency
                              ? 'Enviando sondas...'
                              : 'Medir Latencia y Jitter',
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $value',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
