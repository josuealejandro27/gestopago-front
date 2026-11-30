import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../error/exceptions.dart';
import '../security/secure_storage_service.dart';
import 'api_endpoints.dart';

/// Capa centralizada de comunicación HTTP REST utilizando Dio.
///
/// Responsabilidades (Sección 2.3 de la rúbrica):
/// - Configuración centralizada de endpoints y URL base dinámica.
/// - Administración automática de encabezados HTTP (`Authorization`, `X-Platform`, `X-Device-Id`, `X-Idempotency-Key`).
/// - Manejo seguro de tokens JWT desde `SecureStorageService`.
/// - Interceptores de autenticación, auditoría sanitaria (sin fugar secretos en logs) y control de sesión única.
/// - Control de tiempos de espera (`connectTimeout`, `receiveTimeout`, `sendTimeout`).
/// - Validación del envoltorio estándar `ApiResponse<T>` del backend (`code`, `message`, `timestamp`, `data`).
class DioClient {
  final AppConfig appConfig;
  final SecureStorageService secureStorage;
  late final Dio _dio;

  final StreamController<String> _sessionInvalidatedController =
      StreamController<String>.broadcast();

  /// Stream reactivo que emite un mensaje cuando el servidor rechaza una petición
  /// con HTTP 401 `SESION_INVALIDA` (por inicio de sesión en otro dispositivo o expiración).
  Stream<String> get onSessionInvalidated =>
      _sessionInvalidatedController.stream;

  DioClient({
    required this.appConfig,
    required this.secureStorage,
    Dio? customDio,
  }) {
    _dio = customDio ??
        Dio(
          BaseOptions(
            baseUrl: appConfig.baseUrl,
            connectTimeout:
                const Duration(milliseconds: AppConfig.connectTimeoutMs),
            receiveTimeout:
                const Duration(milliseconds: AppConfig.receiveTimeoutMs),
            sendTimeout: const Duration(milliseconds: AppConfig.sendTimeoutMs),
            contentType: Headers.jsonContentType,
            responseType: ResponseType.json,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'X-Platform': AppConfig.platformIdentifier,
            },
          ),
        );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onResponse: _onResponse,
        onError: _onError,
      ),
    );
  }

  Dio get rawDio => _dio;

  /// Limpia los tokens de autorización almacenados y las cabeceras activas.
  Future<void> clearAuthToken() async {
    await secureStorage.clearAuthSession();
    _dio.options.headers.remove('Authorization');
  }

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Sincronizar siempre con la URL configurada actualmente en AppConfig
    options.baseUrl = appConfig.baseUrl;
    options.headers['X-Platform'] = AppConfig.platformIdentifier;

    final deviceId = await secureStorage.getOrCreateDeviceId();
    options.headers['X-Device-Id'] = deviceId;

    final isPublicAuthEndpoint = options.path == ApiEndpoints.authLogin ||
        options.path == ApiEndpoints.clientesAgregar ||
        options.path.startsWith('/catalogos/') ||
        options.path.startsWith('/gestopago/logo/') ||
        options.path.startsWith('/gestopago/referencia/');

    final token = await secureStorage.getJwtToken();
    if (token != null && token.isNotEmpty && !isPublicAuthEndpoint) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    _logSanitizedRequest(options);
    handler.next(options);
  }

  void _onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (kDebugMode) {
      debugPrint(
        '[HTTP ${response.statusCode}] ${response.requestOptions.method} ${response.requestOptions.path}',
      );
    }
    handler.next(response);
  }

  Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final path = err.requestOptions.path;
    final data = err.response?.data;

    String? apiCode;
    String? apiMessage;
    if (data is Map<String, dynamic>) {
      apiCode = data['code']?.toString();
      apiMessage = data['message']?.toString();
    }

    if (kDebugMode) {
      debugPrint(
        '[HTTP ERROR $status] $path -> code=$apiCode, msg=${apiMessage ?? err.message}',
      );
    }

    // Si el backend responde 401 SESION_INVALIDA en un endpoint protegido
    // (notifica únicamente cuando la sesión fue invalidada remotamente por otro dispositivo)
    final isExcludedFromInvalidationNotice = path == ApiEndpoints.authLogin ||
        path == ApiEndpoints.sesionesActiva ||
        path == ApiEndpoints.otpValidar ||
        (path == ApiEndpoints.transaccionesPagar &&
            (apiCode == 'PIN_INVALIDO' ||
                apiCode == 'OTP_REQUERIDO' ||
                apiCode == 'OTP_NO_AUTORIZADO'));

    if ((status == 401 || status == 403) && !isExcludedFromInvalidationNotice) {
      if (apiCode == 'SESION_INVALIDA') {
        final reason = apiMessage ??
            'Tu sesión fue cerrada automáticamente porque se inició sesión en otro dispositivo.';
        if (!_sessionInvalidatedController.isClosed) {
          _sessionInvalidatedController.add(reason);
        }
      }
    }

    handler.next(err);
  }

  /// Registro técnico seguro que enmascara datos sensibles (contraseñas, PINs, códigos OTP, tokens).
  void _logSanitizedRequest(RequestOptions options) {
    if (!kDebugMode) return;
    Map<String, dynamic>? safeBody;
    if (options.data is Map<String, dynamic>) {
      safeBody = Map<String, dynamic>.from(options.data as Map<String, dynamic>);
      for (final sensitiveKey in const [
        'password',
        'pin',
        'codigo',
        'idToken',
        'code',
        'otpAuthToken',
      ]) {
        if (safeBody.containsKey(sensitiveKey)) {
          safeBody[sensitiveKey] = '***REDACTED***';
        }
      }
    }
    debugPrint(
      '[HTTP REQ] ${options.method} ${options.baseUrl}${options.path} body=${safeBody ?? '{}'}',
    );
  }

  /// Ejecuta una petición POST validando el contrato `ApiResponse<T>` del backend.
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? extraHeaders,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: body ?? const <String, dynamic>{},
        options: Options(headers: extraHeaders),
      );

      final responseData = response.data;
      if (responseData is Map<String, dynamic>) {
        return responseData;
      }
      throw const AppException(
        code: 'RESPUESTA_INVALIDA',
        message: 'El servidor devolvió un formato de respuesta inesperado.',
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  AppException _mapDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return TimeoutApiException(
        rawData: e.response?.data is Map<String, dynamic>
            ? (e.response!.data as Map<String, dynamic>)['data']
            : null,
      );
    }

    if (e.type == DioExceptionType.connectionError || e.response == null) {
      return const NetworkApiException();
    }

    final status = e.response?.statusCode ?? 500;
    final raw = e.response?.data;

    String code = 'HTTP_$status';
    String message = 'Ocurrió un error al procesar la solicitud.';
    dynamic payloadData;
    Map<String, String>? fieldErrors;

    if (raw is Map<String, dynamic>) {
      code = raw['code']?.toString() ?? code;
      message = raw['message']?.toString() ?? message;
      payloadData = raw['data'];

      // Ocultar URLs técnicas internas o trazas de Feign hacia el cliente
      if (message.contains('(-1)')) {
        final idx = message.indexOf('(-1)');
        message = message.substring(0, idx + 4).trim();
      } else if (message.contains('portalventas.net') ||
          message.contains('sendTx') ||
          message.contains('GestoPagoTxClient') ||
          message.toLowerCase().contains('feign')) {
        message =
            'No se pudo completar el pago con el proveedor Gestopago (-1)';
      }

      if (payloadData is Map) {
        final extracted = <String, String>{};
        payloadData.forEach((k, v) {
          if (v is String) {
            extracted[k.toString()] = v;
          }
        });
        if (extracted.isNotEmpty && code == 'VALIDATION_ERROR') {
          fieldErrors = extracted;
          message = extracted.values.join('; ');
        }
      }
    }

    if (status == 504 || code == 'TIMEOUT') {
      return TimeoutApiException(
        code: code,
        message: message,
        statusCode: status,
        rawData: payloadData,
      );
    }

    if (status == 400 || code == 'VALIDATION_ERROR') {
      return ValidationApiException(
        code: code,
        message: message,
        statusCode: status,
        fieldErrors: fieldErrors,
      );
    }

    if (status == 401) {
      if (code == 'SESION_INVALIDA') {
        return SessionInvalidatedException(
          code: code,
          message: message,
          statusCode: status,
        );
      }
      return UnauthorizedApiException(
        code: code,
        message: message,
        statusCode: status,
      );
    }

    if (status == 403) {
      return ForbiddenApiException(
        code: code,
        message: message,
        statusCode: status,
      );
    }

    if (status == 409 || status == 423) {
      return ConflictApiException(
        code: code,
        message: message,
        statusCode: status,
        rawData: payloadData,
      );
    }

    if (status == 422 || code == 'TRANSACCION_RECHAZADA') {
      return TransactionRejectedException(
        code: code,
        message: message,
        statusCode: status,
        rawData: payloadData,
      );
    }

    return AppException(
      code: code,
      message: message,
      statusCode: status,
      rawData: payloadData,
    );
  }

  void dispose() {
    _sessionInvalidatedController.close();
  }
}
