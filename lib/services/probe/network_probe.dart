import 'package:http/http.dart' as http;

import 'network_probe_io.dart'
    if (dart.library.js_interop) 'network_probe_web.dart'
    as platform;

typedef ProbeRttFn =
    Future<double?> Function({
      required String host,
      required int port,
      required String fallbackHttpUrl,
      required Duration timeout,
    });

Future<double?> defaultMeasureProbeRtt({
  required String host,
  required int port,
  required String fallbackHttpUrl,
  required Duration timeout,
  http.Client? httpClient,
}) {
  return platform.measureProbeRttPlatform(
    host: host,
    port: port,
    fallbackHttpUrl: fallbackHttpUrl,
    timeout: timeout,
    httpClient: httpClient,
  );
}
