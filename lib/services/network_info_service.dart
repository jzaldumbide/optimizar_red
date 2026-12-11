import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:network_info_plus/network_info_plus.dart';

import '../models/network_models.dart';

/// Reads active connection type, local Wi-Fi metadata (mobile), and public IPv4.
class NetworkInfoService {
  NetworkInfoService({http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final http.Client _http;
  final Connectivity _connectivity = Connectivity();
  final NetworkInfo _networkInfo = NetworkInfo();

  Future<NetworkSnapshot> inspectNetwork() async {
    var results = <ConnectivityResult>[];
    try {
      results = await _connectivity.checkConnectivity();
    } catch (_) {}

    final isOnline =
        results.isEmpty ||
        results.any((r) => r != ConnectivityResult.none);
    final isWifi = results.contains(ConnectivityResult.wifi);

    final label = _formatConnectionLabel(results);

    String? wifiName;
    String? localIp;
    String? gatewayIp;
    String? subnetMask;

    if (!kIsWeb && isWifi) {
      try {
        wifiName = (await _networkInfo.getWifiName())?.replaceAll('"', '');
      } catch (_) {}
      try {
        localIp = await _networkInfo.getWifiIP();
      } catch (_) {}
      try {
        gatewayIp = await _networkInfo.getWifiGatewayIP();
      } catch (_) {}
      try {
        subnetMask = await _networkInfo.getWifiSubmask();
      } catch (_) {}
    }

    String? publicIp;
    if (isOnline) {
      publicIp = await _fetchPublicIp();
    }

    return NetworkSnapshot(
      connectionLabel: label,
      isOnline: isOnline,
      isWifi: isWifi,
      wifiName: wifiName,
      localIp: localIp,
      gatewayIp: gatewayIp,
      subnetMask: subnetMask,
      publicIp: publicIp,
    );
  }

  Future<String?> _fetchPublicIp() async {
    try {
      final res = await _http
          .get(Uri.parse('https://api.ipify.org?format=json'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final map = jsonDecode(res.body);
        if (map is Map<String, dynamic> && map['ip'] is String) {
          return map['ip'] as String;
        }
      }
    } catch (_) {}
    return null;
  }

  String _formatConnectionLabel(List<ConnectivityResult> results) {
    if (results.isEmpty) return kIsWeb ? 'Conexión Web' : 'Desconocida';
    if (results.contains(ConnectivityResult.ethernet)) return 'Ethernet';
    if (results.contains(ConnectivityResult.wifi)) return 'Wi-Fi';
    if (results.contains(ConnectivityResult.mobile)) return 'Datos móviles';
    if (results.contains(ConnectivityResult.vpn)) return 'VPN';
    if (results.contains(ConnectivityResult.none)) return 'Sin conexión';
    return 'Conectado';
  }
}
