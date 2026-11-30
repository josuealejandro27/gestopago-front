/// Excepciones técnicas tipadas de la capa de datos e integración REST.
class AppException implements Exception {
  final String code;
  final String message;
  final int? statusCode;
  final Map<String, String>? fieldErrors;
  final dynamic rawData;

  const AppException({
    required this.code,
    required this.message,
    this.statusCode,
    this.fieldErrors,
    this.rawData,
  });

  @override
  String toString() => 'AppException(code: $code, status: $statusCode, message: $message)';
}

/// Error de validación (HTTP 400 - VALIDATION_ERROR) con detalle por campo.
class ValidationApiException extends AppException {
  const ValidationApiException({
    required super.message,
    super.code = 'VALIDATION_ERROR',
    super.statusCode = 400,
    super.fieldErrors,
  });
}

/// Error de autenticación o credenciales inválidas (HTTP 401).
class UnauthorizedApiException extends AppException {
  const UnauthorizedApiException({
    required super.message,
    super.code = 'UNAUTHORIZED',
    super.statusCode = 401,
  });
}

/// Excepción específica cuando la sesión fue invalidada remotamente
/// (por inicio de sesión en otro dispositivo) o expiró por tiempo/inactividad.
class SessionInvalidatedException extends AppException {
  const SessionInvalidatedException({
    super.message =
        'Tu sesión ha finalizado porque se inició sesión en otro dispositivo o expiró por inactividad.',
    super.code = 'SESION_INVALIDA',
    super.statusCode = 401,
  });
}

/// Error de permisos o bloqueo Anti-IDOR (HTTP 403).
class ForbiddenApiException extends AppException {
  const ForbiddenApiException({
    required super.message,
    super.code = 'FORBIDDEN',
    super.statusCode = 403,
  });
}

/// Conflicto de negocio o de idempotencia (HTTP 409 / HTTP 423).
class ConflictApiException extends AppException {
  const ConflictApiException({
    required super.message,
    super.code = 'CONFLICT',
    super.statusCode = 409,
    super.rawData,
  });
}

/// Rechazo de negocio en transacción financiera (HTTP 422).
class TransactionRejectedException extends AppException {
  const TransactionRejectedException({
    required super.message,
    super.code = 'TRANSACCION_RECHAZADA',
    super.statusCode = 422,
    super.rawData,
  });
}

/// Tiempo de espera agotado (HTTP 504 o SocketTimeout).
/// Importante: En operaciones de compra, un timeout NO significa necesariamente
/// que la operación haya fallado; queda en custodia y debe verificarse con `/transacciones/consultar`.
class TimeoutApiException extends AppException {
  const TimeoutApiException({
    super.message =
        'Tiempo de espera agotado al comunicar con el servidor. Si realizaste una compra, verifica su estado antes de reintentar.',
    super.code = 'TIMEOUT',
    super.statusCode = 504,
    super.rawData,
  });
}

/// Error de red o interrupción de conexión.
class NetworkApiException extends AppException {
  const NetworkApiException({
    super.message =
        'No fue posible establecer conexión con el servidor. Verifica tu conexión a internet o la URL del backend.',
    super.code = 'ERROR_COMUNICACION',
    super.statusCode,
  });
}
