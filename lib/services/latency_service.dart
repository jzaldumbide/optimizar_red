import 'dart:math' as math;

import '../models/network_models.dart';
import 'probe/network_probe.dart';

class LatencyTarget {
  const LatencyTarget({
    required this.label,
    required this.host,
    required this.port,
    required this.fallbackHttpUrl,
  });

  final String label;
  final String host;
  final int port;
  final String fallbackHttpUrl;

  static const List<LatencyTarget> presets = [
    LatencyTarget(
      label: 'Cloudflare (1.1.1.1)',
      host: '1.1.1.1',
      port: 443,
      fallbackHttpUrl: 'https://cloudflare-dns.com/dns-query?name=cloudflare.com&type=A',
    ),
    LatencyTarget(
      label: 'Google DNS (8.8.8.8)',
      host: '8.8.8.8',
      port: 443,
      fallbackHttpUrl: 'https://dns.google/resolve?name=google.com&type=A',
    ),
    LatencyTarget(
      label: 'Quad9 (9.9.9.9)',
      host: '9.9.9.9',
      port: 443,
      fallbackHttpUrl: 'https://dns.quad9.net:5053/dns-query?name=quad9.net&type=A',
    ),
  ];
}

/// Measures sequential round-trip latency, jitter, and packet loss percentage.
class LatencyService {
  LatencyService({ProbeRttFn? probeFn})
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

  Future<LatencyReport> runLatencyTest({
    required LatencyTarget target,
    int sampleCount = 10,
    Duration interval = const Duration(milliseconds: 140),
    Duration timeout = const Duration(seconds: 3),
    void Function(PingSample sample, List<PingSample> soFar)? onSample,
  }) async {
    final samples = <PingSample>[];

    for (var i = 0; i < sampleCount; i++) {
      final rtt = await _probeFn(
        host: target.host,
        port: target.port,
        fallbackHttpUrl: target.fallbackHttpUrl,
        timeout: timeout,
      );
      final sample = PingSample(
        index: i + 1,
        success: rtt != null,
        rttMs: rtt,
      );
      samples.add(sample);
      onSample?.call(sample, List<PingSample>.unmodifiable(samples));

      if (i < sampleCount - 1 && interval > Duration.zero) {
        await Future<void>.delayed(interval);
      }
    }

    return buildReport(target: target, samples: samples);
  }

  static LatencyReport buildReport({
    required LatencyTarget target,
    required List<PingSample> samples,
    DateTime? timestamp,
  }) {
    final successfulRtts = samples
        .where((s) => s.success && s.rttMs != null)
        .map((s) => s.rttMs!)
        .toList();

    final lossPct = samples.isEmpty
        ? 100.0
        : ((samples.length - successfulRtts.length) / samples.length) * 100.0;

    if (successfulRtts.isEmpty) {
      return LatencyReport(
        targetLabel: target.label,
        targetHost: target.host,
        samples: samples,
        minMs: null,
        avgMs: null,
        maxMs: null,
        jitterMs: null,
        packetLossPct: lossPct,
        timestamp: timestamp ?? DateTime.now(),
      );
    }

    final minMs = successfulRtts.reduce(math.min);
    final maxMs = successfulRtts.reduce(math.max);
    final avgMs =
        successfulRtts.reduce((a, b) => a + b) / successfulRtts.length;

    double jitterMs = 0.0;
    if (successfulRtts.length >= 2) {
      var sumDiff = 0.0;
      for (var i = 1; i < successfulRtts.length; i++) {
        sumDiff += (successfulRtts[i] - successfulRtts[i - 1]).abs();
      }
      jitterMs = sumDiff / (successfulRtts.length - 1);
    }

    return LatencyReport(
      targetLabel: target.label,
      targetHost: target.host,
      samples: samples,
      minMs: minMs,
      avgMs: avgMs,
      maxMs: maxMs,
      jitterMs: jitterMs,
      packetLossPct: lossPct,
      timestamp: timestamp ?? DateTime.now(),
    );
  }
}
