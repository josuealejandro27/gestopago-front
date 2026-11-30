import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

/// Opción de catálogo demográfico (Género, País/Nacionalidad, Estado Civil).
class CatalogOptionEntity extends Equatable {
  final int id;
  final String nombre;

  const CatalogOptionEntity({
    required this.id,
    required this.nombre,
  });

  factory CatalogOptionEntity.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : (int.tryParse(rawId?.toString() ?? '') ?? 0);
    final label =
        (json['nombre'] ?? json['tipo'] ?? json['descripcion'] ?? 'Opción $id')
            .toString();
    return CatalogOptionEntity(id: id, nombre: label);
  }

  @override
  List<Object?> get props => [id, nombre];
}

/// Entidad de dominio para un Cliente Bancario (`ClienteResponse`).
class ClienteEntity extends Equatable {
  final int id;
  final String nombre;
  final String? segundoNombre;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final DateTime? fechaNacimiento;
  final String curp;
  final String rfc;
  final String? genero;
  final String? nacionalidad;
  final String? estadoCivil;
  final String correo;
  final int? numeroTelefono;
  final String? calle;
  final String? colonia;
  final String? municipio;
  final String? estado;
  final String? cp;
  final String? pais;
  final String? ocupacion;
  final String? empresa;
  final double? ingresoMensual;
  final String? numeroCuenta;
  final double saldo;
  final bool cuentaBloqueada;
  final bool loginBloqueado;
  final bool activo;

  const ClienteEntity({
    required this.id,
    required this.nombre,
    this.segundoNombre,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    this.fechaNacimiento,
    required this.curp,
    required this.rfc,
    this.genero,
    this.nacionalidad,
    this.estadoCivil,
    required this.correo,
    this.numeroTelefono,
    this.calle,
    this.colonia,
    this.municipio,
    this.estado,
    this.cp,
    this.pais,
    this.ocupacion,
    this.empresa,
    this.ingresoMensual,
    this.numeroCuenta,
    this.saldo = 0.0,
    this.cuentaBloqueada = false,
    this.loginBloqueado = false,
    this.activo = true,
  });

  String get nombreCompleto {
    final parts = [
      nombre,
      if (segundoNombre != null && segundoNombre!.trim().isNotEmpty)
        segundoNombre!.trim(),
      apellidoPaterno,
      apellidoMaterno,
    ];
    return parts.join(' ');
  }

  factory ClienteEntity.fromJson(Map<String, dynamic> json) {
    return ClienteEntity(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      nombre: json['nombre']?.toString() ?? '',
      segundoNombre: json['segundoNombre']?.toString(),
      apellidoPaterno: json['apellidoPaterno']?.toString() ?? '',
      apellidoMaterno: json['apellidoMaterno']?.toString() ?? '',
      fechaNacimiento: json['fechaNacimiento'] != null
          ? DateTime.tryParse(json['fechaNacimiento'].toString())
          : null,
      curp: json['curp']?.toString() ?? '',
      rfc: json['rfc']?.toString() ?? '',
      genero: json['genero']?.toString(),
      nacionalidad: json['nacionalidad']?.toString(),
      estadoCivil: json['estadoCivil']?.toString(),
      correo: json['correo']?.toString() ?? '',
      numeroTelefono: json['numeroTelefono'] != null
          ? int.tryParse(json['numeroTelefono'].toString())
          : null,
      calle: json['calle']?.toString(),
      colonia: json['colonia']?.toString(),
      municipio: json['municipio']?.toString(),
      estado: json['estado']?.toString(),
      cp: json['cp']?.toString(),
      pais: json['pais']?.toString(),
      ocupacion: json['ocupacion']?.toString(),
      empresa: json['empresa']?.toString(),
      ingresoMensual: json['ingresoMensual'] != null
          ? double.tryParse(json['ingresoMensual'].toString())
          : null,
      numeroCuenta: json['numeroCuenta']?.toString(),
      saldo: double.tryParse(json['saldo']?.toString() ?? '0') ?? 0.0,
      cuentaBloqueada: json['cuentaBloqueada'] == true,
      loginBloqueado: json['loginBloqueado'] == true,
      activo: json['activo'] != false,
    );
  }

  @override
  List<Object?> get props => [
        id,
        nombre,
        segundoNombre,
        apellidoPaterno,
        apellidoMaterno,
        curp,
        rfc,
        correo,
        numeroCuenta,
        saldo,
        cuentaBloqueada,
        loginBloqueado,
        activo,
      ];
}

/// Entidad de dominio para una Cuenta Bancaria (`CuentaResponse`).
class CuentaBancariaEntity extends Equatable {
  final int id;
  final String numeroCuenta;
  final double saldo;
  final DateTime? fechaApertura;
  final String estatus;
  final int? clienteId;
  final String? nombreCliente;

  const CuentaBancariaEntity({
    required this.id,
    required this.numeroCuenta,
    required this.saldo,
    this.fechaApertura,
    required this.estatus,
    this.clienteId,
    this.nombreCliente,
  });

  bool get isActiva => estatus.toUpperCase() == 'ACTIVA';
  bool get isBloqueada => estatus.toUpperCase() == 'BLOQUEADA';
  bool get isCancelada => estatus.toUpperCase() == 'CANCELADA';

  /// Indica si el número de cuenta tiene exactamente 16 dígitos numéricos
  /// (requerido por `PagoRequest` en `/transacciones/pagar`).
  bool get is16NumericDigits => RegExp(r'^\d{16}$').hasMatch(numeroCuenta);

  String get numeroCuentaEnmascarado {
    if (numeroCuenta.length >= 8) {
      final ultimos4 = numeroCuenta.substring(numeroCuenta.length - 4);
      final primeros4 = numeroCuenta.substring(0, 4);
      return '$primeros4 •••• •••• $ultimos4';
    }
    return numeroCuenta;
  }

  factory CuentaBancariaEntity.fromJson(Map<String, dynamic> json) {
    return CuentaBancariaEntity(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      numeroCuenta: json['numeroCuenta']?.toString() ?? '',
      saldo: double.tryParse(json['saldo']?.toString() ?? '0') ?? 0.0,
      fechaApertura: json['fechaApertura'] != null
          ? DateTime.tryParse(json['fechaApertura'].toString())
          : null,
      estatus: json['estatus']?.toString() ?? 'ACTIVA',
      clienteId: json['clienteId'] != null
          ? int.tryParse(json['clienteId'].toString())
          : null,
      nombreCliente: json['nombreCliente']?.toString(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        numeroCuenta,
        saldo,
        fechaApertura,
        estatus,
        clienteId,
        nombreCliente,
      ];
}

/// Parámetros validados para registrar un nuevo cliente bancario (`POST /clientes/agregar`).
class ClienteRegistrationParams {
  final String nombre;
  final String? segundoNombre;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final DateTime fechaNacimiento;
  final String curp;
  final String rfc;
  final int generoId;
  final int nacionalidadId;
  final int estadoCivilId;
  final String correo;
  final int lada;
  final int numeroTelefono;
  final int? numeroTelefono2;
  final String calle;
  final int noExterior;
  final int? noInterior;
  final String colonia;
  final String municipio;
  final String estado;
  final int cp;
  final String pais;
  final String ocupacion;
  final String empresa;
  final double ingresoMensual;
  final double saldoInicial;
  final String password;

  const ClienteRegistrationParams({
    required this.nombre,
    this.segundoNombre,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    required this.fechaNacimiento,
    required this.curp,
    required this.rfc,
    required this.generoId,
    required this.nacionalidadId,
    required this.estadoCivilId,
    required this.correo,
    required this.lada,
    required this.numeroTelefono,
    this.numeroTelefono2,
    required this.calle,
    required this.noExterior,
    this.noInterior,
    required this.colonia,
    required this.municipio,
    required this.estado,
    required this.cp,
    required this.pais,
    required this.ocupacion,
    required this.empresa,
    required this.ingresoMensual,
    required this.saldoInicial,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'nombre': nombre.trim(),
      'apellidoPaterno': apellidoPaterno.trim(),
      'apellidoMaterno': apellidoMaterno.trim(),
      'fechaNacimiento': DateFormat('yyyy-MM-dd').format(fechaNacimiento),
      'curp': curp.trim().toUpperCase(),
      'rfc': rfc.trim().toUpperCase(),
      'generoId': generoId,
      'nacionalidadId': nacionalidadId,
      'estadoCivilId': estadoCivilId,
      'correo': correo.trim(),
      'lada': lada,
      'numeroTelefono': numeroTelefono,
      'calle': calle.trim(),
      'noExterior': noExterior,
      'colonia': colonia.trim(),
      'municipio': municipio.trim(),
      'estado': estado.trim(),
      'cp': cp,
      'pais': pais.trim(),
      'ocupacion': ocupacion.trim(),
      'empresa': empresa.trim(),
      'ingresoMensual': double.parse(ingresoMensual.toStringAsFixed(2)),
      'saldoInicial': double.parse(saldoInicial.toStringAsFixed(2)),
      'password': password,
    };

    if (segundoNombre != null && segundoNombre!.trim().isNotEmpty) {
      map['segundoNombre'] = segundoNombre!.trim();
    }
    if (numeroTelefono2 != null) {
      map['numeroTelefono2'] = numeroTelefono2;
    }
    if (noInterior != null) {
      map['noInterior'] = noInterior;
    }
    return map;
  }
}
