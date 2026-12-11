import 'package:http/http.dart' as http;

/// Web probe: measures real HTTPS / DoH round-trip latency using browser Fetch via `package:http`.
Future<double?> measureProbeRttPlatform({
  required String host,
  required int port,
  required String fallbackHttpUrl,
  required Duration timeout,
  http.Client? httpClient,
}) async {
  final client = httpClient ?? http.Client();
  final ownsClient = httpClient == null;
  try {
    final cacheBust = DateTime.now().microsecondsSinceEpoch;
    final uri = Uri.parse(fallbackHttpUrl);
    final updatedUri = uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        '_t': '$cacheBust',
      },
    );
    final sw = Stopwatch()..start();
    final res = await client
        .get(updatedUri, headers: const {'Accept': 'application/dns-json'})
        .timeout(timeout);
    sw.stop();
    if (res.statusCode >= 200 && res.statusCode < 500) {
      return sw.elapsedMicroseconds / 1000.0;
    }
    return null;
  } catch (_) {
    return null;
  } finally {
    if (ownsClient) client.close();
  }
}
