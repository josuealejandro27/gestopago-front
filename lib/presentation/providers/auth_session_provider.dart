import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../core/error/exceptions.dart';
import '../../core/network/dio_client.dart';
import '../../domain/entities/client_account_entity.dart';
import '../../domain/entities/user_session_entity.dart';
import '../../domain/repositories/auth_session_repository.dart';
import '../../domain/repositories/client_account_repository.dart';
import '../../domain/usecases/commerce_usecases.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  awaiting2faLogin,
  authenticated,
}

/// Proveedor de estado formal para Módulo 1 (Autenticación, Registro y Sesiones Únicas)
/// y Módulo 2 (Segundo Factor de Autenticación 2FA al iniciar sesión).
class AuthSessionProvider extends ChangeNotifier {
  final AuthSessionRepository authRepository;
  final ClientAccountRepository clientRepository;
  final DioClient dioClient;

  late final LoginUseCase _loginUseCase;
  late final Verify2faOtpUseCase _verify2faUseCase;
  late final ManageActiveSessionUseCase _manageSessionUseCase;
  late final RegisterClientUseCase _registerClientUseCase;

  StreamSubscription<String>? _sessionInvalidatedSub;
  Timer? _otpCountdownTimer;

  AuthStatus _status = AuthStatus.initializing;
  UserAuthEntity? _currentUser;
  ActiveSessionEntity? _activeSession;
  OtpChallengeEntity? _loginOtpChallenge;
  ClienteEntity? _clienteProfile;
  List<CuentaBancariaEntity> _cuentas = [];
  CuentaBancariaEntity? _selectedCuenta;

  List<CatalogOptionEntity> _generos = [];
  List<CatalogOptionEntity> _paises = [];
  List<CatalogOptionEntity> _estadosCiviles = [];

  bool _isLoading = false;
  bool _isSendingOtp = false;
  String? _errorMessage;
  Map<String, String>? _fieldErrors;
  String? _remoteTerminationAlert;
  String? _sessionReplacementNotice;

  int _otpRemainingSeconds = 0;
  int _otpResendCooldownSeconds = 0;

  AuthSessionProvider({
    required this.authRepository,
    required this.clientRepository,
    required this.dioClient,
  }) {
    _loginUseCase = LoginUseCase(authRepository);
    _verify2faUseCase = Verify2faOtpUseCase(authRepository);
    _manageSessionUseCase = ManageActiveSessionUseCase(authRepository);
    _registerClientUseCase = RegisterClientUseCase(clientRepository);

    // Suscribirse al detector de invalidación remota de sesión (HTTP 401 SESION_INVALIDA)
    _sessionInvalidatedSub =
        dioClient.onSessionInvalidated.listen(_handleRemoteSessionInvalidated);
  }

  AuthStatus get status => _status;
  UserAuthEntity? get currentUser => _currentUser;
  ActiveSessionEntity? get activeSession => _activeSession;
  OtpChallengeEntity? get loginOtpChallenge => _loginOtpChallenge;
  ClienteEntity? get clienteProfile => _clienteProfile;
  List<CuentaBancariaEntity> get cuentas => List.unmodifiable(_cuentas);
  CuentaBancariaEntity? get selectedCuenta => _selectedCuenta;

  List<CatalogOptionEntity> get generos => _generos;
  List<CatalogOptionEntity> get paises => _paises;
  List<CatalogOptionEntity> get estadosCiviles => _estadosCiviles;

  bool get isLoading => _isLoading;
  bool get isSendingOtp => _isSendingOtp;
  String? get errorMessage => _errorMessage;
  Map<String, String>? get fieldErrors => _fieldErrors;
  String? get remoteTerminationAlert => _remoteTerminationAlert;
  String? get sessionReplacementNotice => _sessionReplacementNotice;
  int get otpRemainingSeconds => _otpRemainingSeconds;
  int get otpResendCooldownSeconds => _otpResendCooldownSeconds;

  bool get isFullyAuthenticated =>
      _status == AuthStatus.authenticated &&
      _currentUser != null &&
      _currentUser!.is2faVerified;

  /// Inicializa el estado restaurando una sesión segura previa y verificando en el servidor
  /// que siga activa (`POST /sesiones/activa`).
  Future<void> initializeSession() async {
    _status = AuthStatus.initializing;
    _remoteTerminationAlert = null;
    _errorMessage = null;
    notifyListeners();

    try {
      final restored = await authRepository.restoreSavedSession();
      if (restored == null || restored.token.isEmpty) {
        _status = AuthStatus.unauthenticated;
        _remoteTerminationAlert = null;
        _errorMessage = null;
        notifyListeners();
        return;
      }

      _currentUser = restored;
      // Verificar en el backend que el token no haya sido reemplazado por otro dispositivo ni haya expirado
      final serverSession = await _manageSessionUseCase.checkActiveSession();
      _activeSession = serverSession;

      if (restored.is2faVerified) {
        _status = AuthStatus.authenticated;
        await loadClientProfileAndAccounts();
      } else {
        _status = AuthStatus.awaiting2faLogin;
        await requestLogin2faChallenge();
      }
    } catch (_) {
      await authRepository.logout();
      _currentUser = null;
      _activeSession = null;
      _status = AuthStatus.unauthenticated;
      _remoteTerminationAlert = null;
      _errorMessage = null;
    }
    notifyListeners();
  }

  /// Paso 1 de Autenticación: Valida correo y contraseña (`POST /auth/login`),
  /// registra la sesión única en el servidor y solicita el segundo factor 2FA (`POST /otp/generar`).
  Future<bool> login({
    required String correo,
    required String password,
    bool confirmReplacePreviousSession = false,
  }) async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = null;
    _remoteTerminationAlert = null;
    _sessionReplacementNotice = null;
    dioClient.clearAuthToken();
    notifyListeners();

    try {
      final user = await _loginUseCase.execute(
        correo: correo,
        password: password,
      );
      _currentUser = user;

      // Consultar la sesión única registrada en el servidor
      try {
        _activeSession = await _manageSessionUseCase.checkActiveSession();
        _sessionReplacementNotice =
            'Control de Sesión Única activo en servidor (${_activeSession?.plataforma ?? "WEB"}). '
            'Cualquier sesión anterior en otro dispositivo fue invalidada automáticamente.';
      } catch (_) {}

      // Transicionar obligatoriamente al paso 2: Verificación 2FA OTP
      _status = AuthStatus.awaiting2faLogin;
      _isLoading = false;
      notifyListeners();

      await requestLogin2faChallenge();
      return true;
    } on ValidationApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      _isLoading = false;
      notifyListeners();
      return false;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Error inesperado al iniciar sesión: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Solicita un nuevo desafío 2FA de 6 dígitos al servidor (`POST /otp/generar` con propósito `LOGIN_2FA`).
  /// El backend lo envía por correo exclusivamente mediante Brevo (compatible con Outlook, Gmail, etc.)
  /// y devuelve también la llave `totpSecret` / `otpAuthUri` para Google Authenticator (TOTP RFC 6238).
  Future<bool> requestLogin2faChallenge() async {
    if (_isSendingOtp || _otpResendCooldownSeconds > 0) return false;
    _isSendingOtp = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final challenge = await _verify2faUseCase.requestChallenge(
        proposito: 'LOGIN_2FA',
      );
      _loginOtpChallenge = challenge;
      _startOtpTimers(challenge.expiraEnSegundos, cooldownSeconds: 30);
      _isSendingOtp = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isSendingOtp = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'No fue posible generar el código 2FA: $e';
      _isSendingOtp = false;
      notifyListeners();
      return false;
    }
  }

  /// Paso 2 de Autenticación: Verifica el código OTP de 6 dígitos en el servidor (`POST /otp/validar`).
  Future<bool> verifyLogin2faCode(String codigo) async {
    if (_isLoading) return false;
    final challenge = _loginOtpChallenge;
    if (challenge == null) {
      _errorMessage =
          'No hay un desafío OTP activo. Solicita un nuevo código de verificación.';
      notifyListeners();
      return false;
    }
    if (_otpRemainingSeconds <= 0 || challenge.isExpired()) {
      _errorMessage =
          'El código OTP ha expirado. Solicita un código nuevo para continuar.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final validation = await _verify2faUseCase.verifyCode(
        desafioId: challenge.desafioId,
        codigo: codigo,
      );

      if (validation.valido) {
        _otpCountdownTimer?.cancel();
        _currentUser = _currentUser?.copyWith(is2faVerified: true);
        _status = AuthStatus.authenticated;
        _isLoading = false;
        notifyListeners();

        await loadClientProfileAndAccounts();
        return true;
      } else {
        _errorMessage = validation.mensaje;
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Carga el perfil del cliente bancario y sus cuentas asociadas.
  Future<void> loadClientProfileAndAccounts() async {
    final user = _currentUser;
    if (user == null) return;

    try {
      ClienteEntity? profile;
      if (user.clienteId != null && user.clienteId! > 0) {
        profile = await clientRepository.fetchClientById(user.clienteId!);
      } else if (user.correo.isNotEmpty) {
        profile = await clientRepository.fetchClientByEmail(user.correo);
      }
      _clienteProfile = profile;

      final fetchedAccounts = await clientRepository.fetchClientAccounts(
        clienteId: profile?.id ?? user.clienteId,
      );
      _cuentas = fetchedAccounts;

      // Priorizar cuenta activa de 16 dígitos numéricos para operaciones de pago GestoPago
      if (_cuentas.isNotEmpty) {
        _selectedCuenta = _cuentas.firstWhere(
          (c) => c.isActiva && c.is16NumericDigits,
          orElse: () => _cuentas.firstWhere(
            (c) => c.isActiva,
            orElse: () => _cuentas.first,
          ),
        );
      } else if (profile != null &&
          profile.numeroCuenta != null &&
          profile.numeroCuenta!.isNotEmpty) {
        _selectedCuenta = CuentaBancariaEntity(
          id: 0,
          numeroCuenta: profile.numeroCuenta!,
          saldo: profile.saldo,
          estatus: profile.cuentaBloqueada ? 'BLOQUEADA' : 'ACTIVA',
          clienteId: profile.id,
          nombreCliente: profile.nombreCompleto,
        );
        _cuentas = [_selectedCuenta!];
      }
      notifyListeners();
    } catch (_) {
      // Mantiene datos básicos de sesión si la consulta falla
    }
  }

  /// Selecciona la cuenta bancaria activa para realizar compras.
  void selectCuenta(CuentaBancariaEntity cuenta) {
    if (!cuenta.isActiva) {
      _errorMessage =
          'La cuenta seleccionada se encuentra bloqueada o inactiva y no puede utilizarse para compras.';
      notifyListeners();
      return;
    }
    _selectedCuenta = cuenta;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> updateAccountStatus({
    required String numeroCuenta,
    required String estatus,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await clientRepository.updateAccountStatus(
        numeroCuenta: numeroCuenta,
        estatus: estatus,
      );
      await loadClientProfileAndAccounts();
      if (_selectedCuenta?.numeroCuenta == numeroCuenta &&
          estatus.toUpperCase() != 'ACTIVA') {
        _selectedCuenta = null;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Error al actualizar el estatus de la cuenta: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAccount(String numeroCuenta) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await clientRepository.deleteAccount(numeroCuenta: numeroCuenta);
      await loadClientProfileAndAccounts();
      if (_selectedCuenta?.numeroCuenta == numeroCuenta) {
        _selectedCuenta = null;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Error al cancelar la cuenta: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Actualiza el saldo restante en memoria tras una compra exitosa.
  void updateSelectedAccountBalance(double? nuevoSaldo) {
    if (nuevoSaldo == null || _selectedCuenta == null) return;
    final updated = CuentaBancariaEntity(
      id: _selectedCuenta!.id,
      numeroCuenta: _selectedCuenta!.numeroCuenta,
      saldo: nuevoSaldo,
      fechaApertura: _selectedCuenta!.fechaApertura,
      estatus: _selectedCuenta!.estatus,
      clienteId: _selectedCuenta!.clienteId,
      nombreCliente: _selectedCuenta!.nombreCliente,
    );
    _selectedCuenta = updated;
    _cuentas = _cuentas
        .map((c) => c.numeroCuenta == updated.numeroCuenta ? updated : c)
        .toList();
    notifyListeners();
  }

  /// Abre una nueva cuenta bancaria de 16 dígitos numéricos (`POST /cuentas/agregar`).
  Future<bool> createNew16DigitAccount({String? custom16Digits}) async {
    final cId = _clienteProfile?.id ?? _currentUser?.clienteId;
    if (cId == null) {
      _errorMessage = 'No se encontró el identificador de cliente titular.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await clientRepository.createNumericAccount16Digits(
        clienteId: cId,
        numeroCuenta: custom16Digits,
      );
      await loadClientProfileAndAccounts();
      _selectedCuenta = created;
      _isLoading = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Verifica en tiempo real el estado de la sesión única en el servidor (`POST /sesiones/activa`).
  /// Si otro dispositivo inició sesión, el servidor devuelve 401 `SESION_INVALIDA` y se cierra automáticamente.
  Future<bool> verifySessionStillActiveOnServer() async {
    try {
      _activeSession = await _manageSessionUseCase.checkActiveSession();
      notifyListeners();
      return true;
    } on SessionInvalidatedException catch (e) {
      _handleRemoteSessionInvalidated(e.message);
      return false;
    } on UnauthorizedApiException catch (e) {
      _handleRemoteSessionInvalidated(e.message);
      return false;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  /// Cierra de forma controlada una sesión remota por su identificador UUID (`POST /sesiones/cerrar-remota`).
  Future<bool> terminateRemoteSessionById({
    String? sessionId,
    String? motivo,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final closed = await _manageSessionUseCase.terminateRemoteSession(
        sessionId: sessionId,
        motivo: motivo,
      );
      // Si la sesión cerrada es la actual, finalizar sesión local
      if (_activeSession == null ||
          closed.sessionId == _activeSession!.sessionId) {
        await logout();
      } else {
        _activeSession = closed;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Carga catálogos demográficos para el formulario de Registro de Cliente.
  Future<void> loadDemographicCatalogs() async {
    try {
      final results = await Future.wait([
        clientRepository.fetchGeneros(),
        clientRepository.fetchPaises(),
        clientRepository.fetchEstadosCiviles(),
      ]);
      _generos = results[0];
      _paises = results[1];
      _estadosCiviles = results[2];
      notifyListeners();
    } catch (_) {}
  }

  /// Registra un nuevo cliente bancario con cuenta y usuario (`POST /clientes/agregar`).
  Future<ClienteEntity?> registerClient(
    ClienteRegistrationParams params,
  ) async {
    if (_isLoading) return null;
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = null;
    notifyListeners();

    try {
      final created = await _registerClientUseCase.execute(params);
      _isLoading = false;
      notifyListeners();
      return created;
    } on ValidationApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      _isLoading = false;
      notifyListeners();
      return null;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Cierra la sesión actual de manera segura en el servidor y limpia el almacenamiento seguro.
  Future<void> logout() async {
    _otpCountdownTimer?.cancel();
    _isLoading = true;
    notifyListeners();

    await _manageSessionUseCase.logout();
    _currentUser = null;
    _activeSession = null;
    _loginOtpChallenge = null;
    _clienteProfile = null;
    _cuentas = [];
    _selectedCuenta = null;
    _errorMessage = null;
    _fieldErrors = null;
    _status = AuthStatus.unauthenticated;
    _isLoading = false;
    notifyListeners();
  }

  void _handleRemoteSessionInvalidated(String reason) {
    _otpCountdownTimer?.cancel();
    final wasAuthenticated = _status == AuthStatus.authenticated ||
        _status == AuthStatus.awaiting2faLogin;
    authRepository.logout();
    _currentUser = null;
    _activeSession = null;
    _loginOtpChallenge = null;
    _clienteProfile = null;
    _cuentas = [];
    _selectedCuenta = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    if (wasAuthenticated || _remoteTerminationAlert != null) {
      _remoteTerminationAlert = reason;
    }
    notifyListeners();
  }

  Future<bool> checkEmailExists(String email) async {
    return authRepository.checkEmailExists(email);
  }

  Future<bool> checkCurpExists(String curp) async {
    return authRepository.checkCurpExists(curp);
  }

  Future<bool> checkRfcExists(String rfc) async {
    return authRepository.checkRfcExists(rfc);
  }

  void clearError() {
    _errorMessage = null;
    _fieldErrors = null;
    notifyListeners();
  }

  void clearRemoteTerminationAlert() {
    _remoteTerminationAlert = null;
    notifyListeners();
  }

  void _startOtpTimers(int expirationSeconds, {int cooldownSeconds = 30}) {
    _otpCountdownTimer?.cancel();
    _otpRemainingSeconds = expirationSeconds;
    _otpResendCooldownSeconds = cooldownSeconds;

    _otpCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      bool changed = false;
      if (_otpRemainingSeconds > 0) {
        _otpRemainingSeconds--;
        changed = true;
      }
      if (_otpResendCooldownSeconds > 0) {
        _otpResendCooldownSeconds--;
        changed = true;
      }
      if (_otpRemainingSeconds <= 0 && _otpResendCooldownSeconds <= 0) {
        timer.cancel();
      }
      if (changed) {
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _otpCountdownTimer?.cancel();
    _sessionInvalidatedSub?.cancel();
    super.dispose();
  }
}
