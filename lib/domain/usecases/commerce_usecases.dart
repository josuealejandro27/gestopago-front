import '../../core/error/exceptions.dart';
import '../../core/validators/input_validators.dart';
import '../entities/client_account_entity.dart';
import '../entities/product_entity.dart';
import '../entities/transaction_entity.dart';
import '../entities/user_session_entity.dart';
import '../repositories/auth_session_repository.dart';
import '../repositories/catalog_repository.dart';
import '../repositories/client_account_repository.dart';
import '../repositories/transaction_repository.dart';

/// Caso de Uso: Inicio de sesión validando formato de correo y contraseña
/// antes de emitir la solicitud HTTP al servidor.
class LoginUseCase {
  final AuthSessionRepository repository;

  const LoginUseCase(this.repository);

  Future<UserAuthEntity> execute({
    required String correo,
    required String password,
  }) async {
    final emailError = InputValidators.validateEmail(correo);
    if (emailError != null) {
      throw ValidationApiException(message: emailError);
    }
    final passError = InputValidators.validateLoginPassword(password);
    if (passError != null) {
      throw ValidationApiException(message: passError);
    }
    return repository.login(
      correo: correo.trim(),
      password: password,
    );
  }
}

/// Caso de Uso: Generación y Validación del Segundo Factor de Autenticación (2FA OTP).
///
/// La validación real ocurre en el servidor mediante HMAC-SHA-256 en tiempo constante;
/// el frontend valida el formato estricto de 6 dígitos numéricos antes de enviarlo.
class Verify2faOtpUseCase {
  final AuthSessionRepository repository;

  const Verify2faOtpUseCase(this.repository);

  Future<OtpChallengeEntity> requestChallenge({
    required String proposito,
    String? operacionId,
    double? monto,
  }) {
    return repository.generateOtp(
      proposito: proposito,
      operacionId: operacionId,
      monto: monto,
    );
  }

  Future<OtpValidationEntity> verifyCode({
    required String desafioId,
    required String codigo,
    String? operacionId,
  }) async {
    if (desafioId.trim().isEmpty) {
      throw const ValidationApiException(
        message: 'El identificador del desafío OTP es obligatorio.',
      );
    }
    final otpError = InputValidators.validateOtpCode(codigo);
    if (otpError != null) {
      throw ValidationApiException(message: otpError);
    }
    return repository.validateOtp(
      desafioId: desafioId.trim(),
      codigo: codigo.trim(),
      operacionId: operacionId,
    );
  }
}

/// Caso de Uso: Administración y exclusividad de sesión única en servidor.
class ManageActiveSessionUseCase {
  final AuthSessionRepository repository;

  const ManageActiveSessionUseCase(this.repository);

  Future<ActiveSessionEntity> checkActiveSession() {
    return repository.getActiveSession();
  }

  Future<ActiveSessionEntity> terminateRemoteSession({
    String? sessionId,
    String? motivo,
  }) {
    return repository.closeRemoteSession(
      sessionId: sessionId,
      motivo: motivo ?? 'Finalización de sesión previa solicitada por el usuario',
    );
  }

  Future<void> logout() {
    return repository.logout();
  }
}

/// Caso de Uso: Registro de cliente bancario con validación integral de reglas de negocio.
class RegisterClientUseCase {
  final ClientAccountRepository repository;

  const RegisterClientUseCase(this.repository);

  Future<ClienteEntity> execute(ClienteRegistrationParams params) async {
    final errors = <String>[];

    void check(String? error) {
      if (error != null) errors.add(error);
    }

    check(InputValidators.validateNameOrSurname(
      params.nombre,
      fieldName: 'El nombre',
    ));
    check(InputValidators.validateOptionalSecondName(params.segundoNombre));
    check(InputValidators.validateNameOrSurname(
      params.apellidoPaterno,
      fieldName: 'El apellido paterno',
    ));
    check(InputValidators.validateNameOrSurname(
      params.apellidoMaterno,
      fieldName: 'El apellido materno',
    ));
    check(InputValidators.validateAdultBirthDate(params.fechaNacimiento));
    check(InputValidators.validateCurp(params.curp));
    check(InputValidators.validateRfc(params.rfc));
    check(InputValidators.validateEmail(params.correo));
    check(InputValidators.validateLada(params.lada.toString()));
    check(InputValidators.validatePhone10Digits(
      params.numeroTelefono.toString(),
    ));
    if (params.numeroTelefono2 != null) {
      check(InputValidators.validatePhone10Digits(
        params.numeroTelefono2.toString(),
        required: false,
        fieldName: 'El teléfono alternativo',
      ));
    }
    check(InputValidators.validatePostalCode(
      params.cp.toString().padLeft(5, '0'),
    ));
    check(InputValidators.validateRegistrationPassword(params.password));

    if (errors.isNotEmpty) {
      throw ValidationApiException(message: errors.join('; '));
    }

    return repository.registerClient(params);
  }
}

/// Caso de Uso: Consulta de catálogo de productos GestoPago con filtrado y agrupación.
class GetCatalogUseCase {
  final CatalogRepository repository;

  const GetCatalogUseCase(this.repository);

  Future<CatalogSnapshotEntity> execute({bool forceRefresh = false}) {
    return repository.getCatalog(forceRefresh: forceRefresh);
  }

  List<ProductEntity> filterProducts({
    required List<ProductEntity> allProducts,
    String searchQuery = '',
    String? selectedService,
    bool onlyAvailable = false,
    bool? isRecarga,
    String? selectedCarrier,
    double? selectedAmount,
  }) {
    final q = searchQuery.trim().toLowerCase();
    final srv = selectedService?.trim().toLowerCase();
    final carrier = selectedCarrier?.trim().toLowerCase();

    return allProducts.where((p) {
      if (onlyAvailable && !p.isDisponible) {
        return false;
      }
      if (isRecarga != null) {
        if (isRecarga && !p.isRecargaTelefonica) return false;
        if (!isRecarga && p.isRecargaTelefonica) return false;
      }
      if (carrier != null &&
          carrier.isNotEmpty &&
          carrier != 'todos' &&
          p.operadorTelefonico.toLowerCase() != carrier &&
          !p.servicio.toLowerCase().contains(carrier)) {
        return false;
      }
      if (selectedAmount != null && selectedAmount > 0) {
        if ((p.precio - selectedAmount).abs() > 0.01) {
          return false;
        }
      }
      if (srv != null &&
          srv.isNotEmpty &&
          srv != 'todos' &&
          p.categoriaServicio.toLowerCase() != srv) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchName = p.producto.toLowerCase().contains(q);
        final matchService = p.servicio.toLowerCase().contains(q);
        final matchUpc = (p.upc ?? '').toLowerCase().contains(q);
        final matchId = p.idProducto.toString() == q;
        return matchName || matchService || matchUpc || matchId;
      }
      return true;
    }).toList();
  }
}

/// Caso de Uso: Procesamiento de compra con control de operaciones simultáneas,
/// validación de referencia/cuenta/PIN y protección de idempotencia.
class ProcessPurchaseUseCase {
  final TransactionRepository repository;
  final Set<String> _inFlightIdempotencyKeys = {};

  ProcessPurchaseUseCase(this.repository);

  bool isKeyInFlight(String idempotencyKey) =>
      _inFlightIdempotencyKeys.contains(idempotencyKey.trim());

  Future<PagoResultEntity> execute({
    required PagoRequestParams params,
    required ProductEntity product,
  }) async {
    final key = params.idempotencyKey.trim();
    if (key.isEmpty) {
      throw const ValidationApiException(
        message: 'La clave de idempotencia es obligatoria.',
      );
    }

    // Bloqueo contra doble clic / envío simultáneo de la misma operación
    if (_inFlightIdempotencyKeys.contains(key)) {
      throw const ConflictApiException(
        code: 'OPERACION_EN_CURSO',
        message:
            'Esta compra ya se está procesando. Por favor espera la respuesta del servidor.',
      );
    }

    // Validaciones previas de integridad
    if (!product.isDisponible) {
      throw const ValidationApiException(
        message: 'El producto seleccionado no se encuentra disponible.',
      );
    }
    if (params.monto <= 0) {
      throw const ValidationApiException(
        message: 'El monto a pagar debe ser mayor a 0.00.',
      );
    }
    if (product.precio > 0 && (params.monto - product.precio).abs() > 0.001) {
      throw const ValidationApiException(
        message: 'El monto a pagar no coincide con el precio oficial del catálogo.',
      );
    }

    final accErr =
        InputValidators.validateBankAccount16Digits(params.numeroCuenta);
    if (accErr != null) {
      throw ValidationApiException(message: accErr);
    }

    final refErr = product.isRecargaTelefonica
        ? InputValidators.validatePhone10Digits(
            params.referencia,
            fieldName: 'El número telefónico',
          )
        : InputValidators.validateServiceReferenceLetters(
            params.referencia,
            minLength: product.serviceReferenceMinLength,
            maxLength: product.serviceReferenceMaxLength,
          );
    if (refErr != null) {
      throw ValidationApiException(message: refErr);
    }

    final pinErr = InputValidators.validateSecurityPin(params.pin);
    if (pinErr != null) {
      throw ValidationApiException(message: pinErr);
    }

    _inFlightIdempotencyKeys.add(key);
    try {
      return await repository.executePayment(params);
    } finally {
      _inFlightIdempotencyKeys.remove(key);
    }
  }

  /// Verifica el estado real de una transacción en el servidor (especialmente útil tras un TIMEOUT)
  /// antes de intentar ejecutar una operación nueva.
  Future<PagoResultEntity> verifyTransactionStatus(
    String folioOrIdempotencyKey,
  ) {
    if (folioOrIdempotencyKey.trim().isEmpty) {
      throw const ValidationApiException(
        message: 'El folio o clave de idempotencia es obligatorio para consultar.',
      );
    }
    return repository.checkTransactionStatus(
      folioOrIdempotencyKey: folioOrIdempotencyKey.trim(),
    );
  }
}

/// Caso de Uso: Consulta paginada del historial de compras exitosas y su detalle.
class GetSuccessfulHistoryUseCase {
  final TransactionRepository repository;

  const GetSuccessfulHistoryUseCase(this.repository);

  Future<HistorialPageEntity> execute({
    int pagina = 0,
    int elementosPorPagina = 10,
    String? numeroCuenta,
    int? idServicio,
    bool onlySuccessful = true,
    DateTime? fechaInicio,
    DateTime? fechaFin,
  }) async {
    final page = await repository.getSuccessfulHistory(
      pagina: pagina,
      elementosPorPagina: elementosPorPagina,
      numeroCuenta: numeroCuenta,
      idServicio: idServicio,
      onlySuccessful: onlySuccessful,
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
    );

    // Garantiza orden cronológico (más reciente primero) y filtra exitosas cuando onlySuccessful está activo
    final filtered = page.transacciones
        .where((tx) => !onlySuccessful || tx.isExitosa)
        .toList()
      ..sort((a, b) {
        final dateA = a.fechaCreacion ?? DateTime.fromMillisecondsSinceEpoch(0);
        final dateB = b.fechaCreacion ?? DateTime.fromMillisecondsSinceEpoch(0);
        return dateB.compareTo(dateA);
      });

    return HistorialPageEntity(
      paginaActual: page.paginaActual,
      totalPaginas: page.totalPaginas,
      totalElementos: page.totalElementos,
      elementosPorPagina: page.elementosPorPagina,
      transacciones: filtered,
    );
  }

  Future<HistorialItemEntity> getDetail(String folio) {
    if (folio.trim().isEmpty) {
      throw const ValidationApiException(
        message: 'El folio de la operación es obligatorio.',
      );
    }
    return repository.getTransactionDetail(folio: folio.trim());
  }
}
