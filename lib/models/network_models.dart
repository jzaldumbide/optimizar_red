enum RecommendationSeverity {
  optimal('Óptimo'),
  tip('Sugerencia'),
  warning('Mejora recomendada'),
  critical('Acción prioritaria');

  const RecommendationSeverity(this.label);
  final String label;
}

class NetworkSnapshot {
  const NetworkSnapshot({
    required this.connectionLabel,
    required this.isOnline,
    this.isWifi = false,
    this.wifiName,
    this.localIp,
    this.gatewayIp,
    this.subnetMask,
    this.publicIp,
  });

  final String connectionLabel;
  final bool isOnline;
  final bool isWifi;
  final String? wifiName;
  final String? localIp;
  final String? gatewayIp;
  final String? subnetMask;
  final String? publicIp;
}

class PingSample {
  const PingSample({
    required this.index,
    required this.success,
    this.rttMs,
  });

  final int index;
  final bool success;
  final double? rttMs;
}

class LatencyReport {
  const LatencyReport({
    required this.targetLabel,
    required this.targetHost,
    required this.samples,
    required this.minMs,
    required this.avgMs,
    required this.maxMs,
    required this.jitterMs,
    required this.packetLossPct,
    required this.timestamp,
  });

  final String targetLabel;
  final String targetHost;
  final List<PingSample> samples;
  final double? minMs;
  final double? avgMs;
  final double? maxMs;
  final double? jitterMs;
  final double packetLossPct;
  final DateTime timestamp;

  bool get hasMeasurements => avgMs != null;

  String get qualityLabel {
    if (avgMs == null) return 'Sin respuesta';
    if (packetLossPct >= 5) return 'Inestable';
    if (avgMs! < 40 && (jitterMs ?? 0) < 10) return 'Excelente';
    if (avgMs! < 85 && (jitterMs ?? 0) < 20) return 'Buena';
    if (avgMs! < 150) return 'Regular';
    return 'Latencia alta';
  }
}

class DnsServerSpec {
  const DnsServerSpec({
    required this.id,
    required this.name,
    required this.primaryIpv4,
    required this.secondaryIpv4,
    required this.privateDnsHost,
    required this.dohProbeUrl,
    required this.tagline,
    this.blocksMalware = false,
    this.blocksAds = false,
  });

  final String id;
  final String name;
  final String primaryIpv4;
  final String secondaryIpv4;
  final String privateDnsHost;
  final String dohProbeUrl;
  final String tagline;
  final bool blocksMalware;
  final bool blocksAds;

  static const List<DnsServerSpec> catalog = [
    DnsServerSpec(
      id: 'cloudflare',
      name: 'Cloudflare',
      primaryIpv4: '1.1.1.1',
      secondaryIpv4: '1.0.0.1',
      privateDnsHost: '1dot1dot1dot1.cloudflare-dns.com',
      dohProbeUrl: 'https://cloudflare-dns.com/dns-query?name=example.com&type=A',
      tagline: 'Enfocado en máxima velocidad y privacidad',
    ),
    DnsServerSpec(
      id: 'google',
      name: 'Google Public DNS',
      primaryIpv4: '8.8.8.8',
      secondaryIpv4: '8.8.4.4',
      privateDnsHost: 'dns.google',
      dohProbeUrl: 'https://dns.google/resolve?name=example.com&type=A',
      tagline: 'Alta estabilidad y cobertura global Anycast',
    ),
    DnsServerSpec(
      id: 'quad9',
      name: 'Quad9',
      primaryIpv4: '9.9.9.9',
      secondaryIpv4: '149.112.112.112',
      privateDnsHost: 'dns.quad9.net',
      dohProbeUrl: 'https://dns.quad9.net:5053/dns-query?name=example.com&type=A',
      tagline: 'Bloqueo integrado de malware y phishing',
      blocksMalware: true,
    ),
    DnsServerSpec(
      id: 'adguard',
      name: 'AdGuard DNS',
      primaryIpv4: '94.140.14.14',
      secondaryIpv4: '94.140.15.15',
      privateDnsHost: 'dns.adguard-dns.com',
      dohProbeUrl: 'https://dns.adguard-dns.com/resolve?name=example.com&type=A',
      tagline: 'Bloquea anuncios y rastreadores a nivel DNS',
      blocksMalware: true,
      blocksAds: true,
    ),
    DnsServerSpec(
      id: 'opendns',
      name: 'Cisco OpenDNS',
      primaryIpv4: '208.67.222.222',
      secondaryIpv4: '208.67.220.220',
      privateDnsHost: 'dns.opendns.com',
      dohProbeUrl: 'https://doh.opendns.com/dns-query?name=example.com&type=A',
      tagline: 'Protección contra suplantación y alta fiabilidad',
      blocksMalware: true,
    ),
    DnsServerSpec(
      id: 'nextdns',
      name: 'NextDNS',
      primaryIpv4: '45.90.28.0',
      secondaryIpv4: '45.90.30.0',
      privateDnsHost: 'dns.nextdns.io',
      dohProbeUrl: 'https://dns.nextdns.io/dns-query?name=example.com&type=A',
      tagline: 'DNS moderno con filtrado personalizable',
      blocksMalware: true,
    ),
  ];
}

class DnsBenchmarkResult {
  const DnsBenchmarkResult({
    required this.spec,
    required this.reachable,
    required this.resolvedCount,
    required this.totalProbes,
    this.avgMs,
    this.minMs,
    this.maxMs,
  });

  final DnsServerSpec spec;
  final bool reachable;
  final int resolvedCount;
  final int totalProbes;
  final double? avgMs;
  final double? minMs;
  final double? maxMs;
}

class SpeedTestResult {
  const SpeedTestResult({
    required this.downloadMbps,
    required this.peakMbps,
    required this.bytesTransferred,
    required this.samplesMbps,
    required this.timestamp,
    this.loadedLatencyMs,
  });

  final double downloadMbps;
  final double peakMbps;
  final int bytesTransferred;
  final List<double> samplesMbps;
  final DateTime timestamp;
  final double? loadedLatencyMs;
}

class OptimizationRecommendation {
  const OptimizationRecommendation({
    required this.title,
    required this.description,
    required this.actionHint,
    required this.severity,
    required this.category,
  });

  final String title;
  final String description;
  final String actionHint;
  final RecommendationSeverity severity;
  final String category;
}

class UsageSuitability {
  const UsageSuitability({
    required this.activity,
    required this.rating,
    required this.isGood,
    required this.detail,
  });

  final String activity;
  final String rating;
  final bool isGood;
  final String detail;
}

class DiagnosticSummary {
  const DiagnosticSummary({
    required this.healthScore,
    required this.gradeLabel,
    required this.timestamp,
    this.avgLatencyMs,
    this.jitterMs,
    this.packetLossPct,
    this.downloadMbps,
    this.bestDnsName,
    this.bestDnsIp,
    this.bestDnsMs,
    this.connectionLabel,
    this.recommendations = const [],
    this.suitability = const [],
  });

  final int healthScore;
  final String gradeLabel;
  final DateTime timestamp;
  final double? avgLatencyMs;
  final double? jitterMs;
  final double? packetLossPct;
  final double? downloadMbps;
  final String? bestDnsName;
  final String? bestDnsIp;
  final double? bestDnsMs;
  final String? connectionLabel;
  final List<OptimizationRecommendation> recommendations;
  final List<UsageSuitability> suitability;

  Map<String, dynamic> toJson() => {
    'healthScore': healthScore,
    'gradeLabel': gradeLabel,
    'timestamp': timestamp.toIso8601String(),
    'avgLatencyMs': avgLatencyMs,
    'jitterMs': jitterMs,
    'packetLossPct': packetLossPct,
    'downloadMbps': downloadMbps,
    'bestDnsName': bestDnsName,
    'bestDnsIp': bestDnsIp,
    'bestDnsMs': bestDnsMs,
    'connectionLabel': connectionLabel,
  };

  factory DiagnosticSummary.fromJson(Map<String, dynamic> json) {
    return DiagnosticSummary(
      healthScore: (json['healthScore'] as num?)?.toInt() ?? 0,
      gradeLabel: (json['gradeLabel'] as String?) ?? 'Sin evaluar',
      timestamp:
          DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.now(),
      avgLatencyMs: (json['avgLatencyMs'] as num?)?.toDouble(),
      jitterMs: (json['jitterMs'] as num?)?.toDouble(),
      packetLossPct: (json['packetLossPct'] as num?)?.toDouble(),
      downloadMbps: (json['downloadMbps'] as num?)?.toDouble(),
      bestDnsName: json['bestDnsName'] as String?,
      bestDnsIp: json['bestDnsIp'] as String?,
      bestDnsMs: (json['bestDnsMs'] as num?)?.toDouble(),
      connectionLabel: json['connectionLabel'] as String?,
    );
  }
}
