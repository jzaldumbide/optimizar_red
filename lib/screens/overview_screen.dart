import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';
import '../widgets/health_score_ring.dart';

/// Main diagnostic overview: Health Score ring, 1-tap full scan, network details,
/// real-world activity suitability, and prioritized optimization recommendations.
class OverviewScreen extends StatelessWidget {
  const OverviewScreen({
    super.key,
    required this.snapshot,
    required this.summary,
    required this.isScanning,
    required this.scanStage,
    required this.onRunFullDiagnostic,
    required this.onRefreshNetworkInfo,
    required this.onOpenDnsTab,
  });

  final NetworkSnapshot? snapshot;
  final DiagnosticSummary? summary;
  final bool isScanning;
  final String scanStage;
  final VoidCallback onRunFullDiagnostic;
  final VoidCallback onRefreshNetworkInfo;
  final VoidCallback onOpenDnsTab;

  Color _severityColor(RecommendationSeverity severity) => switch (severity) {
    RecommendationSeverity.optimal => const Color(0xFF10B981),
    RecommendationSeverity.tip => const Color(0xFF38BDF8),
    RecommendationSeverity.warning => const Color(0xFFF59E0B),
    RecommendationSeverity.critical => const Color(0xFFEF4444),
  };

  IconData _severityIcon(RecommendationSeverity severity) => switch (severity) {
    RecommendationSeverity.optimal => Icons.verified_outlined,
    RecommendationSeverity.tip => Icons.lightbulb_outline,
    RecommendationSeverity.warning => Icons.warning_amber_rounded,
    RecommendationSeverity.critical => Icons.error_outline,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Optimizar Red'),
        actions: [
          IconButton(
            tooltip: 'Actualizar info de red',
            onPressed: isScanning ? null : onRefreshNetworkInfo,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Hero Health Score Card
              Card(
                color: scheme.surfaceContainerHigh,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: scheme.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      HealthScoreRing(
                        score: summary?.healthScore ?? 0,
                        gradeLabel: summary?.gradeLabel ?? 'Sin diagnóstico',
                      ),
                      const SizedBox(height: 14),
                      Text(
                        summary == null
                            ? 'Analiza tu conexión en un clic'
                            : 'Salud general de tu red',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isScanning
                            ? scanStage
                            : (summary == null
                                  ? 'Mediremos latencia, jitter, pérdida de paquetes, velocidad y el mejor DNS para tu red.'
                                  : 'Latencia ${summary!.avgLatencyMs?.toStringAsFixed(0) ?? '—'} ms • Jitter ${summary!.jitterMs?.toStringAsFixed(1) ?? '—'} ms • ${summary!.downloadMbps != null ? '${summary!.downloadMbps!.toStringAsFixed(1)} Mbps' : 'DNS ${summary!.bestDnsName ?? '—'}'}'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: isScanning ? null : onRunFullDiagnostic,
                        icon: isScanning
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.speed),
                        label: Text(
                          isScanning
                              ? 'Analizando red...'
                              : 'Ejecutar diagnóstico completo',
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Active Network Info Card
              Card(
                color: scheme.surfaceContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            snapshot?.isWifi == true
                                ? Icons.wifi
                                : Icons.router_outlined,
                            color: scheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Estado de conexión actual',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _InfoChip(
                            label: 'Tipo',
                            value: snapshot?.connectionLabel ?? 'Detectando...',
                          ),
                          if (snapshot?.wifiName != null &&
                              snapshot!.wifiName!.isNotEmpty)
                            _InfoChip(
                              label: 'Wi-Fi',
                              value: snapshot!.wifiName!,
                            ),
                          if (snapshot?.localIp != null)
                            _InfoChip(
                              label: 'IP Local',
                              value: snapshot!.localIp!,
                            ),
                          if (snapshot?.gatewayIp != null)
                            _InfoChip(
                              label: 'Gateway',
                              value: snapshot!.gatewayIp!,
                            ),
                          if (snapshot?.publicIp != null)
                            _InfoChip(
                              label: 'IP Pública',
                              value: snapshot!.publicIp!,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              if (summary != null && summary!.suitability.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Aptitud para actividades en tiempo real',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.75,
                  ),
                  itemCount: summary!.suitability.length,
                  itemBuilder: (context, index) {
                    final item = summary!.suitability[index];
                    final badgeColor = item.isGood
                        ? const Color(0xFF10B981)
                        : const Color(0xFFF59E0B);
                    return Card(
                      color: scheme.surfaceContainerHigh,
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.activity,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeColor.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    item.rating,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: badgeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.detail,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],

              if (summary != null && summary!.recommendations.isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Plan de optimización recomendado',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onOpenDnsTab,
                      icon: const Icon(Icons.dns_outlined, size: 16),
                      label: const Text('Ver DNS'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ...summary!.recommendations.map((rec) {
                  final color = _severityColor(rec.severity);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    color: scheme.surfaceContainerHigh,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: color.withValues(alpha: 0.4)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _severityIcon(rec.severity),
                                size: 20,
                                color: color,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  rec.title,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  rec.category,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            rec.description,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest.withValues(
                                alpha: 0.65,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Acción: ${rec.actionHint}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.value});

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
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodySmall,
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
