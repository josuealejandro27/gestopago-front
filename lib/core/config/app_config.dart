import 'package:flutter/foundation.dart';

/// Configuración centralizada de ambientes (Desarrollo, Pruebas y Producción)
/// para la aplicación Web y Móvil en Flutter.
///
/// Soporta inyección en tiempo de compilación mediante `--dart-define`:
/// - `--dart-define=API_BASE_URL=https://tu-backend.onrender.com`
/// - `--dart-define=APP_ENV=production`
/// - `--dart-define=GESTOPAGO_DISTRIBUIDOR_ID=83`
///
/// Además permite actualizar la URL en tiempo de ejecución desde el panel
/// de configuración del servidor mientras el backend sigue en ajuste.
class AppConfig extends ChangeNotifier {
  static const String _compileTimeBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const String compileTimeEnvironment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const int _compileTimeDistribuidorId = int.fromEnvironment(
    'GESTOPAGO_DISTRIBUIDOR_ID',
    defaultValue: 83,
  );

  static const int connectTimeoutMs = 50000;
  static const int receiveTimeoutMs = 50000;
  static const int sendTimeoutMs = 30000;

  /// Tiempo de vida de la caché en memoria del catálogo (5 minutos)
  /// para evitar solicitudes HTTP repetitivas innecesarias.
  static const Duration catalogCacheTtl = Duration(minutes: 5);

  String _baseUrl;
  int _distribuidorId;
  final bool _enforceHttpsInProd;

  AppConfig({
    String? initialBaseUrl,
    int? initialDistribuidorId,
    bool enforceHttpsInProd = false,
  })  : _baseUrl = _normalizeUrl(
          initialBaseUrl != null &&
                  initialBaseUrl.trim().isNotEmpty &&
                  !initialBaseUrl.contains('localhost') &&
                  !initialBaseUrl.contains('127.0.0.1')
              ? initialBaseUrl
              : (_compileTimeBaseUrl.isNotEmpty
                  ? _compileTimeBaseUrl
                  : defaultPlatformBaseUrl),
        ),
        _distribuidorId = initialDistribuidorId ?? _compileTimeDistribuidorId,
        _enforceHttpsInProd =
            enforceHttpsInProd || compileTimeEnvironment == 'production';

  /// URL oficial del backend Spring Boot desplegado en Render.
  static const String renderPublicUrl = 'https://prueba-gestopago.onrender.com';

  static String get defaultPlatformBaseUrl {
    return renderPublicUrl;
  }

  /// Identificador de plataforma reportado al backend para control de sesión única.
  static String get platformIdentifier {
    if (kIsWeb) {
      return 'FLUTTER_WEB';
    }
    return 'FLUTTER_MOBILE';
  }

  /// Descripción legible del dispositivo/plataforma actual.
  static String get deviceDescription {
    if (kIsWeb) {
      return 'Navegador Web (Flutter Web Responsivo)';
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Dispositivo Android (Flutter Móvil)';
      case TargetPlatform.iOS:
        return 'Dispositivo iOS (Flutter Móvil)';
      case TargetPlatform.windows:
        return 'Cliente Escritorio Windows (Flutter)';
      case TargetPlatform.macOS:
        return 'Cliente Escritorio macOS (Flutter)';
      case TargetPlatform.linux:
        return 'Cliente Escritorio Linux (Flutter)';
      default:
        return 'Dispositivo Flutter Multiplataforma';
    }
  }

  String get baseUrl => _baseUrl;
  int get distribuidorId => _distribuidorId;
  bool get isProduction => _enforceHttpsInProd;

  /// Actualiza la URL del servidor backend y el ID de distribuidor en caliente.
  void updateServerConfig({
    required String newBaseUrl,
    int? newDistribuidorId,
  }) {
    final normalized = _normalizeUrl(newBaseUrl);
    if (_enforceHttpsInProd &&
        !normalized.startsWith('https://') &&
        !normalized.contains('localhost') &&
        !normalized.contains('127.0.0.1') &&
        !normalized.contains('10.0.2.2')) {
      throw ArgumentError(
        'En ambiente de producción solo se permite comunicación segura mediante HTTPS.',
      );
    }
    _baseUrl = normalized;
    if (newDistribuidorId != null && newDistribuidorId > 0) {
      _distribuidorId = newDistribuidorId;
    }
    notifyListeners();
  }

  static String _normalizeUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return defaultPlatformBaseUrl;
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
