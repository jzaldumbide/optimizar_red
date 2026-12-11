# Optimizar Red (`optimizar_red`)

![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2?logo=dart&logoColor=white)
![Platforms](https://img.shields.io/badge/Plataformas-Android%20%7C%20iOS%20%7C%20Web-10B981)

Aplicación multiplataforma en **Flutter** (Android, iOS y Web) para **diagnosticar y optimizar tu conexión Wi-Fi e Internet**: mide latencia, jitter, pérdida de paquetes, velocidad de descarga, *bufferbloat* y compara los 6 principales servidores DNS públicos para generar un plan de optimización personalizado.

---

## Funcionalidades principales

- **Diagnóstico integral (Puntaje de Salud 0–100)**:
  - Ejecuta en un toque la inspección de conexión, prueba de latencia/jitter, benchmark DNS y test de velocidad.
  - Evalúa la aptitud real para **Videollamadas HD**, **Gaming Online**, **Streaming 4K** y **Teletrabajo / VPN**.
  - Genera recomendaciones priorizadas (pérdida de paquetes, jitter elevado, *bufferbloat* / QoS, cambio de banda 5 GHz y DNS óptimo).
- **Laboratorio de Latencia y Velocidad**:
  - **Velocímetro animado (Mbps)** con descargas escalonadas y sonda simultánea de **ping bajo carga** para detectar *bufferbloat*.
  - **Gráfica sparkline en tiempo real** de 10 sondas consecutivas contra Cloudflare (`1.1.1.1`), Google (`8.8.8.8`) o Quad9 (`9.9.9.9`) mostrando Mín / Promedio / Máx, Jitter y % de pérdida.
  - Usa **handshake TCP nativo** en Android/iOS (sin necesidad de root) y **sondas HTTPS/DoH** en Web.
- **Benchmark de 6 servidores DNS públicos**:
  - Compara **Cloudflare**, **Google Public DNS**, **Quad9**, **AdGuard DNS**, **Cisco OpenDNS** y **NextDNS**.
  - Destaca el servidor más rápido en tu red con copia en un toque para **IPv4** y **DNS Privado (DoT)** + guía paso a paso para Android, iOS y Router.
- **Historial Antes vs. Después y Checklist Wi-Fi**:
  - Persiste los diagnósticos con `SharedPreferences` y calcula automáticamente la mejora (`+pts` y variación de latencia) respecto a tu prueba anterior.

---

## Estructura del proyecto

```text
optimizar_red/
├── lib/
│   ├── main.dart
│   ├── models/
│   │   └── network_models.dart              # Modelos de red, DNS, latencia, velocidad y recomendaciones
│   ├── services/
│   │   ├── probe/
│   │   │   ├── network_probe.dart           # Importación condicional io / web
│   │   │   ├── network_probe_io.dart        # Sondas TCP nativas (Android / iOS)
│   │   │   └── network_probe_web.dart       # Sondas HTTPS / DoH (Web)
│   │   ├── network_info_service.dart        # Tipo de conexión, SSID, IP local, Gateway e IP pública
│   │   ├── latency_service.dart             # Latencia, jitter y pérdida de paquetes
│   │   ├── dns_benchmark_service.dart       # Benchmark de los 6 servidores DNS
│   │   ├── speed_test_service.dart          # Velocidad de descarga (Mbps) y ping bajo carga
│   │   ├── network_optimizer_service.dart   # Puntaje de salud (0-100), aptitud y recomendaciones
│   │   └── history_storage_service.dart     # Persistencia local de diagnósticos
│   ├── screens/
│   │   ├── home_screen.dart                 # Navegación de 4 pestañas
│   │   ├── overview_screen.dart             # Diagnóstico integral y recomendaciones
│   │   ├── latency_speed_screen.dart        # Velocímetro y gráfica sparkline RTT/Jitter
│   │   ├── dns_benchmark_screen.dart        # Ranking DNS y guía de configuración
│   │   └── history_tips_screen.dart         # Historial Antes/Después y checklist Wi-Fi
│   └── widgets/
│       ├── health_score_ring.dart           # Anillo animado 0-100
│       ├── latency_sparkline.dart           # Gráfica de latencia en tiempo real
│       └── speed_gauge.dart                 # Velocímetro semicircular Mbps
└── test/
    └── widget_test.dart                     # Pruebas de servicios y widgets
```

---

## Ejecución y pruebas

```bash
cd optimizar_red
flutter pub get

# Ejecutar en móvil o Web
flutter run
flutter run -d chrome

# Análisis, pruebas y compilación Web
flutter analyze
flutter test
flutter build web
```
