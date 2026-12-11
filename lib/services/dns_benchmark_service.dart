import 'dart:math' as math;

import '../models/network_models.dart';
import 'probe/network_probe.dart';

/// Benchmarks major public DNS servers and ranks them by average response latency.
class DnsBenchmarkService {
  DnsBenchmarkService({ProbeRttFn? probeFn})
    : _probeFn = probeFn ?? _defaultProbe;

  final ProbeRttFn _probeFn;

  static Future<double?> _defaultProbe({
    required String host,
    required int port,
    required String fallbackHttpUrl,
    required Duration timeout,
  }) {
    return defaultMeasureProbeRtt(
      host: host,
      port: port,
      fallbackHttpUrl: fallbackHttpUrl,
      timeout: timeout,
    );
  }

  Future<List<DnsBenchmarkResult>> runBenchmark({
    List<DnsServerSpec> servers = DnsServerSpec.catalog,
    int probesPerServer = 3,
    Duration timeout = const Duration(seconds: 3),
    void Function(List<DnsBenchmarkResult> partialResults, String activeName)?
    onProgress,
  }) async {
    final results = <DnsBenchmarkResult>[];

    for (final spec in servers) {
      onProgress?.call(List<DnsBenchmarkResult>.unmodifiable(results), spec.name);
      final rtts = <double>[];

      for (var i = 0; i < probesPerServer; i++) {
        final ms = await _probeFn(
          host: spec.primaryIpv4,
          port: 443,
          fallbackHttpUrl: spec.dohProbeUrl,
          timeout: timeout,
        );
        if (ms != null) {
          rtts.add(ms);
        }
      }

      final result = rtts.isEmpty
          ? DnsBenchmarkResult(
              spec: spec,
              reachable: false,
              resolvedCount: 0,
              totalProbes: probesPerServer,
            )
          : DnsBenchmarkResult(
              spec: spec,
              reachable: true,
              resolvedCount: rtts.length,
              totalProbes: probesPerServer,
              avgMs: rtts.reduce((a, b) => a + b) / rtts.length,
              minMs: rtts.reduce(math.min),
              maxMs: rtts.reduce(math.max),
            );

      results.add(result);
      final sorted = _sortResults(results);
      onProgress?.call(sorted, spec.name);
    }

    return _sortResults(results);
  }

  List<DnsBenchmarkResult> _sortResults(List<DnsBenchmarkResult> input) {
    final copy = List<DnsBenchmarkResult>.from(input);
    copy.sort((a, b) {
      if (a.reachable != b.reachable) return a.reachable ? -1 : 1;
      if (!a.reachable) return 0;
      return (a.avgMs ?? 99999).compareTo(b.avgMs ?? 99999);
    });
    return copy;
  }
}
