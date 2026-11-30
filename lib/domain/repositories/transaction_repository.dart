import '../entities/transaction_entity.dart';

/// Contrato de repositorio en la capa Domain para Procesamiento de Compras e Historial.
abstract class TransactionRepository {
  Future<PagoResultEntity> executePayment(PagoRequestParams params);

  Future<PagoResultEntity> checkTransactionStatus({
    required String folioOrIdempotencyKey,
  });

  Future<HistorialPageEntity> getSuccessfulHistory({
    int pagina = 0,
    int elementosPorPagina = 10,
    String? numeroCuenta,
    int? idServicio,
    bool onlySuccessful = true,
    DateTime? fechaInicio,
    DateTime? fechaFin,
  });

  Future<HistorialItemEntity> getTransactionDetail({
    required String folio,
  });

  /// Reenvía el comprobante digital de una transacción al correo del cliente mediante Brevo.
  Future<bool> resendReceiptEmail({
    required String folio,
    String? correo,
  });
}
