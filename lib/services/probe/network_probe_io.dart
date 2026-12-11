import 'dart:io';

import 'package:http/http.dart' as http;

/// Native IO probe: measures true TCP socket handshake RTT (works without root on Android/iOS).
Future<double?> measureProbeRttPlatform({
  required String host,
  required int port,
  required String fallbackHttpUrl,
  required Duration timeout,
  http.Client? httpClient,
}) async {
  final sw = Stopwatch()..start();
  try {
    final socket = await Socket.connect(host, port, timeout: timeout);
    sw.stop();
    socket.destroy();
    return sw.elapsedMicroseconds / 1000.0;
  } catch (_) {
    // Fallback to HTTPS probe if port 443 TCP to IP is firewalled.
    final client = httpClient ?? http.Client();
    final ownsClient = httpClient == null;
    try {
      final sw2 = Stopwatch()..start();
      final res = await client
          .get(
            Uri.parse(fallbackHttpUrl),
            headers: const {'Accept': 'application/dns-json'},
          )
          .timeout(timeout);
      sw2.stop();
      if (res.statusCode >= 200 && res.statusCode < 500) {
        return sw2.elapsedMicroseconds / 1000.0;
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      if (ownsClient) client.close();
    }
  }
}
