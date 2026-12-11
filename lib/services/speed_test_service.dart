import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../models/network_models.dart';
import 'probe/network_probe.dart';

/// Measures real download throughput (Mbps) using staged HTTPS payloads and
/// estimates loaded latency (bufferbloat check).
class SpeedTestService {
  SpeedTestService({http.Client? httpClient, ProbeRttFn? probeFn})
    : _http = httpClient ?? http.Client(),
      _probeFn = probeFn ?? _defaultProbe;

  final http.Client _http;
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

  /// Staged payload sizes (250 KB, 1 MB, 2.5 MB, 4 MB) to ramp smoothly on both slow and fast links.
  static const List<int> _stageBytes = [250000, 1000000, 2500000, 4000000];

  Future<SpeedTestResult> runDownloadTest({
    void Function(double liveMbps, double progress)? onProgress,
  }) async {
    final samplesMbps = <double>[];
    var totalBytes = 0;
    var totalSeconds = 0.0;
    double? loadedLatency;

    for (var i = 0; i < _stageBytes.length; i++) {
      final bytesRequested = _stageBytes[i];
      final cacheBust = DateTime.now().microsecondsSinceEpoch;
      final uri = Uri.parse(
        'https://speed.cloudflare.com/__down?bytes=$bytesRequested&_t=$cacheBust',
      );

      final sw = Stopwatch()..start();
      Future<double?>? loadedProbeFuture;
      if (i == _stageBytes.length - 1) {
        loadedProbeFuture = _probeFn(
          host: '1.1.1.1',
          port: 443,
          fallbackHttpUrl:
              'https://cloudflare-dns.com/dns-query?name=cloudflare.com&type=A',
          timeout: const Duration(seconds: 3),
        );
      }

      try {
        final response = await _http
            .get(uri)
            .timeout(const Duration(seconds: 12));
        sw.stop();

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final received = response.bodyBytes.length;
          final elapsedSec = math.max(sw.elapsedMicroseconds / 1e6, 0.001);
          final stageMbps = (received * 8.0) / (elapsedSec * 1e6);

          totalBytes += received;
          totalSeconds += elapsedSec;
          samplesMbps.add(stageMbps);

          final runningAvg = (totalBytes * 8.0) / (totalSeconds * 1e6);
          onProgress?.call(runningAvg, (i + 1) / _stageBytes.length);
        }
      } catch (_) {
        sw.stop();
        // If a larger payload times out on a slow connection, keep prior stages.
        if (samplesMbps.isNotEmpty) break;
      }

      if (loadedProbeFuture != null) {
        loadedLatency = await loadedProbeFuture;
      }
    }

    if (samplesMbps.isEmpty || totalSeconds <= 0) {
      throw Exception(
        'No se pudo completar la prueba de velocidad. Verifica tu conexión a Internet.',
      );
    }

    final avgMbps = (totalBytes * 8.0) / (totalSeconds * 1e6);
    final peakMbps = samplesMbps.reduce(math.max);

    return SpeedTestResult(
      downloadMbps: avgMbps,
      peakMbps: peakMbps,
      bytesTransferred: totalBytes,
      samplesMbps: samplesMbps,
      loadedLatencyMs: loadedLatency,
      timestamp: DateTime.now(),
    );
  }
}
