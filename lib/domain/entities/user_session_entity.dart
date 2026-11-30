import 'package:equatable/equatable.dart';

/// Entidad de dominio para el usuario autenticado mediante Spring Security y JWT (`LoginResponse`).
/// Incluye `clienteId` y `usuarioId` directamente desde `/auth/login`.
class UserAuthEntity extends Equatable {
  final String token;
  final String tipo;
  final int? clienteId;
  final int? usuarioId;
  final String correo;
  final String nombre;
  final bool is2faVerified;

  const UserAuthEntity({
    required this.token,
    this.tipo = 'Bearer',
    this.clienteId,
    this.usuarioId,
    required this.correo,
    required this.nombre,
    this.is2faVerified = false,
  });

  UserAuthEntity copyWith({
    String? token,
    String? tipo,
    int? clienteId,
    int? usuarioId,
    String? correo,
    String? nombre,
    bool? is2faVerified,
  }) {
    return UserAuthEntity(
      token: token ?? this.token,
      tipo: tipo ?? this.tipo,
      clienteId: clienteId ?? this.clienteId,
      usuarioId: usuarioId ?? this.usuarioId,
      correo: correo ?? this.correo,
      nombre: nombre ?? this.nombre,
      is2faVerified: is2faVerified ?? this.is2faVerified,
    );
  }

  Map<String, dynamic> toSessionMetaJson() => {
        'tipo': tipo,
        'clienteId': clienteId,
        'usuarioId': usuarioId,
        'correo': correo,
        'nombre': nombre,
      };

  factory UserAuthEntity.fromApiData(
    Map<String, dynamic> json, {
    bool is2faVerified = false,
  }) {
    return UserAuthEntity(
      token: json['token']?.toString() ?? '',
      tipo: json['tipo']?.toString() ?? 'Bearer',
      clienteId: _parseInt(json['clienteId']),
      usuarioId: _parseInt(json['usuarioId']),
      correo: json['correo']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? 'Usuario',
      is2faVerified: is2faVerified,
    );
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  @override
  List<Object?> get props => [
        token,
        tipo,
        clienteId,
        usuarioId,
        correo,
        nombre,
        is2faVerified,
      ];
}

/// Entidad de dominio que representa la sesión única activa en el servidor (`SesionResponse`).
class ActiveSessionEntity extends Equatable {
  final String sessionId;
  final int? usuarioId;
  final String correo;
  final String plataforma;
  final String? deviceInfo;
  final String? ipOrigen;
  final String estado;
  final DateTime? fechaCreacion;
  final DateTime? fechaExpiracion;
  final DateTime? ultimaActividad;
  final DateTime? fechaCierre;

  const ActiveSessionEntity({
    required this.sessionId,
    this.usuarioId,
    required this.correo,
    required this.plataforma,
    this.deviceInfo,
    this.ipOrigen,
    required this.estado,
    this.fechaCreacion,
    this.fechaExpiracion,
    this.ultimaActividad,
    this.fechaCierre,
  });

  bool get isActiva => estado.toUpperCase() == 'ACTIVA';

  factory ActiveSessionEntity.fromJson(Map<String, dynamic> json) {
    return ActiveSessionEntity(
      sessionId: json['sessionId']?.toString() ?? '',
      usuarioId: UserAuthEntity._parseInt(json['usuarioId']),
      correo: json['correo']?.toString() ?? '',
      plataforma: json['plataforma']?.toString() ?? 'WEB',
      deviceInfo: json['deviceInfo']?.toString(),
      ipOrigen: json['ipOrigen']?.toString(),
      estado: json['estado']?.toString() ?? 'ACTIVA',
      fechaCreacion: _parseDate(json['fechaCreacion']),
      fechaExpiracion: _parseDate(json['fechaExpiracion']),
      ultimaActividad: _parseDate(json['ultimaActividad']),
      fechaCierre: _parseDate(json['fechaCierre']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  @override
  List<Object?> get props => [
        sessionId,
        usuarioId,
        correo,
        plataforma,
        deviceInfo,
        ipOrigen,
        estado,
        fechaCreacion,
        fechaExpiracion,
        ultimaActividad,
        fechaCierre,
      ];
}

/// Entidad de dominio para un desafío de Segundo Factor 2FA (`GenerarOtpResponse`).
///
/// Soporta la validación dual implementada en el backend:
/// 1. Código OTP enviado por correo exclusivamente vía **Brevo** (`correoDestino`, `proveedorCorreo`, `enviadoPorCorreo`).
/// 2. Código TOTP RFC 6238 generado por **Google Authenticator** (`totpSecret`, `otpAuthUri`).
class OtpChallengeEntity extends Equatable {
  final String desafioId;
  final String proposito;
  final String? operacionId;
  final int expiraEnSegundos;
  final int maxIntentos;
  final String? codigoSimulado;
  final String? correoDestino;
  final String proveedorCorreo;
  final bool enviadoPorCorreo;
  final String? totpSecret;
  final String? otpAuthUri;
  final String mensaje;
  final DateTime createdAt;

  const OtpChallengeEntity({
    required this.desafioId,
    required this.proposito,
    this.operacionId,
    required this.expiraEnSegundos,
    required this.maxIntentos,
    this.codigoSimulado,
    this.correoDestino,
    this.proveedorCorreo = 'BREVO',
    this.enviadoPorCorreo = false,
    this.totpSecret,
    this.otpAuthUri,
    required this.mensaje,
    required this.createdAt,
  });

  DateTime get expiresAt => createdAt.add(Duration(seconds: expiraEnSegundos));

  bool isExpired([DateTime? now]) {
    final current = now ?? DateTime.now();
    return current.isAfter(expiresAt);
  }

  factory OtpChallengeEntity.fromJson(Map<String, dynamic> json) {
    return OtpChallengeEntity(
      desafioId: json['desafioId']?.toString() ?? '',
      proposito: json['proposito']?.toString() ?? 'LOGIN_2FA',
      operacionId: json['operacionId']?.toString(),
      expiraEnSegundos:
          int.tryParse(json['expiraEnSegundos']?.toString() ?? '300') ?? 300,
      maxIntentos: int.tryParse(json['maxIntentos']?.toString() ?? '3') ?? 3,
      codigoSimulado: json['codigoSimulado']?.toString(),
      correoDestino: json['correoDestino']?.toString(),
      proveedorCorreo: json['proveedorCorreo']?.toString() ?? 'BREVO',
      enviadoPorCorreo: json['enviadoPorCorreo'] == true,
      totpSecret: json['totpSecret']?.toString(),
      otpAuthUri: json['otpAuthUri']?.toString(),
      mensaje: json['mensaje']?.toString() ??
          'Desafío 2FA generado exitosamente (compatible con Brevo y Google Authenticator).',
      createdAt: DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        desafioId,
        proposito,
        operacionId,
        expiraEnSegundos,
        maxIntentos,
        codigoSimulado,
        correoDestino,
        proveedorCorreo,
        enviadoPorCorreo,
        totpSecret,
        otpAuthUri,
        mensaje,
      ];
}

/// Entidad de dominio para la respuesta de validación de un código OTP/TOTP (`ValidarOtpResponse`).
class OtpValidationEntity extends Equatable {
  final String desafioId;
  final bool valido;
  final String proposito;
  final String? operacionId;
  final String? authorizationToken;
  final String mensaje;

  const OtpValidationEntity({
    required this.desafioId,
    required this.valido,
    required this.proposito,
    this.operacionId,
    this.authorizationToken,
    required this.mensaje,
  });

  factory OtpValidationEntity.fromJson(Map<String, dynamic> json) {
    return OtpValidationEntity(
      desafioId: json['desafioId']?.toString() ?? '',
      valido: json['valido'] == true,
      proposito: json['proposito']?.toString() ?? '',
      operacionId: json['operacionId']?.toString(),
      authorizationToken: json['authorizationToken']?.toString(),
      mensaje: json['mensaje']?.toString() ?? 'Código 2FA validado con éxito.',
    );
  }

  @override
  List<Object?> get props => [
        desafioId,
        valido,
        proposito,
        operacionId,
        authorizationToken,
        mensaje,
      ];
}
