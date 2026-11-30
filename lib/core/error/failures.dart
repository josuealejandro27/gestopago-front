import 'package:equatable/equatable.dart';

/// Representación de fallos de negocio en la capa Domain (Clean Architecture).
abstract class Failure extends Equatable {
  final String code;
  final String message;
  final Map<String, String>? fieldErrors;

  const Failure({
    required this.code,
    required this.message,
    this.fieldErrors,
  });

  @override
  List<Object?> get props => [code, message, fieldErrors];
}

class ServerFailure extends Failure {
  const ServerFailure({
    required super.code,
    required super.message,
    super.fieldErrors,
  });
}

class ValidationFailure extends Failure {
  const ValidationFailure({
    required super.message,
    super.code = 'VALIDATION_ERROR',
    super.fieldErrors,
  });
}

class SessionExpiredFailure extends Failure {
  const SessionExpiredFailure({
    super.code = 'SESION_INVALIDA',
    super.message =
        'La sesión actual dejó de estar autorizada porque ingresaste desde otro dispositivo o expiró.',
  });
}

class NetworkFailure extends Failure {
  const NetworkFailure({
    super.code = 'ERROR_COMUNICACION',
    super.message =
        'Error de comunicación con el servidor. Verifica tu conexión de red.',
  });
}

class TimeoutFailure extends Failure {
  const TimeoutFailure({
    super.code = 'TIMEOUT',
    super.message =
        'Tiempo de espera agotado. La operación puede seguir en custodia del proveedor.',
  });
}
