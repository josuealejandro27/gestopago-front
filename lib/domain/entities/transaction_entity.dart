import 'package:equatable/equatable.dart';

/// Estados posibles de una transacción financiera en el backend (`EstadoTransaccion`).
enum TransactionOutcomeStatus {
  exitosa,
  rechazada,
  timeout,
  enProceso,
  revertida,
  errorComunicacion;

  static TransactionOutcomeStatus fromBackendString(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'EXITOSA':
      case 'APROBADA':
        return TransactionOutcomeStatus.exitosa;
      case 'RECHAZADA':
        return TransactionOutcomeStatus.rechazada;
      case 'TIMEOUT':
        return TransactionOutcomeStatus.timeout;
      case 'EN_PROCESO':
      case 'INICIADA':
        return TransactionOutcomeStatus.enProceso;
      case 'REVERTIDA':
        return TransactionOutcomeStatus.revertida;
      default:
        return TransactionOutcomeStatus.rechazada;
    }
  }
}

/// Parámetros de solicitud de pago (`PagoRequest` hacia `POST /transacciones/pagar`).
class PagoRequestParams extends Equatable {
  final String numeroCuenta;
  final int idServicio;
  final int idProducto;
  final double monto;
  final int idDistribuidor;
  final String referencia;
  final String bandera;
  final String pin;
  final String? upc;
  final String idempotencyKey;
  final String? otpAuthToken;
  final String? otpDesafioId;

  const PagoRequestParams({
    required this.numeroCuenta,
    required this.idServicio,
    required this.idProducto,
    required this.monto,
    required this.idDistribuidor,
    required this.referencia,
    required this.bandera,
    required this.pin,
    this.upc,
    required this.idempotencyKey,
    this.otpAuthToken,
    this.otpDesafioId,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'numeroCuenta': numeroCuenta.trim(),
      'idServicio': idServicio,
      'idProducto': idProducto,
      'monto': double.parse(monto.toStringAsFixed(2)),
      'idDistribuidor': idDistribuidor,
      'referencia': referencia.trim(),
      'bandera': bandera.trim().isNotEmpty ? bandera.trim() : 'T',
      'pin': pin,
      'idempotencyKey': idempotencyKey.trim(),
    };
    if (upc != null && upc!.trim().isNotEmpty) {
      map['upc'] = upc!.trim();
    }
    if (otpAuthToken != null && otpAuthToken!.trim().isNotEmpty) {
      map['otpAuthToken'] = otpAuthToken!.trim();
    }
    if (otpDesafioId != null && otpDesafioId!.trim().isNotEmpty) {
      map['otpDesafioId'] = otpDesafioId!.trim();
    }
    return map;
  }

  @override
  List<Object?> get props => [
        numeroCuenta,
        idServicio,
        idProducto,
        monto,
        idDistribuidor,
        referencia,
        bandera,
        upc,
        idempotencyKey,
        otpAuthToken,
        otpDesafioId,
      ];
}

/// Sanitiza respuestas y mensajes técnicos del proveedor para mostrar un texto limpio y amigable.
/// Si el mensaje contiene el marcador '(-1)', trunca cualquier contenido técnico posterior,
/// asegurando que solo muestre hasta '(-1)' y eliminando URLs, trazas Feign o códigos HTTP.
String sanitizeProviderMessage(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return 'Operación procesada';
  }
  String msg = raw.trim();

  // Si contiene el marcador (-1), dejar únicamente hasta (-1)
  final idxMenosUno = msg.indexOf('(-1)');
  if (idxMenosUno != -1) {
    return msg.substring(0, idxMenosUno + 4).trim();
  }

  // Cortar trazas técnicas de Feign / HTTP / URLs / corchetes
  final techMarkers = [
    ': [',
    ' during [',
    ' [POST]',
    ' [GET]',
    'http://',
    'https://',
    'FeignException',
    'GestoPagoTxClient',
  ];
  for (final marker in techMarkers) {
    final pos = msg.indexOf(marker);
    if (pos != -1) {
      msg = msg.substring(0, pos).trim();
    }
  }

  if (msg.endsWith(':')) {
    msg = msg.substring(0, msg.length - 1).trim();
  }

  return msg.isNotEmpty
      ? msg
      : 'No se pudo completar el pago con el proveedor Gestopago (-1)';
}

/// Resultado de procesamiento o consulta de compra (`PagoResponse`).
class PagoResultEntity extends Equatable {
  final String folio;
  final String idempotencyKey;
  final String numeroCuenta;
  final double monto;
  final TransactionOutcomeStatus estado;
  final String estadoRaw;
  final String? codigoRespuestaProveedor;
  final String? mensajeProveedor;
  final String? folioProveedor;
  final double? saldoRestante;
  final DateTime? fechaTransaccion;

  // Campos extendidos del Recibo / Comprobante oficial
  final String? tituloRecibo;
  final String? cuentaCargoEnmascarada;
  final String moneda;
  final String? nombreServicio;
  final String? nombreProducto;
  final String? logoUrl;
  final String? referencia;
  final String? upc;
  final String? autorizacion;
  final String? respuestaProveedor;
  final DateTime? fechaEnvio;
  final DateTime? fecha;
  final bool reciboEnviadoPorCorreo;
  final String? correoNotificacion;

  const PagoResultEntity({
    required this.folio,
    required this.idempotencyKey,
    required this.numeroCuenta,
    required this.monto,
    required this.estado,
    required this.estadoRaw,
    this.codigoRespuestaProveedor,
    this.mensajeProveedor,
    this.folioProveedor,
    this.saldoRestante,
    this.fechaTransaccion,
    this.tituloRecibo,
    this.cuentaCargoEnmascarada,
    this.moneda = 'MXN',
    this.nombreServicio,
    this.nombreProducto,
    this.logoUrl,
    this.referencia,
    this.upc,
    this.autorizacion,
    this.respuestaProveedor,
    this.fechaEnvio,
    this.fecha,
    this.reciboEnviadoPorCorreo = false,
    this.correoNotificacion,
  });

  bool get isExitosa => estado == TransactionOutcomeStatus.exitosa;
  bool get isTimeout => estado == TransactionOutcomeStatus.timeout;
  bool get isRechazada =>
      estado == TransactionOutcomeStatus.rechazada ||
      estado == TransactionOutcomeStatus.revertida;

  factory PagoResultEntity.fromJson(Map<String, dynamic> json) {
    final estadoStr = (json['estado']?.toString() ?? 'RECHAZADA').toUpperCase();
    final acc = json['numeroCuenta']?.toString() ?? '';
    final maskedAcc = json['cuentaCargoEnmascarada']?.toString() ??
        (acc.length >= 4 ? '************${acc.substring(acc.length - 4)}' : acc);
    final authVal = json['autorizacion']?.toString() ??
        json['folioProveedor']?.toString() ??
        (estadoStr == 'EXITOSA' ? 'GP-AUTORIZADO' : '-1');
    final respProv = sanitizeProviderMessage(json['respuestaProveedor']?.toString() ??
        json['mensajeProveedor']?.toString() ??
        'Sin respuesta del proveedor');

    final fEnvio = json['fechaEnvio'] != null
        ? DateTime.tryParse(json['fechaEnvio'].toString())
        : null;
    final f = json['fecha'] != null
        ? DateTime.tryParse(json['fecha'].toString())
        : (json['fechaTransaccion'] != null
            ? DateTime.tryParse(json['fechaTransaccion'].toString())
            : fEnvio);

    return PagoResultEntity(
      folio: json['folio']?.toString() ?? '',
      idempotencyKey: json['idempotencyKey']?.toString() ?? '',
      numeroCuenta: acc,
      monto: double.tryParse(json['monto']?.toString() ?? '0') ?? 0.0,
      estado: TransactionOutcomeStatus.fromBackendString(estadoStr),
      estadoRaw: estadoStr,
      codigoRespuestaProveedor: json['codigoRespuestaProveedor']?.toString(),
      mensajeProveedor: json['mensajeProveedor']?.toString(),
      folioProveedor: json['folioProveedor']?.toString() ?? authVal,
      saldoRestante: json['saldoRestante'] != null
          ? double.tryParse(json['saldoRestante'].toString())
          : null,
      fechaTransaccion: f ?? DateTime.now(),
      tituloRecibo: json['tituloRecibo']?.toString() ??
          (estadoStr == 'EXITOSA'
              ? 'PAGO EXITOSO'
              : (estadoStr == 'TIMEOUT' ? 'PAGO EN CUSTODIA' : 'PAGO RECHAZADO')),
      cuentaCargoEnmascarada: maskedAcc,
      moneda: json['moneda']?.toString() ?? 'MXN',
      nombreServicio: json['nombreServicio']?.toString(),
      nombreProducto: json['nombreProducto']?.toString(),
      logoUrl: json['logoUrl']?.toString(),
      referencia: json['referencia']?.toString(),
      upc: json['upc']?.toString(),
      autorizacion: authVal,
      respuestaProveedor: respProv,
      fechaEnvio: fEnvio,
      fecha: f,
      reciboEnviadoPorCorreo: json['reciboEnviadoPorCorreo'] == true ||
          json['reciboEnviadoPorCorreo']?.toString() == 'true',
      correoNotificacion: json['correoNotificacion']?.toString(),
    );
  }

  ComprobanteReciboEntity toComprobanteRecibo({
    String? fallbackServiceName,
    String? fallbackProductName,
    String? fallbackLogoUrl,
    String? fallbackReference,
    String? fallbackUpc,
  }) {
    return ComprobanteReciboEntity(
      tituloRecibo: tituloRecibo ??
          (isExitosa
              ? 'PAGO EXITOSO'
              : (isTimeout ? 'PAGO EN CUSTODIA' : 'PAGO RECHAZADO')),
      folio: folio,
      numeroCuenta: numeroCuenta,
      cuentaCargoEnmascarada: cuentaCargoEnmascarada ??
          (numeroCuenta.length >= 4
              ? '************${numeroCuenta.substring(numeroCuenta.length - 4)}'
              : numeroCuenta),
      monto: monto,
      moneda: moneda,
      estado: estadoRaw,
      nombreServicio: nombreServicio ?? fallbackServiceName ?? 'Servicio GestoPago',
      nombreProducto: nombreProducto ?? fallbackProductName ?? 'Operación de Pago',
      logoUrl: logoUrl ?? fallbackLogoUrl ?? '',
      referencia: referencia ?? fallbackReference ?? 'N/A',
      upc: (upc != null && upc!.isNotEmpty) ? upc! : (fallbackUpc ?? 'N/A'),
      autorizacion: autorizacion ?? folioProveedor ?? (isExitosa ? 'GP-AUTORIZADO' : '-1'),
      codigoRespuestaProveedor: codigoRespuestaProveedor ?? '-1',
      respuestaProveedor: sanitizeProviderMessage(respuestaProveedor ?? mensajeProveedor ?? 'Sin comentarios'),
      mensajeProveedor: sanitizeProviderMessage(mensajeProveedor ?? respuestaProveedor ?? ''),
      fechaEnvio: fechaEnvio ?? fechaTransaccion,
      fecha: fecha ?? fechaTransaccion,
      saldoRestante: saldoRestante,
      reciboEnviadoPorCorreo: reciboEnviadoPorCorreo,
      correoNotificacion: correoNotificacion,
    );
  }

  @override
  List<Object?> get props => [
        folio,
        idempotencyKey,
        numeroCuenta,
        monto,
        estado,
        estadoRaw,
        codigoRespuestaProveedor,
        mensajeProveedor,
        folioProveedor,
        saldoRestante,
        fechaTransaccion,
        tituloRecibo,
        cuentaCargoEnmascarada,
        moneda,
        nombreServicio,
        nombreProducto,
        logoUrl,
        referencia,
        upc,
        autorizacion,
        respuestaProveedor,
        fechaEnvio,
        fecha,
        reciboEnviadoPorCorreo,
        correoNotificacion,
      ];
}

/// Entidad formal del Recibo / Comprobante de Operación Comercial GestoPago
/// compartida para pagos finalizados y visualización en Historial.
class ComprobanteReciboEntity extends Equatable {
  final String tituloRecibo;
  final String folio;
  final String numeroCuenta;
  final String cuentaCargoEnmascarada;
  final double monto;
  final String moneda;
  final String estado;
  final String nombreServicio;
  final String nombreProducto;
  final String logoUrl;
  final String referencia;
  final String upc;
  final String autorizacion;
  final String codigoRespuestaProveedor;
  final String respuestaProveedor;
  final String mensajeProveedor;
  final DateTime? fechaEnvio;
  final DateTime? fecha;
  final double? saldoRestante;
  final bool reciboEnviadoPorCorreo;
  final String? correoNotificacion;

  const ComprobanteReciboEntity({
    required this.tituloRecibo,
    required this.folio,
    required this.numeroCuenta,
    required this.cuentaCargoEnmascarada,
    required this.monto,
    required this.moneda,
    required this.estado,
    required this.nombreServicio,
    required this.nombreProducto,
    required this.logoUrl,
    required this.referencia,
    required this.upc,
    required this.autorizacion,
    required this.codigoRespuestaProveedor,
    required this.respuestaProveedor,
    required this.mensajeProveedor,
    this.fechaEnvio,
    this.fecha,
    this.saldoRestante,
    this.reciboEnviadoPorCorreo = false,
    this.correoNotificacion,
  });

  bool get isExitosa =>
      estado.toUpperCase() == 'EXITOSA' || estado.toUpperCase() == 'APROBADA';
  bool get isRechazada =>
      estado.toUpperCase() == 'RECHAZADA' ||
      estado.toUpperCase() == 'REVERTIDA' ||
      autorizacion == '-1' ||
      codigoRespuestaProveedor == '-1';
  bool get isTimeout => estado.toUpperCase() == 'TIMEOUT';

  factory ComprobanteReciboEntity.fromJson(Map<String, dynamic> json) {
    final estadoStr = (json['estado']?.toString() ?? 'RECHAZADA').toUpperCase();
    final acc = json['numeroCuenta']?.toString() ?? '';
    final masked = json['cuentaCargoEnmascarada']?.toString() ??
        (acc.length >= 4 ? '************${acc.substring(acc.length - 4)}' : acc);
    final authVal = json['autorizacion']?.toString() ??
        json['folioProveedor']?.toString() ??
        (estadoStr == 'EXITOSA' ? 'GP-AUTORIZADO' : '-1');

    final fEnvio = json['fechaEnvio'] != null
        ? DateTime.tryParse(json['fechaEnvio'].toString())
        : null;
    final f = json['fecha'] != null
        ? DateTime.tryParse(json['fecha'].toString())
        : (json['fechaTransaccion'] != null
            ? DateTime.tryParse(json['fechaTransaccion'].toString())
            : (json['fechaCreacion'] != null
                ? DateTime.tryParse(json['fechaCreacion'].toString())
                : fEnvio));

    return ComprobanteReciboEntity(
      tituloRecibo: json['tituloRecibo']?.toString() ??
          (estadoStr == 'EXITOSA'
              ? 'PAGO EXITOSO'
              : (estadoStr == 'TIMEOUT' ? 'PAGO EN CUSTODIA' : 'PAGO RECHAZADO')),
      folio: json['folio']?.toString() ?? '',
      numeroCuenta: acc,
      cuentaCargoEnmascarada: masked,
      monto: double.tryParse(json['monto']?.toString() ?? '0') ?? 0.0,
      moneda: json['moneda']?.toString() ?? 'MXN',
      estado: estadoStr,
      nombreServicio: json['nombreServicio']?.toString() ?? 'Servicio GestoPago',
      nombreProducto: json['nombreProducto']?.toString() ?? 'Producto',
      logoUrl: json['logoUrl']?.toString() ?? '',
      referencia: json['referencia']?.toString() ?? '',
      upc: json['upc']?.toString() ?? 'N/A',
      autorizacion: authVal,
      codigoRespuestaProveedor: json['codigoRespuestaProveedor']?.toString() ?? '-1',
      respuestaProveedor: json['respuestaProveedor']?.toString() ??
          json['mensajeProveedor']?.toString() ??
          'Sin observaciones del proveedor',
      mensajeProveedor: json['mensajeProveedor']?.toString() ?? '',
      fechaEnvio: fEnvio,
      fecha: f,
      saldoRestante: json['saldoRestante'] != null
          ? double.tryParse(json['saldoRestante'].toString())
          : null,
      reciboEnviadoPorCorreo: json['reciboEnviadoPorCorreo'] == true ||
          json['reciboEnviadoPorCorreo']?.toString() == 'true',
      correoNotificacion: json['correoNotificacion']?.toString(),
    );
  }

  @override
  List<Object?> get props => [
        tituloRecibo,
        folio,
        numeroCuenta,
        cuentaCargoEnmascarada,
        monto,
        moneda,
        estado,
        nombreServicio,
        nombreProducto,
        logoUrl,
        referencia,
        upc,
        autorizacion,
        codigoRespuestaProveedor,
        respuestaProveedor,
        mensajeProveedor,
        fechaEnvio,
        fecha,
        saldoRestante,
        reciboEnviadoPorCorreo,
        correoNotificacion,
      ];
}

/// Elemento del historial de compras exitosas (`TransaccionHistorialDTO`).
class HistorialItemEntity extends Equatable {
  final String folio;
  final String idempotencyKey;
  final String numeroCuenta;
  final double monto;
  final String tipoOperacion;
  final String estado;
  final int idServicio;
  final String nombreServicio;
  final int idProducto;
  final String nombreProducto;
  final String logoUrl;
  final String referencia;
  final String? folioProveedor;
  final String? codigoRespuestaProveedor;
  final String? mensajeProveedor;
  final DateTime? fechaCreacion;

  // Atributos de Comprobante / Recibo
  final String? tituloRecibo;
  final String? cuentaCargoEnmascarada;
  final String moneda;
  final String? upc;
  final String? autorizacion;
  final String? respuestaProveedor;
  final DateTime? fechaEnvio;
  final DateTime? fecha;
  final bool reciboEnviadoPorCorreo;
  final String? correoNotificacion;

  const HistorialItemEntity({
    required this.folio,
    required this.idempotencyKey,
    required this.numeroCuenta,
    required this.monto,
    required this.tipoOperacion,
    required this.estado,
    required this.idServicio,
    required this.nombreServicio,
    required this.idProducto,
    required this.nombreProducto,
    required this.logoUrl,
    required this.referencia,
    this.folioProveedor,
    this.codigoRespuestaProveedor,
    this.mensajeProveedor,
    this.fechaCreacion,
    this.tituloRecibo,
    this.cuentaCargoEnmascarada,
    this.moneda = 'MXN',
    this.upc,
    this.autorizacion,
    this.respuestaProveedor,
    this.fechaEnvio,
    this.fecha,
    this.reciboEnviadoPorCorreo = false,
    this.correoNotificacion,
  });

  bool get isExitosa =>
      estado.toUpperCase() == 'EXITOSA' || estado.toUpperCase() == 'APROBADA';

  factory HistorialItemEntity.fromJson(Map<String, dynamic> json) {
    final idServ = int.tryParse(json['idServicio']?.toString() ?? '0') ?? 0;
    final rawLogo = json['logoUrl']?.toString() ?? '';
    final acc = json['numeroCuenta']?.toString() ?? '';
    final masked = json['cuentaCargoEnmascarada']?.toString() ??
        (acc.length >= 4 ? '************${acc.substring(acc.length - 4)}' : acc);
    final authVal = json['autorizacion']?.toString() ??
        json['folioProveedor']?.toString();
    final fEnvio = json['fechaEnvio'] != null
        ? DateTime.tryParse(json['fechaEnvio'].toString())
        : null;
    final f = json['fecha'] != null
        ? DateTime.tryParse(json['fecha'].toString())
        : (json['fechaCreacion'] != null
            ? DateTime.tryParse(json['fechaCreacion'].toString())
            : fEnvio);

    return HistorialItemEntity(
      folio: json['folio']?.toString() ?? '',
      idempotencyKey: json['idempotencyKey']?.toString() ?? '',
      numeroCuenta: acc,
      monto: double.tryParse(json['monto']?.toString() ?? '0') ?? 0.0,
      tipoOperacion: json['tipoOperacion']?.toString() ?? 'PAGO_SERVICIO',
      estado: json['estado']?.toString() ?? 'EXITOSA',
      idServicio: idServ,
      nombreServicio:
          json['nombreServicio']?.toString() ?? 'Servicio #$idServ',
      idProducto: int.tryParse(json['idProducto']?.toString() ?? '0') ?? 0,
      nombreProducto: json['nombreProducto']?.toString() ?? 'Producto',
      logoUrl: rawLogo.isNotEmpty
          ? rawLogo
          : 'https://gestopago.portalventas.net/logos/$idServ.png',
      referencia: json['referencia']?.toString() ?? '',
      folioProveedor: json['folioProveedor']?.toString() ?? authVal,
      codigoRespuestaProveedor: json['codigoRespuestaProveedor']?.toString(),
      mensajeProveedor: json['mensajeProveedor']?.toString(),
      fechaCreacion: json['fechaCreacion'] != null
          ? DateTime.tryParse(json['fechaCreacion'].toString())
          : f,
      tituloRecibo: json['tituloRecibo']?.toString(),
      cuentaCargoEnmascarada: masked,
      moneda: json['moneda']?.toString() ?? 'MXN',
      upc: json['upc']?.toString(),
      autorizacion: authVal,
      respuestaProveedor: sanitizeProviderMessage(json['respuestaProveedor']?.toString() ??
          json['mensajeProveedor']?.toString()),
      fechaEnvio: fEnvio,
      fecha: f,
      reciboEnviadoPorCorreo: json['reciboEnviadoPorCorreo'] == true ||
          json['reciboEnviadoPorCorreo']?.toString() == 'true',
      correoNotificacion: json['correoNotificacion']?.toString(),
    );
  }

  ComprobanteReciboEntity toComprobanteRecibo() {
    final estadoStr = estado.toUpperCase();
    return ComprobanteReciboEntity(
      tituloRecibo: tituloRecibo ??
          (estadoStr == 'EXITOSA' ? 'PAGO EXITOSO' : 'PAGO RECHAZADO'),
      folio: folio,
      numeroCuenta: numeroCuenta,
      cuentaCargoEnmascarada: cuentaCargoEnmascarada ??
          (numeroCuenta.length >= 4
              ? '************${numeroCuenta.substring(numeroCuenta.length - 4)}'
              : numeroCuenta),
      monto: monto,
      moneda: moneda,
      estado: estadoStr,
      nombreServicio: nombreServicio,
      nombreProducto: nombreProducto,
      logoUrl: logoUrl,
      referencia: referencia,
      upc: upc ?? 'N/A',
      autorizacion: autorizacion ?? folioProveedor ?? (estadoStr == 'EXITOSA' ? 'GP-AUTORIZADO' : '-1'),
      codigoRespuestaProveedor: codigoRespuestaProveedor ?? (estadoStr == 'EXITOSA' ? '00' : '-1'),
      respuestaProveedor: sanitizeProviderMessage(respuestaProveedor ?? mensajeProveedor ?? 'Operación registrada'),
      mensajeProveedor: sanitizeProviderMessage(mensajeProveedor ?? ''),
      fechaEnvio: fechaEnvio ?? fechaCreacion,
      fecha: fecha ?? fechaCreacion,
      reciboEnviadoPorCorreo: reciboEnviadoPorCorreo,
      correoNotificacion: correoNotificacion,
    );
  }

  @override
  List<Object?> get props => [
        folio,
        idempotencyKey,
        numeroCuenta,
        monto,
        estado,
        idServicio,
        idProducto,
        referencia,
        folioProveedor,
        fechaCreacion,
        reciboEnviadoPorCorreo,
        correoNotificacion,
      ];
}

/// Respuesta paginada del historial de compras (`HistorialPaginadoResponse`).
class HistorialPageEntity extends Equatable {
  final int paginaActual;
  final int totalPaginas;
  final int totalElementos;
  final int elementosPorPagina;
  final List<HistorialItemEntity> transacciones;

  const HistorialPageEntity({
    required this.paginaActual,
    required this.totalPaginas,
    required this.totalElementos,
    required this.elementosPorPagina,
    required this.transacciones,
  });

  factory HistorialPageEntity.fromJson(Map<String, dynamic> json) {
    final rawList = json['transacciones'];
    final items = <HistorialItemEntity>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          items.add(HistorialItemEntity.fromJson(item));
        }
      }
    }
    return HistorialPageEntity(
      paginaActual: int.tryParse(json['paginaActual']?.toString() ?? '0') ?? 0,
      totalPaginas: int.tryParse(json['totalPaginas']?.toString() ?? '0') ?? 0,
      totalElementos:
          int.tryParse(json['totalElementos']?.toString() ?? '0') ?? 0,
      elementosPorPagina:
          int.tryParse(json['elementosPorPagina']?.toString() ?? '10') ?? 10,
      transacciones: items,
    );
  }

  @override
  List<Object?> get props => [
        paginaActual,
        totalPaginas,
        totalElementos,
        elementosPorPagina,
        transacciones,
      ];
}
