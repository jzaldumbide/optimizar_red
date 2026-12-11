import '../models/network_models.dart';

/// Deterministic network health scorer and actionable optimization engine.
class NetworkOptimizerService {
  const NetworkOptimizerService();

  DiagnosticSummary evaluate({
    LatencyReport? latency,
    List<DnsBenchmarkResult> dnsResults = const [],
    SpeedTestResult? speed,
    NetworkSnapshot? snapshot,
    DateTime? now,
  }) {
    final recommendations = <OptimizationRecommendation>[];
    final bestDns = dnsResults.where((d) => d.reachable).firstOrNull;

    // 1. Score components (0..100 each)
    double latencyScore = 70;
    if (latency != null && latency.avgMs != null) {
      final ms = latency.avgMs!;
      if (ms <= 25) {
        latencyScore = 100;
      } else if (ms <= 50) {
        latencyScore = 90 - ((ms - 25) * 0.4);
      } else if (ms <= 100) {
        latencyScore = 80 - ((ms - 50) * 0.5);
      } else if (ms <= 200) {
        latencyScore = 55 - ((ms - 100) * 0.35);
      } else {
        latencyScore = (20 - ((ms - 200) * 0.05)).clamp(5, 20);
      }
    }

    double jitterScore = 75;
    if (latency != null && latency.jitterMs != null) {
      final j = latency.jitterMs!;
      if (j <= 5) {
        jitterScore = 100;
      } else if (j <= 15) {
        jitterScore = 95 - ((j - 5) * 2.0);
      } else if (j <= 35) {
        jitterScore = 75 - ((j - 15) * 2.0);
      } else {
        jitterScore = (35 - ((j - 35) * 0.5)).clamp(5, 35);
      }
    }

    double lossScore = 100;
    if (latency != null) {
      final loss = latency.packetLossPct;
      if (loss == 0) {
        lossScore = 100;
      } else if (loss <= 2) {
        lossScore = 80;
      } else if (loss <= 5) {
        lossScore = 55;
      } else if (loss <= 15) {
        lossScore = 25;
      } else {
        lossScore = 5;
      }
    }

    double speedOrDnsScore = 75;
    if (speed != null) {
      final mbps = speed.downloadMbps;
      if (mbps >= 100) {
        speedOrDnsScore = 100;
      } else if (mbps >= 50) {
        speedOrDnsScore = 90;
      } else if (mbps >= 25) {
        speedOrDnsScore = 78;
      } else if (mbps >= 10) {
        speedOrDnsScore = 62;
      } else {
        speedOrDnsScore = (mbps * 5).clamp(10, 50);
      }
    } else if (bestDns?.avgMs != null) {
      final dMs = bestDns!.avgMs!;
      speedOrDnsScore = dMs <= 30
          ? 96
          : (dMs <= 70 ? 82 : (dMs <= 140 ? 64 : 42));
    }

    final rawScore =
        latencyScore * 0.32 +
        jitterScore * 0.24 +
        lossScore * 0.24 +
        speedOrDnsScore * 0.20;
    final healthScore = rawScore.round().clamp(0, 100);

    final gradeLabel = healthScore >= 85
        ? 'Excelente'
        : (healthScore >= 70
              ? 'Buena'
              : (healthScore >= 50 ? 'Mejorable' : 'Crítica'));

    // 2. Actionable recommendations
    if (snapshot != null && !snapshot.isOnline) {
      recommendations.add(
        const OptimizationRecommendation(
          title: 'Sin conexión a Internet detectada',
          description:
              'El dispositivo no reporta acceso activo a Wi-Fi ni datos móviles.',
          actionHint: 'Verifica el estado del router o reconecta tu red Wi-Fi.',
          severity: RecommendationSeverity.critical,
          category: 'Conectividad',
        ),
      );
    }

    if (latency != null && latency.packetLossPct >= 2.0) {
      recommendations.add(
        OptimizationRecommendation(
          title:
              'Pérdida de paquetes detectada (${latency.packetLossPct.toStringAsFixed(0)}%)',
          description:
              'Perder paquetes causa cortes en videollamadas, lag severo en juegos y descargas lentas.',
          actionHint:
              'Acércate al router, cambia a la banda Wi-Fi de 5 GHz o revisa el cable Ethernet.',
          severity: latency.packetLossPct >= 5
              ? RecommendationSeverity.critical
              : RecommendationSeverity.warning,
          category: 'Estabilidad',
        ),
      );
    }

    if (latency != null && (latency.jitterMs ?? 0) >= 15.0) {
      recommendations.add(
        OptimizationRecommendation(
          title:
              'Jitter elevado (${latency.jitterMs!.toStringAsFixed(1)} ms)',
          description:
              'La latencia fluctúa demasiado entre paquetes, típico de interferencia Wi-Fi o congestión.',
          actionHint:
              'Usa Wi-Fi 5 GHz / Wi-Fi 6 en un canal menos saturado (36, 44 o 149) o pausa descargas pesadas.',
          severity: RecommendationSeverity.warning,
          category: 'Wi-Fi / Congestión',
        ),
      );
    }

    if (latency != null && (latency.avgMs ?? 0) >= 95.0) {
      recommendations.add(
        OptimizationRecommendation(
          title:
              'Latencia promedio alta (${latency.avgMs!.toStringAsFixed(0)} ms)',
          description:
              'El tiempo de respuesta hacia Internet supera el rango ideal para aplicaciones en tiempo real.',
          actionHint:
              'Comprueba si tienes una VPN activa en otra región o reinicia el módem/ONT del proveedor.',
          severity: RecommendationSeverity.warning,
          category: 'Latencia',
        ),
      );
    }

    if (speed != null &&
        latency?.avgMs != null &&
        speed.loadedLatencyMs != null &&
        (speed.loadedLatencyMs! - latency!.avgMs!) >= 45.0) {
      final delta = (speed.loadedLatencyMs! - latency.avgMs!).round();
      recommendations.add(
        OptimizationRecommendation(
          title: 'Posible Bufferbloat (+$delta ms bajo carga)',
          description:
              'La latencia sube bruscamente cuando hay descargas activas, afectando llamadas y juegos simultáneos.',
          actionHint:
              'Activa QoS / Smart Queue Management (SQM) en tu router y limita el ancho de banda al 90% del plan.',
          severity: RecommendationSeverity.warning,
          category: 'Router / QoS',
        ),
      );
    }

    if (bestDns != null && bestDns.avgMs != null) {
      final slowestReachable = dnsResults.where((d) => d.reachable).lastOrNull;
      final gainText =
          (slowestReachable != null &&
              slowestReachable.spec.id != bestDns.spec.id &&
              slowestReachable.avgMs != null)
          ? ' (${(slowestReachable.avgMs! - bestDns.avgMs!).toStringAsFixed(0)} ms más rápido que ${slowestReachable.spec.name})'
          : '';
      recommendations.add(
        OptimizationRecommendation(
          title:
              'DNS óptimo en tu red: ${bestDns.spec.name} (${bestDns.avgMs!.toStringAsFixed(1)} ms)',
          description:
              'Cambiar al servidor DNS más veloz acelera la apertura de páginas y apps$gainText.',
          actionHint:
              'Configura IPv4 ${bestDns.spec.primaryIpv4} / ${bestDns.spec.secondaryIpv4} o DNS Privado "${bestDns.spec.privateDnsHost}".',
          severity: RecommendationSeverity.tip,
          category: 'DNS',
        ),
      );
    }

    if (speed != null && speed.downloadMbps < 15.0) {
      recommendations.add(
        OptimizationRecommendation(
          title:
              'Velocidad de descarga baja (${speed.downloadMbps.toStringAsFixed(1)} Mbps)',
          description:
              'Puede limitar streaming en 4K o videollamadas simultáneas en varios dispositivos.',
          actionHint:
              'Prueba junto al router por 5 GHz o cable para descartar atenuación de señal Wi-Fi.',
          severity: RecommendationSeverity.warning,
          category: 'Ancho de banda',
        ),
      );
    }

    if (recommendations.isEmpty) {
      recommendations.add(
        const OptimizationRecommendation(
          title: 'Tu red presenta parámetros óptimos',
          description:
              'Latencia baja, jitter controlado y cero pérdida de paquetes en las pruebas realizadas.',
          actionHint:
              'Mantén el firmware de tu router actualizado y usa DNS privado cifrado (DoT/DoH).',
          severity: RecommendationSeverity.optimal,
          category: 'Salud general',
        ),
      );
    }

    // 3. Usage suitability ratings
    final avgMs = latency?.avgMs ?? bestDns?.avgMs;
    final jitter = latency?.jitterMs ?? 0;
    final loss = latency?.packetLossPct ?? 0;
    final mbps = speed?.downloadMbps;

    final suitability = <UsageSuitability>[
      _rateVideoCalls(avgMs, jitter, loss, mbps),
      _rateGaming(avgMs, jitter, loss),
      _rateStreaming4k(mbps, loss),
      _rateRemoteWork(avgMs, loss, mbps),
    ];

    return DiagnosticSummary(
      healthScore: healthScore,
      gradeLabel: gradeLabel,
      timestamp: now ?? DateTime.now(),
      avgLatencyMs: latency?.avgMs,
      jitterMs: latency?.jitterMs,
      packetLossPct: latency?.packetLossPct,
      downloadMbps: speed?.downloadMbps,
      bestDnsName: bestDns?.spec.name,
      bestDnsIp: bestDns?.spec.primaryIpv4,
      bestDnsMs: bestDns?.avgMs,
      connectionLabel: snapshot?.connectionLabel,
      recommendations: recommendations,
      suitability: suitability,
    );
  }

  UsageSuitability _rateVideoCalls(
    double? ms,
    double jitter,
    double loss,
    double? mbps,
  ) {
    final okSpeed = mbps == null || mbps >= 8;
    if (loss == 0 && (ms ?? 40) < 80 && jitter < 18 && okSpeed) {
      return const UsageSuitability(
        activity: 'Videollamadas HD',
        rating: 'Óptimo',
        isGood: true,
        detail: 'Audio y video fluidos en Meet/Zoom',
      );
    }
    if (loss <= 2 && (ms ?? 80) < 140) {
      return const UsageSuitability(
        activity: 'Videollamadas HD',
        rating: 'Bueno',
        isGood: true,
        detail: 'Estable; puede bajar calidad bajo carga',
      );
    }
    return const UsageSuitability(
      activity: 'Videollamadas HD',
      rating: 'Inestable',
      isGood: false,
      detail: 'Riesgo de cortes por jitter o pérdida',
    );
  }

  UsageSuitability _rateGaming(double? ms, double jitter, double loss) {
    if (loss == 0 && (ms ?? 45) <= 45 && jitter <= 10) {
      return const UsageSuitability(
        activity: 'Gaming Online',
        rating: 'Óptimo',
        isGood: true,
        detail: 'Ping bajo y respuesta consistente',
      );
    }
    if (loss <= 1 && (ms ?? 80) <= 85 && jitter <= 20) {
      return const UsageSuitability(
        activity: 'Gaming Online',
        rating: 'Bueno',
        isGood: true,
        detail: 'Jugable con ligera variación',
      );
    }
    return const UsageSuitability(
      activity: 'Gaming Online',
      rating: 'Mejorable',
      isGood: false,
      detail: 'Conviene 5 GHz, Ethernet o mejor DNS',
    );
  }

  UsageSuitability _rateStreaming4k(double? mbps, double loss) {
    if (mbps == null) {
      return const UsageSuitability(
        activity: 'Streaming 4K',
        rating: 'Pendiente',
        isGood: true,
        detail: 'Ejecuta el test de velocidad para medir Mbps',
      );
    }
    if (mbps >= 25 && loss <= 1) {
      return UsageSuitability(
        activity: 'Streaming 4K',
        rating: 'Óptimo',
        isGood: true,
        detail: '${mbps.toStringAsFixed(1)} Mbps suficientes para 4K HDR',
      );
    }
    if (mbps >= 10) {
      return UsageSuitability(
        activity: 'Streaming 4K',
        rating: 'Full HD',
        isGood: true,
        detail: '${mbps.toStringAsFixed(1)} Mbps ideales para 1080p',
      );
    }
    return UsageSuitability(
      activity: 'Streaming 4K',
      rating: 'Limitado',
      isGood: false,
      detail: '${mbps.toStringAsFixed(1)} Mbps (se recomienda ≥25 Mbps)',
    );
  }

  UsageSuitability _rateRemoteWork(double? ms, double loss, double? mbps) {
    if (loss <= 1 && (ms ?? 50) < 120 && (mbps == null || mbps >= 10)) {
      return const UsageSuitability(
        activity: 'Teletrabajo / VPN',
        rating: 'Óptimo',
        isGood: true,
        detail: 'Navegación, SSH y nube sin fricción',
      );
    }
    return const UsageSuitability(
      activity: 'Teletrabajo / VPN',
      rating: 'Regular',
      isGood: false,
      detail: 'Revisa recomendaciones de estabilidad',
    );
  }
}
