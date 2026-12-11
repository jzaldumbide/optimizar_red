import 'package:material_ui/material_ui.dart';

import '../models/network_models.dart';
import '../services/dns_benchmark_service.dart';
import '../services/history_storage_service.dart';
import '../services/latency_service.dart';
import '../services/network_info_service.dart';
import '../services/network_optimizer_service.dart';
import '../services/speed_test_service.dart';
import 'dns_benchmark_screen.dart';
import 'history_tips_screen.dart';
import 'latency_speed_screen.dart';
import 'overview_screen.dart';

/// Main shell coordinating network info, latency/speed tests, DNS benchmark,
/// optimization recommendations, and persistent Before/After history.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.infoService,
    this.latencyService,
    this.dnsService,
    this.speedService,
    this.optimizer = const NetworkOptimizerService(),
    this.historyStorage = const HistoryStorageService(),
  });

  final NetworkInfoService? infoService;
  final LatencyService? latencyService;
  final DnsBenchmarkService? dnsService;
  final SpeedTestService? speedService;
  final NetworkOptimizerService optimizer;
  final HistoryStorageService historyStorage;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final NetworkInfoService _infoService;
  late final LatencyService _latencyService;
  late final DnsBenchmarkService _dnsService;
  late final SpeedTestService _speedService;

  int _selectedIndex = 0;

  NetworkSnapshot? _snapshot;
  DiagnosticSummary? _summary;
  List<DiagnosticSummary> _history = const [];

  LatencyTarget _selectedTarget = LatencyTarget.presets.first;
  List<PingSample> _liveSamples = const [];
  LatencyReport? _latencyReport;
  bool _isTestingLatency = false;

  SpeedTestResult? _speedResult;
  double _liveMbps = 0.0;
  double _speedProgress = 0.0;
  bool _isTestingSpeed = false;

  List<DnsBenchmarkResult> _dnsResults = const [];
  bool _isRunningDns = false;
  String? _activeDnsName;

  bool _isRunningFullScan = false;
  String _scanStage = '';

  @override
  void initState() {
    super.initState();
    _infoService = widget.infoService ?? NetworkInfoService();
    _latencyService = widget.latencyService ?? LatencyService();
    _dnsService = widget.dnsService ?? DnsBenchmarkService();
    _speedService = widget.speedService ?? SpeedTestService();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final history = await widget.historyStorage.loadHistory();
    final info = await _infoService.inspectNetwork();
    if (!mounted) return;
    setState(() {
      _history = history;
      _snapshot = info;
    });
  }

  Future<void> _refreshNetworkInfo() async {
    final info = await _infoService.inspectNetwork();
    if (!mounted) return;
    setState(() => _snapshot = info);
  }

  void _recomputeSummary() {
    final summary = widget.optimizer.evaluate(
      latency: _latencyReport,
      dnsResults: _dnsResults,
      speed: _speedResult,
      snapshot: _snapshot,
    );
    setState(() => _summary = summary);
  }

  Future<void> _runLatencyTest() async {
    if (_isTestingLatency) return;
    setState(() {
      _isTestingLatency = true;
      _liveSamples = const [];
    });

    try {
      final report = await _latencyService.runLatencyTest(
        target: _selectedTarget,
        onSample: (_, soFar) {
          if (!mounted) return;
          setState(() => _liveSamples = soFar);
        },
      );
      if (!mounted) return;
      setState(() {
        _latencyReport = report;
        _isTestingLatency = false;
      });
      _recomputeSummary();
    } catch (error) {
      if (!mounted) return;
      setState(() => _isTestingLatency = false);
      _showSnack('Error midiendo latencia: $error');
    }
  }

  Future<void> _runSpeedTest() async {
    if (_isTestingSpeed) return;
    setState(() {
      _isTestingSpeed = true;
      _liveMbps = 0.0;
      _speedProgress = 0.0;
    });

    try {
      final res = await _speedService.runDownloadTest(
        onProgress: (mbps, progress) {
          if (!mounted) return;
          setState(() {
            _liveMbps = mbps;
            _speedProgress = progress;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _speedResult = res;
        _liveMbps = res.downloadMbps;
        _speedProgress = 1.0;
        _isTestingSpeed = false;
      });
      _recomputeSummary();
    } catch (error) {
      if (!mounted) return;
      setState(() => _isTestingSpeed = false);
      _showSnack('$error');
    }
  }

  Future<void> _runDnsBenchmark() async {
    if (_isRunningDns) return;
    setState(() {
      _isRunningDns = true;
      _activeDnsName = null;
    });

    try {
      final results = await _dnsService.runBenchmark(
        onProgress: (partial, activeName) {
          if (!mounted) return;
          setState(() {
            _dnsResults = partial;
            _activeDnsName = activeName;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _dnsResults = results;
        _isRunningDns = false;
        _activeDnsName = null;
      });
      _recomputeSummary();
    } catch (error) {
      if (!mounted) return;
      setState(() => _isRunningDns = false);
      _showSnack('Error en benchmark DNS: $error');
    }
  }

  Future<void> _runFullDiagnostic() async {
    if (_isRunningFullScan) return;
    setState(() {
      _isRunningFullScan = true;
      _scanStage = 'Paso 1/4: Inspeccionando conexión local...';
    });

    try {
      await _refreshNetworkInfo();
      if (!mounted) return;

      setState(() => _scanStage = 'Paso 2/4: Midiendo latencia, jitter y pérdida...');
      await _runLatencyTest();
      if (!mounted) return;

      setState(() => _scanStage = 'Paso 3/4: Comparando 6 servidores DNS...');
      await _runDnsBenchmark();
      if (!mounted) return;

      setState(() => _scanStage = 'Paso 4/4: Midiendo velocidad de descarga...');
      await _runSpeedTest();
      if (!mounted) return;

      final finalSummary = widget.optimizer.evaluate(
        latency: _latencyReport,
        dnsResults: _dnsResults,
        speed: _speedResult,
        snapshot: _snapshot,
      );
      final updatedHistory = await widget.historyStorage.saveEntry(finalSummary);
      if (!mounted) return;

      setState(() {
        _summary = finalSummary;
        _history = updatedHistory;
        _isRunningFullScan = false;
        _scanStage = '';
      });
      _showSnack(
        'Diagnóstico completado: ${finalSummary.healthScore}/100 (${finalSummary.gradeLabel}).',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isRunningFullScan = false;
        _scanStage = '';
      });
      _showSnack('Diagnóstico interrumpido: $error');
    }
  }

  Future<void> _clearHistory() async {
    await widget.historyStorage.clearHistory();
    if (!mounted) return;
    setState(() => _history = const []);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          OverviewScreen(
            snapshot: _snapshot,
            summary: _summary,
            isScanning: _isRunningFullScan,
            scanStage: _scanStage,
            onRunFullDiagnostic: _runFullDiagnostic,
            onRefreshNetworkInfo: _refreshNetworkInfo,
            onOpenDnsTab: () => setState(() => _selectedIndex = 2),
          ),
          LatencySpeedScreen(
            selectedTarget: _selectedTarget,
            onSelectTarget: (t) => setState(() => _selectedTarget = t),
            liveSamples: _liveSamples,
            latencyReport: _latencyReport,
            isTestingLatency: _isTestingLatency,
            onRunLatencyTest: _runLatencyTest,
            speedResult: _speedResult,
            liveMbps: _liveMbps,
            speedProgress: _speedProgress,
            isTestingSpeed: _isTestingSpeed,
            onRunSpeedTest: _runSpeedTest,
          ),
          DnsBenchmarkScreen(
            results: _dnsResults,
            isRunning: _isRunningDns,
            activeServerName: _activeDnsName,
            onRunBenchmark: _runDnsBenchmark,
          ),
          HistoryTipsScreen(
            history: _history,
            onClearHistory: _clearHistory,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.radar_outlined),
            selectedIcon: Icon(Icons.radar),
            label: 'Diagnóstico',
          ),
          const NavigationDestination(
            icon: Icon(Icons.speed_outlined),
            selectedIcon: Icon(Icons.speed),
            label: 'Velocidad',
          ),
          const NavigationDestination(
            icon: Icon(Icons.dns_outlined),
            selectedIcon: Icon(Icons.dns),
            label: 'DNS',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _history.isNotEmpty,
              label: Text('${_history.length}'),
              child: const Icon(Icons.history_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _history.isNotEmpty,
              label: Text('${_history.length}'),
              child: const Icon(Icons.history),
            ),
            label: 'Historial',
          ),
        ],
      ),
    );
  }
}
