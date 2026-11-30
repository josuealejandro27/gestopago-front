import '../../core/error/exceptions.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/dio_client.dart';
import '../../core/security/secure_storage_service.dart';
import '../../domain/entities/user_session_entity.dart';
import '../../domain/repositories/auth_session_repository.dart';

/// Implementación del repositorio de Autenticación Spring Security + JWT,
/// 2FA Dual (Correo Exclusivo Brevo + Google Authenticator TOTP) y Sesiones Únicas.
class AuthSessionRepositoryImpl implements AuthSessionRepository {
  final DioClient dioClient;
  final SecureStorageService secureStorage;

  const AuthSessionRepositoryImpl({
    required this.dioClient,
    required this.secureStorage,
  });

  @override
  Future<UserAuthEntity> login({
    required String correo,
    required String password,
  }) async {
    final response = await dioClient.post(
      ApiEndpoints.authLogin,
      body: {
        'correo': correo.trim(),
        'password': password,
      },
    );

    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const AppException(
        code: 'AUTH_DATA_ERROR',
        message: 'El servidor no devolvió los datos de autenticación.',
      );
    }

    final user = UserAuthEntity.fromApiData(data, is2faVerified: false);
    if (user.token.isEmpty) {
      throw const AppException(
        code: 'TOKEN_VACIO',
        message: 'El servidor no emitió un token JWT válido.',
      );
    }

    await secureStorage.saveJwtToken(user.token);
    await secureStorage.set2faVerified(false);
    await secureStorage.saveUserSessionMeta(user.toSessionMetaJson());
    return user;
  }

  @override
  Future<OtpChallengeEntity> generateOtp({
    required String proposito,
    String? operacionId,
    double? monto,
  }) async {
    final body = <String, dynamic>{
      'proposito': proposito.trim().toUpperCase(),
    };
    if (operacionId != null && operacionId.trim().isNotEmpty) {
      body['operacionId'] = operacionId.trim();
    }
    if (monto != null) {
      body['monto'] = double.parse(monto.toStringAsFixed(2));
    }

    final response = await dioClient.post(
      ApiEndpoints.otpGenerar,
      body: body,
    );

    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const AppException(
        code: 'OTP_DATA_ERROR',
        message: 'No se recibió la información del desafío 2FA.',
      );
    }
    return OtpChallengeEntity.fromJson(data);
  }

  @override
  Future<OtpValidationEntity> validateOtp({
    required String desafioId,
    required String codigo,
    String? operacionId,
  }) async {
    final body = <String, dynamic>{
      'desafioId': desafioId.trim(),
      'codigo': codigo.trim(),
    };
    if (operacionId != null && operacionId.trim().isNotEmpty) {
      body['operacionId'] = operacionId.trim();
    }

    final response = await dioClient.post(
      ApiEndpoints.otpValidar,
      body: body,
    );

    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const AppException(
        code: 'OTP_VALIDATE_ERROR',
        message: 'Respuesta inválida al verificar el código 2FA.',
      );
    }

    final result = OtpValidationEntity.fromJson(data);
    final upperProp = result.proposito.toUpperCase();
    if (result.valido && (upperProp == 'LOGIN' || upperProp == 'LOGIN_2FA')) {
      await secureStorage.set2faVerified(true);
    }
    return result;
  }

  @override
  Future<ActiveSessionEntity> getActiveSession() async {
    final response = await dioClient.post(ApiEndpoints.sesionActiva);
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const AppException(
        code: 'SESION_NO_ENCONTRADA',
        message: 'No se encontró una sesión activa.',
      );
    }
    return ActiveSessionEntity.fromJson(data);
  }

  @override
  Future<ActiveSessionEntity?> closeCurrentSession() async {
    final response = await dioClient.post(ApiEndpoints.sesionCerrar);
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return ActiveSessionEntity.fromJson(data);
    }
    return null;
  }

  @override
  Future<ActiveSessionEntity> closeRemoteSession({
    String? sessionId,
    String? motivo,
  }) async {
    final response = await dioClient.post(
      ApiEndpoints.sesionCerrarRemota,
      body: {
        if (sessionId != null && sessionId.trim().isNotEmpty)
          'sessionId': sessionId.trim(),
        'motivo': motivo ?? 'Cierre remoto desde dispositivo autorizado',
      },
    );
    final data = response['data'] as Map<String, dynamic>;
    return ActiveSessionEntity.fromJson(data);
  }

  @override
  Future<void> logout() async {
    try {
      await dioClient.post(ApiEndpoints.authLogout);
    } catch (_) {
      // Incluso si el servidor ya invalidó la sesión, limpiamos el almacenamiento local de forma segura
    } finally {
      await secureStorage.clearAuthSession();
    }
  }

  @override
  Future<UserAuthEntity?> restoreSavedSession() async {
    final token = await secureStorage.getJwtToken();
    if (token == null || token.trim().isEmpty) {
      return null;
    }
    final meta = await secureStorage.getUserSessionMeta();
    final is2fa = await secureStorage.is2faVerified();
    if (meta == null) return null;

    return UserAuthEntity.fromApiData(
      {
        ...meta,
        'token': token,
      },
      is2faVerified: is2fa,
    );
  }

  @override
  Future<bool> checkEmailExists(String email) async {
    try {
      final response = await dioClient.post(
        ApiEndpoints.authVerificarCorreo,
        body: {'correo': email.trim()},
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data != null && data['existe'] != null) {
        return data['existe'] as bool;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> checkCurpExists(String curp) async {
    try {
      final response = await dioClient.post(
        ApiEndpoints.authVerificarCurp,
        body: {'curp': curp.trim().toUpperCase()},
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data != null && data['existe'] != null) {
        return data['existe'] as bool;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> checkRfcExists(String rfc) async {
    try {
      final response = await dioClient.post(
        ApiEndpoints.authVerificarRfc,
        body: {'rfc': rfc.trim().toUpperCase()},
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data != null && data['existe'] != null) {
        return data['existe'] as bool;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
