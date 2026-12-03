import 'package:equatable/equatable.dart';

/// Entidad de dominio que representa un producto oficial del catálogo GestoPago (`ProductoDTO`).
class ProductEntity extends Equatable {
  final int idProducto;
  final String producto;
  final String servicio;
  final double precio;
  final int idServicio;
  final int? idCatTipoServicio;
  final int? tipoFront;
  final String tipoReferencia;
  final String? legend;
  final bool hasDigitoVerificador;
  final bool showAyuda;
  final String? upc;
  final bool activo;
  final String logoUrl;
  final String? referenceImageUrl;

  const ProductEntity({
    required this.idProducto,
    required this.producto,
    required this.servicio,
    required this.precio,
    required this.idServicio,
    this.idCatTipoServicio,
    this.tipoFront,
    this.tipoReferencia = 'a',
    this.legend,
    this.hasDigitoVerificador = false,
    this.showAyuda = false,
    this.upc,
    this.activo = true,
    required this.logoUrl,
    this.referenceImageUrl,
  });

  /// Disponible para compra si está activo en el catálogo oficial de MongoDB.
  bool get isDisponible => activo;

  /// Etiqueta descriptiva del tipo de referencia esperada para este producto.
  String get etiquetaTipoReferencia {
    final t = tipoReferencia.trim().toLowerCase();
    if (t == 't' || t == 'telefono') {
      return 'Número Telefónico (10 dígitos)';
    }
    if (t == 'n' || t == 'numerica') {
      return 'Referencia Numérica (4 a 40 dígitos)';
    }
    return 'Referencia de Servicio / Contrato';
  }

  /// Ayuda contextual para el campo de referencia en la compra.
  String get hintReferencia {
    final t = tipoReferencia.trim().toLowerCase();
    if (t == 't' || t == 'telefono') {
      return 'Ej. 5512345678 (10 dígitos sin espacios)';
    }
    if (t == 'n' || t == 'numerica') {
      return 'Ej. 987654321012 (solo números)';
    }
    return 'Ej. REF-2026-001 (4 a 100 caracteres)';
  }

  /// Longitud mínima requerida para referencias de pago de servicios (solo números).
  int get serviceReferenceMinLength => 15;

  /// Longitud máxima adaptativa según la categoría/nombre del servicio (entre 15 y 36 dígitos).
  int get serviceReferenceMaxLength {
    final text = '$servicio $producto'.toLowerCase();
    if (text.contains('cfe') ||
        text.contains('luz') ||
        text.contains('electric')) {
      return 30;
    }
    if (text.contains('agua') ||
        text.contains('sacmex') ||
        text.contains('siapa') ||
        text.contains('japac') ||
        text.contains('interapas') ||
        text.contains('cespt') ||
        text.contains('sadm')) {
      return 25;
    }
    if (text.contains('gas') ||
        text.contains('naturgy') ||
        text.contains('engie')) {
      return 28;
    }
    if (text.contains('izzi') ||
        text.contains('totalplay') ||
        text.contains('sky') ||
        text.contains('dish') ||
        text.contains('megacable') ||
        text.contains('telmex') ||
        text.contains('cable') ||
        text.contains('internet') ||
        text.contains('infinitum')) {
      return 32;
    }
    return 36;
  }

  /// Etiqueta descriptiva para la referencia de pago de servicios según el servicio.
  String get serviceReferenceLabel {
    final text = '$servicio $producto'.toLowerCase();
    final maxLen = serviceReferenceMaxLength;
    if (text.contains('cfe') ||
        text.contains('luz') ||
        text.contains('electric')) {
      return 'Referencia de Luz / CFE (15 a $maxLen dígitos)';
    }
    if (text.contains('agua') ||
        text.contains('sacmex') ||
        text.contains('siapa') ||
        text.contains('japac') ||
        text.contains('interapas') ||
        text.contains('cespt') ||
        text.contains('sadm')) {
      return 'Referencia de Agua (15 a $maxLen dígitos)';
    }
    if (text.contains('gas') ||
        text.contains('naturgy') ||
        text.contains('engie')) {
      return 'Referencia de Gas (15 a $maxLen dígitos)';
    }
    if (text.contains('izzi') ||
        text.contains('totalplay') ||
        text.contains('sky') ||
        text.contains('dish') ||
        text.contains('megacable') ||
        text.contains('telmex') ||
        text.contains('cable') ||
        text.contains('internet') ||
        text.contains('infinitum')) {
      return 'Referencia de Internet / TV (15 a $maxLen dígitos)';
    }
    return 'Referencia de $servicio (15 a $maxLen dígitos)';
  }

  /// Ayuda contextual para la referencia de pago de servicios (solo números).
  String get serviceReferenceHint =>
      'Solo números (mín. $serviceReferenceMinLength, máx. $serviceReferenceMaxLength dígitos)';

  /// Indicador operativo `bandera` requerido en `PagoRequest`.
  String get banderaOperativa {
    final t = tipoReferencia.trim().toUpperCase();
    if (t.isNotEmpty) return t[0];
    return 'T';
  }

  /// Categoría legible basada en `idCatTipoServicio` o `servicio`.
  String get categoriaServicio {
    if (servicio.trim().isNotEmpty) {
      return servicio.trim();
    }
    return 'Servicio $idServicio';
  }

  /// Indica si el producto corresponde a una recarga de tiempo aire o telefonía móvil.
  bool get isRecargaTelefonica {
    final t = tipoReferencia.trim().toLowerCase();
    final s = servicio.trim().toLowerCase();
    final p = producto.trim().toLowerCase();
    return t == 't' ||
        t == 'telefono' ||
        p.contains('recarga') ||
        p.contains('tiempo aire') ||
        s.contains('telcel') ||
        s.contains('movistar') ||
        s.contains('at&t') ||
        s.contains('att') ||
        s.contains('unefon') ||
        s.contains('bait') ||
        s.contains('virgin') ||
        s.contains('oui') ||
        s.contains('telefonia') ||
        s.contains('telefonía');
  }

  /// Retorna el operador normalizado para filtrado rápido.
  String get operadorTelefonico {
    final s = '$servicio $producto'.toLowerCase();
    if (s.contains('telcel')) return 'Telcel';
    if (s.contains('movistar')) return 'Movistar';
    if (s.contains('at&t') || s.contains('att')) return 'AT&T';
    if (s.contains('unefon')) return 'Unefon';
    if (s.contains('bait')) return 'Bait';
    if (s.contains('virgin')) return 'Virgin Mobile';
    if (s.contains('oui')) return 'Oui';
    return servicio.trim().isNotEmpty ? servicio.trim() : 'Otro';
  }

  factory ProductEntity.fromJson(Map<String, dynamic> json) {
    final idServicio =
        _parseInt(json['idservicio'] ?? json['idServicio']) ?? 0;
    final idProducto =
        _parseInt(json['idproducto'] ?? json['idProducto']) ?? 0;
    final rawLogo = (json['logourl'] ?? json['logoUrl'] ?? '').toString().trim();
    final resolvedLogo = rawLogo.isNotEmpty
        ? rawLogo
        : 'https://gestopago.portalventas.net/logos/$idServicio.png';

    final rawNombre =
        (json['producto'] ?? json['nombreProducto'] ?? '').toString().trim();
    final rawServicio = (json['servicio'] ?? '').toString().trim();

    return ProductEntity(
      idProducto: idProducto,
      producto: rawNombre.isNotEmpty
          ? rawNombre
          : (rawServicio.isNotEmpty ? rawServicio : 'Producto #$idProducto'),
      servicio:
          rawServicio.isNotEmpty ? rawServicio : 'Servicio #$idServicio',
      precio: double.tryParse(json['precio']?.toString() ?? '0') ?? 0.0,
      idServicio: idServicio,
      idCatTipoServicio:
          _parseInt(json['idcattiposervicio'] ?? json['idCatTipoServicio']),
      tipoFront: _parseInt(json['tipofront'] ?? json['tipoFront']),
      tipoReferencia:
          (json['tiporeferencia'] ?? json['tipoReferencia'] ?? 'a')
              .toString()
              .trim(),
      legend: json['legend']?.toString(),
      hasDigitoVerificador:
          (json['hasdigitoverificador'] ?? json['hasDigitoVerificador']) ==
              true,
      showAyuda: (json['showayuda'] ?? json['showAyuda']) == true,
      upc: json['upc']?.toString(),
      activo: json['activo'] != false,
      logoUrl: resolvedLogo,
      referenceImageUrl: json['referenceImageUrl']?.toString() ??
          json['referenceimageurl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'idproducto': idProducto,
        'producto': producto,
        'servicio': servicio,
        'precio': precio,
        'idservicio': idServicio,
        'idcattiposervicio': idCatTipoServicio,
        'tipofront': tipoFront,
        'tiporeferencia': tipoReferencia,
        'legend': legend,
        'hasdigitoverificador': hasDigitoVerificador,
        'showayuda': showAyuda,
        'upc': upc,
        'activo': activo,
        'logourl': logoUrl,
        'referenceImageUrl': referenceImageUrl,
      };

  static int? _parseInt(dynamic val) {
    if (val == null) return null;
    if (val is int) return val;
    return int.tryParse(val.toString());
  }

  @override
  List<Object?> get props => [
        idProducto,
        producto,
        servicio,
        precio,
        idServicio,
        tipoReferencia,
        upc,
        activo,
        logoUrl,
        referenceImageUrl,
      ];
}

/// Snapshot completo del catálogo devuelto por `/catalogo/productos` (`CatalogoCacheResponseDTO`).
class CatalogSnapshotEntity extends Equatable {
  final int total;
  final DateTime? fechaActualizacion;
  final List<ProductEntity> productos;

  const CatalogSnapshotEntity({
    required this.total,
    this.fechaActualizacion,
    required this.productos,
  });

  factory CatalogSnapshotEntity.fromJson(Map<String, dynamic> json) {
    final rawList = json['productos'];
    final items = <ProductEntity>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          items.add(ProductEntity.fromJson(item));
        }
      }
    }
    return CatalogSnapshotEntity(
      total: int.tryParse(json['total']?.toString() ?? '') ?? items.length,
      fechaActualizacion: json['fechaActualizacion'] != null
          ? DateTime.tryParse(json['fechaActualizacion'].toString())
          : null,
      productos: items,
    );
  }

  @override
  List<Object?> get props => [total, fechaActualizacion, productos];
}
