import '../../core/error/exceptions.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/dio_client.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/transaction_repository.dart';

/// Implementación del repositorio de Procesamiento de Compras e Historial de Operaciones.
class TransactionRepositoryImpl implements TransactionRepository {
  final DioClient dioClient;

  const TransactionRepositoryImpl({required this.dioClient});

  @override
  Future<PagoResultEntity> executePayment(PagoRequestParams params) async {
    try {
      final response = await dioClient.post(
        ApiEndpoints.transaccionesPagar,
        body: params.toJson(),
        extraHeaders: {
          'X-Idempotency-Key': params.idempotencyKey.trim(),
        },
      );

      final data = response['data'];
      if (data is Map<String, dynamic>) {
        return PagoResultEntity.fromJson(data);
      }
      throw const AppException(
        code: 'RESPUESTA_PAGO_INVALIDA',
        message: 'El servidor no devolvió los detalles de la transacción.',
      );
    } on TransactionRejectedException catch (e) {
      // HTTP 422 devuelve el objeto PagoResponse dentro de `data` con estado RECHAZADA
      if (e.rawData is Map<String, dynamic>) {
        return PagoResultEntity.fromJson(e.rawData as Map<String, dynamic>);
      }
      rethrow;
    } on TimeoutApiException catch (e) {
      // HTTP 504 devuelve el objeto PagoResponse dentro de `data` con estado TIMEOUT
      if (e.rawData is Map<String, dynamic>) {
        return PagoResultEntity.fromJson(e.rawData as Map<String, dynamic>);
      }
      rethrow;
    }
  }

  @override
  Future<PagoResultEntity> checkTransactionStatus({
    required String folioOrIdempotencyKey,
  }) async {
    final response = await dioClient.post(
      ApiEndpoints.transaccionesConsultar,
      body: {
        'folio': folioOrIdempotencyKey.trim(),
      },
    );

    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return PagoResultEntity.fromJson(data);
    }
    throw const AppException(
      code: 'TRANSACCION_NO_ENCONTRADA',
      message: 'No se encontró información de la transacción solicitada.',
    );
  }

  @override
  Future<HistorialPageEntity> getSuccessfulHistory({
    int pagina = 0,
    int elementosPorPagina = 10,
    String? numeroCuenta,
    int? idServicio,
    bool onlySuccessful = true,
    DateTime? fechaInicio,
    DateTime? fechaFin,
  }) async {
    final body = <String, dynamic>{
      if (onlySuccessful) 'estado': 'EXITOSA',
      'pagina': pagina < 0 ? 0 : pagina,
      'elementosPorPagina': elementosPorPagina.clamp(1, 100),
    };

    if (numeroCuenta != null && numeroCuenta.trim().length == 16) {
      body['numeroCuenta'] = numeroCuenta.trim();
    }
    if (idServicio != null && idServicio > 0) {
      body['idServicio'] = idServicio;
    }
    if (fechaInicio != null) {
      body['fechaInicio'] = fechaInicio.toIso8601String();
    }
    if (fechaFin != null) {
      body['fechaFin'] = fechaFin.toIso8601String();
    }

    final response = await dioClient.post(
      ApiEndpoints.historialConsultar,
      body: body,
    );

    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return HistorialPageEntity.fromJson(data);
    }
    return const HistorialPageEntity(
      paginaActual: 0,
      totalPaginas: 0,
      totalElementos: 0,
      elementosPorPagina: 10,
      transacciones: [],
    );
  }

  @override
  Future<HistorialItemEntity> getTransactionDetail({
    required String folio,
  }) async {
    final response = await dioClient.post(
      ApiEndpoints.historialDetalle,
      body: {
        'folio': folio.trim(),
      },
    );

    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return HistorialItemEntity.fromJson(data);
    }
    throw const AppException(
      code: 'DETALLE_NO_ENCONTRADO',
      message: 'No fue posible obtener el detalle de la operación.',
    );
  }

  @override
  Future<bool> resendReceiptEmail({
    required String folio,
    String? correo,
  }) async {
    final body = <String, dynamic>{
      'folio': folio.trim(),
    };
    if (correo != null && correo.trim().isNotEmpty) {
      body['correo'] = correo.trim();
    }

    final response = await dioClient.post(
      ApiEndpoints.transaccionesReenviarRecibo,
      body: body,
    );

    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return data['reciboEnviadoPorCorreo'] == true ||
          data['reciboEnviadoPorCorreo']?.toString() == 'true';
    }
    return true;
  }
}
