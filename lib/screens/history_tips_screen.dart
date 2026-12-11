import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';

/// Shows saved Before/After diagnostic history plus an interactive Wi-Fi optimization checklist.
class HistoryTipsScreen extends StatefulWidget {
  const HistoryTipsScreen({
    super.key,
    required this.history,
    required this.onClearHistory,
  });

  final List<DiagnosticSummary> history;
  final Future<void> Function() onClearHistory;

  @override
  State<HistoryTipsScreen> createState() => _HistoryTipsScreenState();
}

class _HistoryTipsScreenState extends State<HistoryTipsScreen> {
  final Set<int> _checkedTips = <int>{};

  static const List<(String, String)> _checklist = [
    (
      'Usar banda Wi-Fi 5 GHz o 6 GHz cerca del router',
      'Reduce drásticamente la interferencia frente a 2.4 GHz y mejora jitter y velocidad.',
    ),
    (
      'Configurar el DNS más rápido del benchmark',
      'Aplica IPv4 o DNS Privado (DoT) ganador en tu teléfono o directamente en el router.',
    ),
    (
      'Ubicar el router en una zona alta y despejada',
      'Evita paredes gruesas, microondas, espejos y muebles cerrados alrededor de las antenas.',
    ),
    (
      'Activar QoS / Smart Queue Management (SQM)',
      'Evita el bufferbloat para que descargas grandes no arruinen videollamadas ni juegos.',
    ),
    (
      'Reiniciar router/ONT y revisar firmware',
      'Un reinicio limpia tablas NAT congestionadas y el firmware reciente corrige fallos Wi-Fi.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');

    String? comparisonBanner;
    if (widget.history.length >= 2) {
      final latest = widget.history.first;
      final prev = widget.history[1];
      final scoreDelta = latest.healthScore - prev.healthScore;
      final latDelta =
          (latest.avgLatencyMs != null && prev.avgLatencyMs != null)
          ? latest.avgLatencyMs! - prev.avgLatencyMs!
          : null;
      final scoreText = scoreDelta >= 0 ? '+$scoreDelta pts' : '$scoreDelta pts';
      final latText = latDelta == null
          ? ''
          : ' • Latencia ${latDelta <= 0 ? latDelta.toStringAsFixed(1) : '+${latDelta.toStringAsFixed(1)}'} ms';
      comparisonBanner =
          'Comparativa Antes vs. Después: $scoreText$latText respecto al diagnóstico anterior.';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial y Guía'),
        actions: [
          if (widget.history.isNotEmpty)
            TextButton.icon(
              onPressed: widget.onClearHistory,
              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
              label: const Text('Limpiar'),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (comparisonBanner != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.trending_up,
                        color: Color(0xFF10B981),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          comparisonBanner,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              Text(
                'Diagnósticos guardados (${widget.history.length})',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),

              if (widget.history.isEmpty)
                Card(
                  color: scheme.surfaceContainer,
                  child: const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Aún no hay diagnósticos guardados. Ejecuta un diagnóstico completo en la pestaña Resumen para registrar una línea base y comparar mejoras.',
                    ),
                  ),
                )
              else
                ...widget.history.map((item) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: scheme.surfaceContainerHigh,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: scheme.primary.withValues(alpha: 0.2),
                        child: Text(
                          '${item.healthScore}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      title: Text(
                        '${item.gradeLabel} • ${item.connectionLabel ?? 'Red'}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Ping ${item.avgLatencyMs?.toStringAsFixed(0) ?? '—'} ms • '
                        '${item.downloadMbps != null ? '${item.downloadMbps!.toStringAsFixed(1)} Mbps • ' : ''}'
                        'DNS: ${item.bestDnsName ?? '—'}',
                      ),
                      trailing: Text(
                        dateFmt.format(item.timestamp),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 18),
              Text(
                'Checklist de optimización Wi-Fi y Router',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              ..._checklist.asMap().entries.map((entry) {
                final idx = entry.key;
                final (title, subtitle) = entry.value;
                final checked = _checkedTips.contains(idx);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: scheme.surfaceContainer,
                  child: CheckboxListTile(
                    value: checked,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _checkedTips.add(idx);
                        } else {
                          _checkedTips.remove(idx);
                        }
                      });
                    },
                    title: Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: checked
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(subtitle),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
