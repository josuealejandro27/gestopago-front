import '../entities/user_session_entity.dart';

/// Contrato de repositorio en la capa Domain para Autenticación Spring Security + JWT,
/// 2FA Dual (Correo Exclusivo Brevo + Google Authenticator TOTP) y Sesiones Únicas.
abstract class AuthSessionRepository {
  Future<UserAuthEntity> login({
    required String correo,
    required String password,
  });

  Future<OtpChallengeEntity> generateOtp({
    required String proposito,
    String? operacionId,
    double? monto,
  });

  Future<OtpValidationEntity> validateOtp({
    required String desafioId,
    required String codigo,
    String? operacionId,
  });

  Future<ActiveSessionEntity> getActiveSession();

  Future<ActiveSessionEntity?> closeCurrentSession();

  Future<ActiveSessionEntity> closeRemoteSession({
    String? sessionId,
    String? motivo,
  });

  Future<void> logout();

  Future<UserAuthEntity?> restoreSavedSession();

  Future<bool> checkEmailExists(String email);

  Future<bool> checkCurpExists(String curp);

  Future<bool> checkRfcExists(String rfc);
}
