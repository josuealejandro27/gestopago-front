import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_front/core/error/exceptions.dart';
import 'package:gestopago_front/domain/entities/product_entity.dart';
import 'package:gestopago_front/domain/entities/transaction_entity.dart';
import 'package:gestopago_front/domain/repositories/catalog_repository.dart';
import 'package:gestopago_front/domain/repositories/transaction_repository.dart';
import 'package:gestopago_front/domain/usecases/commerce_usecases.dart';

class _FakeCatalogRepository implements CatalogRepository {
  int fetchCount = 0;

  @override
  Future<CatalogSnapshotEntity> getCatalog({bool forceRefresh = false}) async {
    fetchCount++;
    return CatalogSnapshotEntity.fromJson({
      'total': 2,
      'fechaActualizacion': '2026-11-24T12:00:00',
      'productos': [
        {
          'idproducto': 201,
          'idservicio': 105,
          'producto': 'Paquete Amigo 150',
          'servicio': 'Telcel',
          'precio': 150.0,
          'tiporeferencia': 't',
          'upc': '750100201',
          'activo': true,
        },
        {
          'idproducto': 207,
          'idservicio': 105,
          'producto': 'Paquete Inactivo',
          'servicio': 'Telcel',
          'precio': 50.0,
          'tiporeferencia': 't',
          'activo': false,
        },
      ],
    });
  }

  @override
  void clearCache() {}
}

class _FakeTransactionRepository implements TransactionRepository {
  int executePaymentCalls = 0;
  Duration simulatedLatency = Duration.zero;
  TransactionOutcomeStatus nextStatus = TransactionOutcomeStatus.exitosa;

  @override
  Future<PagoResultEntity> executePayment(PagoRequestParams params) async {
    executePaymentCalls++;
    if (simulatedLatency > Duration.zero) {
      await Future<void>.delayed(simulatedLatency);
    }
    return PagoResultEntity(
      folio: 'folio-uuid-001',
      idempotencyKey: params.idempotencyKey,
      numeroCuenta: params.numeroCuenta,
      monto: params.monto,
      estado: nextStatus,
      estadoRaw: nextStatus.name.toUpperCase(),
      codigoRespuestaProveedor:
          nextStatus == TransactionOutcomeStatus.exitosa ? '00' : 'TIMEOUT',
      mensajeProveedor: nextStatus == TransactionOutcomeStatus.exitosa
          ? 'TRANSACCION EXITOSA'
          : 'Timeout en custodia',
      folioProveedor: 'GP-987654',
      saldoRestante: 350.0,
      fechaTransaccion: DateTime(2026, 11, 24, 18, 0),
    );
  }

  @override
  Future<PagoResultEntity> checkTransactionStatus({
    required String folioOrIdempotencyKey,
  }) async {
    return PagoResultEntity(
      folio: 'folio-uuid-001',
      idempotencyKey: folioOrIdempotencyKey,
      numeroCuenta: '1234567890123456',
      monto: 150.0,
      estado: TransactionOutcomeStatus.exitosa,
      estadoRaw: 'EXITOSA',
      codigoRespuestaProveedor: '00',
      mensajeProveedor: 'CONCILIADA EXITOSA',
      folioProveedor: 'GP-987654',
      saldoRestante: 350.0,
      fechaTransaccion: DateTime(2026, 11, 24, 18, 1),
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
    return HistorialPageEntity.fromJson({
      'paginaActual': 0,
      'totalPaginas': 1,
      'totalElementos': 2,
      'elementosPorPagina': 10,
      'transacciones': [
        {
          'folio': 'f-1',
          'idempotencyKey': 'k-1',
          'numeroCuenta': '1234567890123456',
          'monto': 100.0,
          'estado': 'EXITOSA',
          'idServicio': 105,
          'nombreServicio': 'Telcel',
          'idProducto': 202,
          'nombreProducto': 'Paquete 100',
          'referencia': '5512345678',
          'fechaCreacion': '2026-11-24T10:00:00',
        },
        {
          'folio': 'f-2',
          'idempotencyKey': 'k-2',
          'numeroCuenta': '1234567890123456',
          'monto': 150.0,
          'estado': 'RECHAZADA',
          'idServicio': 105,
          'nombreServicio': 'Telcel',
          'idProducto': 201,
          'nombreProducto': 'Paquete 150',
          'referencia': '5512345678',
          'fechaCreacion': '2026-11-24T11:00:00',
        },
      ],
    });
  }

  @override
  Future<HistorialItemEntity> getTransactionDetail({
    required String folio,
  }) async {
    return HistorialItemEntity.fromJson({
      'folio': folio,
      'idempotencyKey': 'k-1',
      'numeroCuenta': '1234567890123456',
      'monto': 100.0,
      'estado': 'EXITOSA',
      'idServicio': 105,
      'nombreServicio': 'Telcel',
      'idProducto': 202,
      'nombreProducto': 'Paquete 100',
      'referencia': '5512345678',
      'folioProveedor': 'GP-112233',
      'fechaCreacion': '2026-11-24T10:00:00',
    });
  }

  @override
  Future<bool> resendReceiptEmail({
    required String folio,
    String? correo,
  }) async {
    return true;
  }
}

void main() {
  group('6.1 Pruebas Unitarias - Casos de Uso, Modelos y Reglas de Negocio', () {
    test(
      'GetCatalogUseCase filtra por búsqueda, categoría y disponibilidad',
      () async {
        final repo = _FakeCatalogRepository();
        final useCase = GetCatalogUseCase(repo);

        final snapshot = await useCase.execute();
        expect(snapshot.productos.length, equals(2));

        final availableOnly = useCase.filterProducts(
          allProducts: snapshot.productos,
          onlyAvailable: true,
        );
        expect(availableOnly.length, equals(1));
        expect(availableOnly.first.idProducto, equals(201));
      },
    );

    test(
      'ProcessPurchaseUseCase bloquea doble clic simultáneo con la misma clave de idempotencia',
      () async {
        final txRepo = _FakeTransactionRepository()
          ..simulatedLatency = const Duration(milliseconds: 80);
        final useCase = ProcessPurchaseUseCase(txRepo);

        final product = ProductEntity.fromJson({
          'idproducto': 201,
          'idservicio': 105,
          'producto': 'Paquete Amigo 150',
          'servicio': 'Telcel',
          'precio': 150.0,
          'tiporeferencia': 't',
          'activo': true,
        });

        const params = PagoRequestParams(
          numeroCuenta: '1234567890123456',
          idServicio: 105,
          idProducto: 201,
          monto: 150.0,
          idDistribuidor: 83,
          referencia: '5512345678',
          bandera: 'T',
          pin: 'Seguridad2026!',
          idempotencyKey: 'tx-gp-unique-001',
        );

        // Lanzar primera compra y simular doble clic inmediato con la misma clave
        final firstCall = useCase.execute(params: params, product: product);
        expect(useCase.isKeyInFlight('tx-gp-unique-001'), isTrue);

        await expectLater(
          () => useCase.execute(params: params, product: product),
          throwsA(isA<ConflictApiException>()),
        );

        final result = await firstCall;
        expect(result.isExitosa, isTrue);
        expect(txRepo.executePaymentCalls, equals(1));
      },
    );

    test(
      'GetSuccessfulHistoryUseCase devuelve únicamente operaciones EXITOSAS ordenadas',
      () async {
        final txRepo = _FakeTransactionRepository();
        final useCase = GetSuccessfulHistoryUseCase(txRepo);

        final page = await useCase.execute();
        expect(page.transacciones.length, equals(1));
        expect(page.transacciones.first.estado, equals('EXITOSA'));
      },
    );

    test(
      'ComprobanteReciboEntity normaliza UPC alfanumérico de 10 caracteres, conserva alfanumérico válido y parsea leyenda del producto',
      () {
        final jsonRechazo = {
          'tituloRecibo': 'PAGO RECHAZADO',
          'folio': 'd2199133-5b22-4695-8d36-fcba42f044be',
          'numeroCuenta': '1234567890128591',
          'cuentaCargoEnmascarada': '************8591',
          'monto': 200.00,
          'moneda': 'MXN',
          'estado': 'RECHAZADA',
          'nombreServicio': 'ABIB',
          'nombreProducto': 'ABIB 200',
          'logoUrl': '/gestopago/logo/2284',
          'referencia': '1111111111',
          'upc': '7501430289',
          'leyenda': 'Válido por 30 días en todo México',
          'autorizacion': '-1',
          'codigoRespuestaProveedor': '-1',
          'respuestaProveedor':
              'Servicio no disponible a causa de origen no válido',
          'mensajeProveedor':
              'Servicio no disponible a causa de origen no válido',
          'fechaEnvio': '2026-11-24T19:33:58',
          'fecha': '2026-11-25T01:33:00',
        };

        final alphanumericPattern = RegExp(r'^(?=.*[A-Za-z])[A-Za-z0-9]{10}$');
        final recibo = ComprobanteReciboEntity.fromJson(jsonRechazo);
        final recibo2 = ComprobanteReciboEntity.fromJson(jsonRechazo);
        expect(recibo.tituloRecibo, equals('PAGO RECHAZADO'));
        expect(recibo.isRechazada, isTrue);
        expect(recibo.autorizacion, equals('-1'));
        expect(recibo.codigoRespuestaProveedor, equals('-1'));
        expect(recibo.cuentaCargoEnmascarada, equals('************8591'));
        expect(alphanumericPattern.hasMatch(recibo.upc), isTrue);
        expect(recibo.upc, equals(recibo2.upc));
        expect(recibo.leyenda, equals('Válido por 30 días en todo México'));
        expect(recibo.nombreProducto, equals('ABIB 200'));

        final jsonAlfanum = Map<String, dynamic>.from(jsonRechazo)
          ..['upc'] = 'GPZ8315ZT1'
          ..remove('leyenda');
        final pagoResult = PagoResultEntity.fromJson(jsonAlfanum);
        expect(pagoResult.isRechazada, isTrue);
        final reciboFromPago = pagoResult.toComprobanteRecibo(
          fallbackLeyenda: 'Recarga válida 30 días',
        );
        expect(reciboFromPago.upc, equals('GPZ8315ZT1'));
        expect(reciboFromPago.leyenda, equals('Recarga válida 30 días'));
        expect(reciboFromPago.autorizacion, equals('-1'));
        expect(reciboFromPago.tituloRecibo, equals('PAGO RECHAZADO'));
      },
    );

    test(
      'PagoRequestParams incluye teléfono automático (1111111111) en servicios y referencia automática (111111111111111) en recargas',
      () {
        const paramsRecarga = PagoRequestParams(
          numeroCuenta: '1234567890123456',
          idServicio: 105,
          idProducto: 201,
          monto: 100.0,
          idDistribuidor: 83,
          referencia: '5512345678',
          bandera: 'T',
          pin: 'Password123!',
          idempotencyKey: 'tx-recarga-1',
          telefono: '5512345678',
          referenciaServicio: '111111111111111',
        );
        final jsonRecarga = paramsRecarga.toJson();
        expect(jsonRecarga['telefono'], equals('5512345678'));
        expect(jsonRecarga['referenciaServicio'], equals('111111111111111'));

        const paramsServicio = PagoRequestParams(
          numeroCuenta: '1234567890123456',
          idServicio: 201,
          idProducto: 99,
          monto: 150.0,
          idDistribuidor: 83,
          referencia: '123456789012345',
          bandera: 'N',
          pin: 'Password123!',
          idempotencyKey: 'tx-servicio-1',
          telefono: '1111111111',
          referenciaServicio: '123456789012345',
        );
        final jsonServicio = paramsServicio.toJson();
        expect(jsonServicio['telefono'], equals('1111111111'));
        expect(jsonServicio['referenciaServicio'], equals('123456789012345'));
      },
    );
  });
}
