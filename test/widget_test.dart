import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:optimizar_red/models/network_models.dart';
import 'package:optimizar_red/screens/dns_benchmark_screen.dart';
import 'package:optimizar_red/services/dns_benchmark_service.dart';
import 'package:optimizar_red/services/history_storage_service.dart';
import 'package:optimizar_red/services/latency_service.dart';
import 'package:optimizar_red/services/network_optimizer_service.dart';
import 'package:optimizar_red/widgets/health_score_ring.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('LatencyService & DnsBenchmarkService', () {
    test('calculates min, avg, max, jitter and packet loss accurately', () async {
      final scriptedRtts = <double?>[20.0, 30.0, null, 24.0, 26.0];
      var call = 0;

      final service = LatencyService(
        probeFn: ({
          required String host,
          required int port,
          required String fallbackHttpUrl,
          required Duration timeout,
        }) async {
          return scriptedRtts[call++];
        },
      );

      final report = await service.runLatencyTest(
        target: LatencyTarget.presets.first,
        sampleCount: scriptedRtts.length,
        interval: Duration.zero,
      );

      expect(report.minMs, 20.0);
      expect(report.maxMs, 30.0);
      expect(report.avgMs, closeTo(25.0, 0.01));
      // Consecutive diffs on [20, 30, 24, 26]: |10| + |6| + |2| = 18 / 3 = 6.0 ms
      expect(report.jitterMs, closeTo(6.0, 0.01));
      expect(report.packetLossPct, closeTo(20.0, 0.01));
    });

    test('benchmarks DNS servers and ranks fastest first with unreachable last', () async {
      final latencyByIp = <String, double?>{
        '1.1.1.1': 18.0,
        '8.8.8.8': 32.0,
        '9.9.9.9': null,
      };

      final dnsService = DnsBenchmarkService(
        probeFn: ({
          required String host,
          required int port,
          required String fallbackHttpUrl,
          required Duration timeout,
        }) async {
          return latencyByIp[host];
        },
      );

      final results = await dnsService.runBenchmark(
        servers: DnsServerSpec.catalog.take(3).toList(),
        probesPerServer: 2,
      );

      expect(results, hasLength(3));
      expect(results[0].spec.primaryIpv4, '1.1.1.1');
      expect(results[0].avgMs, 18.0);
      expect(results[1].spec.primaryIpv4, '8.8.8.8');
      expect(results[2].reachable, isFalse);
    });
  });

  group('NetworkOptimizerService & HistoryStorageService', () {
    const optimizer = NetworkOptimizerService();

    test('evaluates healthy network with high score and degraded network with warnings', () {
      final goodLatency = LatencyReport(
        targetLabel: 'Cloudflare',
        targetHost: '1.1.1.1',
        samples: const [],
        minMs: 14,
        avgMs: 18,
        maxMs: 22,
        jitterMs: 2.5,
        packetLossPct: 0,
        timestamp: DateTime(2026, 12, 11),
      );
      final goodSpeed = SpeedTestResult(
        downloadMbps: 120,
        peakMbps: 135,
        bytesTransferred: 7000000,
        samplesMbps: const [110, 125, 135],
        loadedLatencyMs: 26,
        timestamp: DateTime(2026, 12, 11),
      );

      final goodSummary = optimizer.evaluate(
        latency: goodLatency,
        speed: goodSpeed,
        snapshot: const NetworkSnapshot(
          connectionLabel: 'Wi-Fi',
          isOnline: true,
          isWifi: true,
        ),
      );
      expect(goodSummary.healthScore, greaterThanOrEqualTo(90));
      expect(goodSummary.gradeLabel, 'Excelente');

      final badLatency = LatencyReport(
        targetLabel: 'Cloudflare',
        targetHost: '1.1.1.1',
        samples: const [],
        minMs: 80,
        avgMs: 145,
        maxMs: 260,
        jitterMs: 32,
        packetLossPct: 10,
        timestamp: DateTime(2026, 12, 11),
      );
      final badSpeed = SpeedTestResult(
        downloadMbps: 8.5,
        peakMbps: 10,
        bytesTransferred: 1000000,
        samplesMbps: const [8.5],
        loadedLatencyMs: 240,
        timestamp: DateTime(2026, 12, 11),
      );

      final badSummary = optimizer.evaluate(
        latency: badLatency,
        speed: badSpeed,
      );
      expect(badSummary.healthScore, lessThan(50));
      expect(
        badSummary.recommendations.any((r) => r.title.contains('Bufferbloat')),
        isTrue,
      );
      expect(
        badSummary.recommendations.any((r) => r.title.contains('Pérdida')),
        isTrue,
      );
    });

    test('persists and loads diagnostic history via SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = HistoryStorageService();

      final saved = await storage.saveEntry(
        DiagnosticSummary(
          healthScore: 88,
          gradeLabel: 'Excelente',
          avgLatencyMs: 22.4,
          downloadMbps: 95.0,
          bestDnsName: 'Cloudflare',
          connectionLabel: 'Wi-Fi',
          timestamp: DateTime(2026, 12, 11, 13, 30),
        ),
      );

      expect(saved, hasLength(1));
      final loaded = await storage.loadHistory();
      expect(loaded, hasLength(1));
      expect(loaded.first.healthScore, 88);
      expect(loaded.first.bestDnsName, 'Cloudflare');
    });
  });

  group('UI Widgets', () {
    testWidgets('HealthScoreRing renders score and grade label', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: HealthScoreRing(score: 92, gradeLabel: 'Excelente'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('92'), findsOneWidget);
      expect(find.text('Excelente'), findsOneWidget);
    });

    testWidgets('DnsBenchmarkScreen displays winning DNS and setup guide button', (tester) async {
      final results = [
        DnsBenchmarkResult(
          spec: DnsServerSpec.catalog.first,
          reachable: true,
          resolvedCount: 3,
          totalProbes: 3,
          avgMs: 14.2,
          minMs: 12.0,
          maxMs: 16.5,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: DnsBenchmarkScreen(
            results: results,
            isRunning: false,
            activeServerName: null,
            onRunBenchmark: () {},
          ),
        ),
      );

      expect(find.textContaining('Más rápido en tu red: Cloudflare'), findsOneWidget);
      expect(find.text('Cómo aplicarlo'), findsOneWidget);
    });
  });
}
