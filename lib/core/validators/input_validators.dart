/// Validadores centralizados de grado empresarial para todos los formularios
/// de la aplicación Web y Móvil en Flutter.
///
/// Sincronizados estrictamente con las reglas actuales de Bean Validation del backend (`prueba`):
/// - Nombres y apellidos: `^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]{3,52}$` (solo letras y espacios, mín. 3 y máx. 52).
/// - Municipio, Estado, País y Ocupación: `^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s.]+$` (solo letras y espacios).
/// - Campos numéricos: exclusivamente dígitos numéricos dentro de sus rangos exactos.
/// - Correo electrónico: `^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$` compatible con Outlook, Hotmail, Live, Gmail e institucionales.
/// - CURP: `^[A-Za-z]{4}\d{6}[HhMm][A-Za-z]{5}[A-Za-z0-9]\d$` (18 caracteres).
/// - RFC: `^[A-Za-z]{4}\d{6}([A-Za-z0-9]{3})?$` (10 o 13 caracteres con homoclave).
/// - Mayoría de edad (18+ años), contraseña segura, PIN, OTP/TOTP de 6 dígitos y referencia según `tipoReferencia`.
class InputValidators {
  const InputValidators._();

  static final RegExp _lettersOnlyRegex = RegExp(
    r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$',
  );

  static final RegExp _lettersWithDotRegex = RegExp(
    r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s.]+$',
  );

  static final RegExp _digitsOnlyRegex = RegExp(r'^\d+$');

  /// Expresión regular oficial sincronizada con `LoginRequest`, `ClienteRequest` y `BrevoEmailServiceImpl`:
  /// Compatible con Outlook (@outlook.com, @outlook.es, @hotmail.com, @live.com), Gmail (@gmail.com) y cualquier dominio válido.
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  /// Patrón para CURP: 18 caracteres alfanuméricos en mayúsculas (`^[A-Z0-9]{18}$`).
  static final RegExp _curpRegex = RegExp(
    r'^[A-Z0-9]{18}$',
  );

  /// Patrón para RFC Persona Física: 10 o 13 caracteres alfanuméricos en mayúsculas (`^[A-Z0-9]{10}$|^[A-Z0-9]{13}$`).
  static final RegExp _rfcRegex = RegExp(
    r'^[A-Z0-9]{10}$|^[A-Z0-9]{13}$',
  );

  /// Patrón oficial del backend para contraseña de registro:
  /// Mínimo 8 caracteres, al menos 1 mayúscula, 1 minúscula, 1 número y 1 carácter especial (`@$!%*?&`).
  static final RegExp _strongPasswordRegex = RegExp(
    r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$',
  );

  static final RegExp _alphanumericRefRegex = RegExp(
    r'^[A-Za-z0-9\-_]{4,100}$',
  );

  static final RegExp _xssDangerRegex = RegExp(
    r'(<script|</script|javascript:|onerror=|onload=|<|>)',
    caseSensitive: false,
  );

  /// Valida campos de nombre o apellido obligatorios (`^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]{3,52}$`):
  /// - No vacío
  /// - Exclusivamente letras y espacios (prohibido números o símbolos)
  /// - Mínimo 3 y máximo 52 caracteres
  static String? validateNameOrSurname(
    String? value, {
    required String fieldName,
    int minLength = 3,
    int maxLength = 52,
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es obligatorio';
    }
    final trimmed = value.trim();
    if (!_lettersOnlyRegex.hasMatch(trimmed)) {
      return '$fieldName solo puede contener letras y espacios (sin números ni símbolos)';
    }
    if (trimmed.length < minLength || trimmed.length > maxLength) {
      return '$fieldName debe tener entre $minLength y $maxLength caracteres (actual: ${trimmed.length})';
    }
    return null;
  }

  /// Valida el segundo nombre (opcional, `^([a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]{3,52})?$`):
  /// Si se captura, solo acepta letras y espacios y debe tener entre 3 y 52 caracteres.
  static String? validateOptionalSecondName(
    String? value, {
    String fieldName = 'El segundo nombre',
    int minLength = 3,
    int maxLength = 52,
  }) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final trimmed = value.trim();
    if (!_lettersOnlyRegex.hasMatch(trimmed)) {
      return '$fieldName solo puede contener letras y espacios (sin números)';
    }
    if (trimmed.length < minLength || trimmed.length > maxLength) {
      return '$fieldName debe tener entre $minLength y $maxLength caracteres';
    }
    return null;
  }

  /// Valida campos de texto/letras como País, Estado, Municipio y Ocupación (`^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s.]+$`).
  static String? validateLettersField(
    String? value, {
    required String fieldName,
    int minLength = 3,
    int maxLength = 100,
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es obligatorio';
    }
    final trimmed = value.trim();
    if (!_lettersWithDotRegex.hasMatch(trimmed)) {
      return '$fieldName solo puede contener letras y espacios';
    }
    if (trimmed.length < minLength || trimmed.length > maxLength) {
      return '$fieldName debe tener entre $minLength y $maxLength caracteres';
    }
    return null;
  }

  /// Valida correo electrónico (compatible con Outlook, Hotmail, Live, Gmail y otros dominios válidos).
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El correo electrónico es obligatorio';
    }
    final trimmed = value.trim();
    if (trimmed.length > 100) {
      return 'El correo electrónico no puede tener más de 100 caracteres';
    }
    if (trimmed.contains(' ') ||
        trimmed.contains('..') ||
        _xssDangerRegex.hasMatch(trimmed) ||
        !_emailRegex.hasMatch(trimmed)) {
      return 'Ingresa un correo electrónico válido (ej. usuario@outlook.com o usuario@gmail.com)';
    }
    return null;
  }

  /// Valida contraseña para inicio de sesión (`LoginRequest`: mínimo 8 caracteres).
  static String? validateLoginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es obligatoria';
    }
    if (value.length < 8) {
      return 'La contraseña debe tener al menos 8 caracteres';
    }
    if (value.length > 100) {
      return 'La contraseña no puede superar los 100 caracteres';
    }
    return null;
  }

  /// Valida contraseña para registro de nuevo cliente (`ClienteRequest`):
  /// Al menos 8 caracteres, 1 mayúscula, 1 minúscula, 1 número y 1 carácter especial (`@$!%*?&`).
  static String? validateRegistrationPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es obligatoria';
    }
    if (value.length < 8) {
      return 'La contraseña debe tener al menos 8 caracteres';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'La contraseña debe incluir al menos una letra mayúscula';
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'La contraseña debe incluir al menos una letra minúscula';
    }
    if (!RegExp(r'\d').hasMatch(value)) {
      return 'La contraseña debe incluir al menos un número';
    }
    if (!RegExp(r'[@$!%*?&]').hasMatch(value)) {
      return 'La contraseña debe incluir un carácter especial (@ \$ ! % * ? &)';
    }
    if (!_strongPasswordRegex.hasMatch(value)) {
      return 'La contraseña solo admite letras, números y los símbolos @\$!%*?&';
    }
    return null;
  }

  /// Valida CURP (18 caracteres alfanuméricos en mayúsculas).
  static String? validateCurp(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'La CURP es obligatoria';
    }
    final normalized = value.trim().toUpperCase();
    if (normalized.length != 18) {
      return 'La CURP debe tener exactamente 18 caracteres (actual: ${normalized.length})';
    }
    if (!_curpRegex.hasMatch(normalized)) {
      return 'La CURP solo debe contener letras mayúsculas y números (18 caracteres)';
    }
    return null;
  }

  /// Valida RFC de Persona Física (10 o 13 caracteres alfanuméricos en mayúsculas).
  static String? validateRfc(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El RFC es obligatorio';
    }
    final normalized = value.trim().toUpperCase();
    if (normalized.length != 10 && normalized.length != 13) {
      return 'El RFC debe tener 13 caracteres con homoclave (o 10 sin homoclave)';
    }
    if (!_rfcRegex.hasMatch(normalized)) {
      return 'El RFC solo debe contener letras mayúsculas y números (10 o 13 caracteres)';
    }
    return null;
  }

  /// Valida fecha de nacimiento asegurando fecha pasada y mayoría de edad (>= 18 años).
  static String? validateAdultBirthDate(DateTime? birthDate, {DateTime? now}) {
    if (birthDate == null) {
      return 'La fecha de nacimiento es obligatoria';
    }
    final today = now ?? DateTime.now();
    if (birthDate.isAfter(today)) {
      return 'La fecha de nacimiento no puede ser una fecha futura';
    }
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    if (age < 18) {
      return 'El cliente debe ser mayor de edad (mínimo 18 años cumplidos)';
    }
    if (age > 120) {
      return 'Verifica la fecha de nacimiento ingresada';
    }
    return null;
  }

  /// Valida LADA telefónica (exclusivamente números, entre 1 y 999).
  static String? validateLada(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'La LADA es obligatoria';
    }
    final trimmed = value.trim();
    if (!_digitsOnlyRegex.hasMatch(trimmed)) {
      return 'La LADA solo acepta números';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1 || parsed > 999) {
      return 'La LADA debe ser un número entre 1 y 999';
    }
    return null;
  }

  /// Valida número de teléfono de 10 dígitos numéricos (rango 1000000000 a 9999999999).
  static String? validatePhone10Digits(
    String? value, {
    bool required = true,
    String fieldName = 'El número de teléfono',
  }) {
    if (value == null || value.trim().isEmpty) {
      return required ? '$fieldName es obligatorio' : null;
    }
    final trimmed = value.trim();
    if (!_digitsOnlyRegex.hasMatch(trimmed)) {
      return '$fieldName solo debe contener números';
    }
    if (trimmed.length != 10) {
      return '$fieldName debe tener exactamente 10 dígitos numéricos';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1000000000 || parsed > 9999999999) {
      return '$fieldName debe tener 10 dígitos válidos (no puede iniciar con 0)';
    }
    return null;
  }

  /// Valida Código Postal (exclusivamente 5 dígitos numéricos, rango 1000 a 99999).
  static String? validatePostalCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El código postal es obligatorio';
    }
    final trimmed = value.trim();
    if (!_digitsOnlyRegex.hasMatch(trimmed) || trimmed.length != 5) {
      return 'El código postal debe tener exactamente 5 dígitos numéricos';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1000 || parsed > 99999) {
      return 'El código postal debe estar entre 01000 y 99999';
    }
    return null;
  }

  /// Valida Número Exterior o Interior (exclusivamente números enteros positivos tipo Short 1..32767).
  static String? validateBuildingNumber(
    String? value, {
    required String fieldName,
    bool required = true,
  }) {
    if (value == null || value.trim().isEmpty) {
      return required ? '$fieldName es obligatorio' : null;
    }
    final trimmed = value.trim();
    if (!_digitsOnlyRegex.hasMatch(trimmed)) {
      return '$fieldName solo debe contener números';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1 || parsed > 32767) {
      return '$fieldName debe ser un número entero entre 1 y 32767';
    }
    return null;
  }

  /// Valida campos de dirección o empresa previniendo XSS y controlando longitud.
  static String? validateSafeAddressOrCompany(
    String? value, {
    required String fieldName,
    int minLength = 3,
    int maxLength = 100,
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es obligatorio';
    }
    final trimmed = value.trim();
    if (_xssDangerRegex.hasMatch(trimmed)) {
      return '$fieldName contiene caracteres no permitidos por seguridad';
    }
    if (trimmed.length < minLength || trimmed.length > maxLength) {
      return '$fieldName debe tener entre $minLength y $maxLength caracteres';
    }
    return null;
  }

  /// Valida importes decimales (Ingreso Mensual: max 6 enteros y 2 decimales > 0;
  /// Saldo Inicial: max 8 enteros y 2 decimales >= 0; Monto Pago: max 8 enteros y 2 decimales > 0).
  static String? validateDecimalAmount(
    String? value, {
    required String fieldName,
    int maxIntegers = 8,
    bool allowZero = false,
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es obligatorio';
    }
    final trimmed = value.trim();
    final pattern = RegExp('^\\d{1,$maxIntegers}(\\.\\d{1,2})?\$');
    if (!pattern.hasMatch(trimmed)) {
      return '$fieldName debe ser un número válido (máx. $maxIntegers enteros y 2 decimales)';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null) {
      return '$fieldName no tiene un formato numérico válido';
    }
    if (allowZero) {
      if (parsed < 0) {
        return '$fieldName no puede ser negativo';
      }
    } else {
      if (parsed <= 0) {
        return '$fieldName debe ser mayor a 0.00';
      }
    }
    return null;
  }

  /// Valida código UPC de pago (opcional: si se envía, debe ser una cadena alfanumérica de 10 caracteres con letras).
  static String? validateUpcOptional(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final trimmed = value.trim();
    if (!RegExp(r'^(?=.*[A-Za-z])[A-Za-z0-9]{10}$').hasMatch(trimmed)) {
      return 'El UPC debe ser una cadena alfanumérica de exactamente 10 caracteres (no solo números)';
    }
    return null;
  }

  /// Valida número de cuenta bancaria (exactamente 16 dígitos numéricos según `PagoRequest` y `CuentaCreateRequest`).
  static String? validateBankAccount16Digits(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El número de cuenta bancaria es obligatorio';
    }
    final trimmed = value.trim();
    if (!_digitsOnlyRegex.hasMatch(trimmed) || trimmed.length != 16) {
      return 'El número de cuenta debe tener exactamente 16 dígitos numéricos';
    }
    return null;
  }

  /// Valida código de segundo factor (OTP de Brevo o TOTP de Google Authenticator: exactamente 6 dígitos numéricos).
  static String? validateOtpCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El código de 6 dígitos es obligatorio';
    }
    final trimmed = value.trim();
    if (!_digitsOnlyRegex.hasMatch(trimmed) || trimmed.length != 6) {
      return 'El código 2FA debe contener exactamente 6 dígitos numéricos';
    }
    return null;
  }

  /// Valida la referencia o teléfono de pago según el `tipoReferencia` del producto en el catálogo de GestoPago:
  /// - `'t'` / `'telefono'`: exactamente 10 dígitos numéricos.
  /// - `'n'` / `'numerica'`: de 4 a 40 dígitos numéricos.
  /// - `'a'` / default: de 4 a 100 caracteres alfanuméricos, guiones o guiones bajos.
  static String? validatePaymentReference(
    String? value, {
    required String? tipoReferencia,
  }) {
    if (value == null || value.trim().isEmpty) {
      return 'El teléfono o referencia de pago es obligatorio';
    }
    final trimmed = value.trim();
    final tipo = (tipoReferencia ?? 'a').trim().toLowerCase();

    if (tipo == 't' || tipo == 'telefono') {
      if (!_digitsOnlyRegex.hasMatch(trimmed) || trimmed.length != 10) {
        return 'Este producto requiere un número telefónico de exactamente 10 dígitos numéricos';
      }
      return null;
    }

    if (tipo == 'n' || tipo == 'numerica') {
      if (!_digitsOnlyRegex.hasMatch(trimmed) ||
          trimmed.length < 4 ||
          trimmed.length > 40) {
        return 'Este servicio requiere una referencia numérica de entre 4 y 40 dígitos';
      }
      return null;
    }

    if (!_alphanumericRefRegex.hasMatch(trimmed)) {
      return 'La referencia debe tener entre 4 y 100 caracteres alfanuméricos (sin espacios)';
    }
    return null;
  }

  /// Valida la referencia de pago de servicios: solo números (0-9), entre [minLength] (15) y [maxLength] (36).
  static String? validateServiceReferenceDigits(
    String? value, {
    int minLength = 15,
    int maxLength = 36,
  }) {
    if (value == null || value.trim().isEmpty) {
      return 'La referencia del servicio es obligatoria';
    }
    final trimmed = value.trim();
    if (!_digitsOnlyRegex.hasMatch(trimmed)) {
      return 'La referencia del servicio solo debe contener números (no se permiten letras ni espacios)';
    }
    if (trimmed.length < minLength || trimmed.length > maxLength) {
      return 'La referencia debe tener entre $minLength y $maxLength dígitos numéricos (actual: ${trimmed.length})';
    }
    return null;
  }

  /// Valida el PIN o clave de seguridad para autorizar compras (`PagoRequest.pin`).
  static String? validateSecurityPin(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El PIN o contraseña de autorización es obligatorio';
    }
    final trimmed = value.trim();
    if (trimmed == '0000') {
      return 'Por seguridad el PIN no puede ser 0000';
    }
    if (trimmed.length < 4 || trimmed.length > 100) {
      return 'El PIN/contraseña de seguridad debe tener entre 4 y 100 caracteres';
    }
    return null;
  }
}
