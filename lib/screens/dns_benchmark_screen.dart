import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';

/// DNS Benchmark screen racing 6 public DNS servers, highlighting the fastest
/// with 1-tap copy for IPv4 & Private DNS (DoT) and setup instructions.
class DnsBenchmarkScreen extends StatelessWidget {
  const DnsBenchmarkScreen({
    super.key,
    required this.results,
    required this.isRunning,
    required this.activeServerName,
    required this.onRunBenchmark,
  });

  final List<DnsBenchmarkResult> results;
  final bool isRunning;
  final String? activeServerName;
  final VoidCallback onRunBenchmark;

  void _copy(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copiado: $value'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSetupGuide(BuildContext context, DnsServerSpec spec) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Cómo configurar ${spec.name}',
                    style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _GuideBlock(
                    title: 'Android (DNS Privado recomendado)',
                    steps:
                        '1. Ajustes → Red e Internet → DNS privado.\n'
                        '2. Selecciona "Nombre de host del proveedor de DNS privado".\n'
                        '3. Pega: ${spec.privateDnsHost}\n'
                        '4. Guarda (cifra todas tus consultas DNS por DoT).',
                  ),
                  _GuideBlock(
                    title: 'iOS / iPadOS (Wi-Fi)',
                    steps:
                        '1. Ajustes → Wi-Fi → toca la "i" de tu red.\n'
                        '2. Baja a "Configurar DNS" → selecciona Manual.\n'
                        '3. Agrega ${spec.primaryIpv4} y ${spec.secondaryIpv4}.\n'
                        '4. Guarda los cambios.',
                  ),
                  _GuideBlock(
                    title: 'Router (aplica a toda la casa)',
                    steps:
                        '1. Ingresa al panel de tu router (ej. 192.168.1.1).\n'
                        '2. En DHCP / WAN DNS, establece:\n'
                        '   • DNS Primario: ${spec.primaryIpv4}\n'
                        '   • DNS Secundario: ${spec.secondaryIpv4}\n'
                        '3. Guarda y reconecta Wi-Fi.',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final winner = results.where((r) => r.reachable).firstOrNull;
    final maxMs = results
        .where((r) => r.reachable && r.avgMs != null)
        .map((r) => r.avgMs!)
        .fold<double>(60.0, math.max);

    return Scaffold(
      appBar: AppBar(title: const Text('Benchmark DNS')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FilledButton.icon(
                onPressed: isRunning ? null : onRunBenchmark,
                icon: isRunning
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.dns_outlined),
                label: Text(
                  isRunning
                      ? 'Probando ${activeServerName ?? 'servidores DNS'}...'
                      : 'Ejecutar Benchmark de 6 servidores DNS',
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
              const SizedBox(height: 16),

              if (winner != null) ...[
                Card(
                  color: scheme.surfaceContainerHigh,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(
                      color: Color(0xFF10B981),
                      width: 1.5,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.emoji_events,
                              color: Color(0xFFFBBF24),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Más rápido en tu red: ${winner.spec.name}',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                            Text(
                              '${winner.avgMs!.toStringAsFixed(1)} ms',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: const Color(0xFF10B981),
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          winner.spec.tagline,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _copy(
                                context,
                                'DNS IPv4',
                                '${winner.spec.primaryIpv4}, ${winner.spec.secondaryIpv4}',
                              ),
                              icon: const Icon(Icons.copy, size: 15),
                              label: Text(
                                '${winner.spec.primaryIpv4} / ${winner.spec.secondaryIpv4}',
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _copy(
                                context,
                                'DNS Privado (DoT)',
                                winner.spec.privateDnsHost,
                              ),
                              icon: const Icon(Icons.lock_outline, size: 15),
                              label: Text(winner.spec.privateDnsHost),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: () =>
                                  _showSetupGuide(context, winner.spec),
                              icon: const Icon(Icons.help_outline, size: 16),
                              label: const Text('Cómo aplicarlo'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (results.isEmpty)
                ...DnsServerSpec.catalog.map(
                  (spec) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    color: scheme.surfaceContainer,
                    child: ListTile(
                      leading: const Icon(Icons.dns_outlined),
                      title: Text(
                        spec.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${spec.primaryIpv4} • ${spec.tagline}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Guía de configuración',
                        onPressed: () => _showSetupGuide(context, spec),
                        icon: const Icon(Icons.info_outline),
                      ),
                    ),
                  ),
                )
              else
                ...results.asMap().entries.map((entry) {
                  final rank = entry.key + 1;
                  final res = entry.value;
                  final ratio = (res.reachable && res.avgMs != null)
                      ? (res.avgMs! / maxMs).clamp(0.08, 1.0)
                      : 0.0;
                  final barColor = rank == 1
                      ? const Color(0xFF10B981)
                      : (rank <= 3
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFFF59E0B));

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    color: scheme.surfaceContainerHigh,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _showSetupGuide(context, res.spec),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 13,
                                  backgroundColor: barColor.withValues(
                                    alpha: 0.2,
                                  ),
                                  child: Text(
                                    '#$rank',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: barColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        res.spec.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${res.spec.primaryIpv4} • ${res.spec.privateDnsHost}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  res.reachable && res.avgMs != null
                                      ? '${res.avgMs!.toStringAsFixed(1)} ms'
                                      : 'Sin respuesta',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: res.reachable
                                        ? barColor
                                        : scheme.error,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (res.reachable) ...[
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 7,
                                  color: barColor,
                                  backgroundColor:
                                      scheme.surfaceContainerHighest,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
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

class _GuideBlock extends StatelessWidget {
  const _GuideBlock({required this.title, required this.steps});

  final String title;
  final String steps;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          SelectableText(
            steps,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}
