import 'package:flutter/services.dart';

/// Formateadores de entrada en tiempo real para bloquear caracteres no permitidos
/// directamente desde el teclado en Web y Móvil:
/// - Campos de nombre y apellidos: exclusivamente letras y espacios (bloquea números y símbolos).
/// - Campos geográficos / ocupación: solo letras, espacios y punto abreviado (según `ClienteRequest.java`).
/// - Campos numéricos: exclusivamente dígitos 0-9 (bloquea letras y símbolos).
/// - Campos decimales: exclusivamente números y hasta 2 decimales.
/// - Campos CURP/RFC: conversión automática a mayúsculas alfanuméricas.
class AppInputFormatters {
  const AppInputFormatters._();

  /// Permite únicamente letras (incluyendo acentos y ñ/Ñ/ü/Ü) y espacios simples.
  /// Bloquea inmediatamente cualquier número o carácter especial.
  static List<TextInputFormatter> lettersOnly({
    int maxLength = 52,
    bool allowPeriod = false,
  }) {
    final pattern = allowPeriod
        ? RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s.]')
        : RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]');
    return [
      FilteringTextInputFormatter.allow(pattern),
      _SingleSpaceFormatter(),
      LengthLimitingTextInputFormatter(maxLength),
    ];
  }

  /// Permite exclusivamente dígitos numéricos (0-9).
  /// Bloquea inmediatamente cualquier letra, espacio o símbolo.
  static List<TextInputFormatter> digitsOnly({required int maxLength}) {
    return [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(maxLength),
    ];
  }

  /// Permite importes decimales positivos con límite de enteros y hasta 2 decimales.
  static List<TextInputFormatter> decimalAmount({
    int maxIntegers = 8,
    int maxDecimals = 2,
  }) {
    return [
      _DecimalTextInputFormatter(
        maxIntegers: maxIntegers,
        maxDecimals: maxDecimals,
      ),
    ];
  }

  /// Convierte a mayúsculas y permite únicamente letras A-Z y dígitos 0-9 (para CURP y RFC).
  static List<TextInputFormatter> upperCaseAlphanumeric({
    required int maxLength,
  }) {
    return [
      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
      _UpperCaseTextFormatter(),
      LengthLimitingTextInputFormatter(maxLength),
    ];
  }

  /// Permite caracteres alfanuméricos, guion y guion bajo (para referencias alfanuméricas).
  static List<TextInputFormatter> referenceByType(String? tipoReferencia) {
    final normalized = (tipoReferencia ?? 'a').trim().toLowerCase();
    if (normalized == 't' || normalized == 'telefono') {
      return digitsOnly(maxLength: 10);
    }
    if (normalized == 'n' || normalized == 'numerica') {
      return digitsOnly(maxLength: 40);
    }
    return [
      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\-_]')),
      LengthLimitingTextInputFormatter(100),
    ];
  }

  /// Permite exclusivamente letras ASCII A-Z (sin números ni espacios) para referencia de servicios.
  static List<TextInputFormatter> serviceReferenceLettersOnly({
    int maxLength = 36,
  }) {
    return [
      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]')),
      LengthLimitingTextInputFormatter(maxLength),
    ];
  }

  /// Impide espacios en blanco (para correo electrónico, contraseña, cuenta, OTP).
  static List<TextInputFormatter> noSpaces({int maxLength = 100}) {
    return [
      FilteringTextInputFormatter.deny(RegExp(r'\s')),
      LengthLimitingTextInputFormatter(maxLength),
    ];
  }

  /// Sanea texto general (direcciones, empresa) impidiendo etiquetas XSS/HTML (`<`, `>`).
  static List<TextInputFormatter> safeText({int maxLength = 100}) {
    return [
      FilteringTextInputFormatter.deny(RegExp(r'[<>]')),
      LengthLimitingTextInputFormatter(maxLength),
    ];
  }
}

class _SingleSpaceFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.startsWith(' ') || text.contains('  ')) {
      final cleaned = text
          .replaceFirst(RegExp(r'^\s+'), '')
          .replaceAll(RegExp(r'\s{2,}'), ' ');
      return TextEditingValue(
        text: cleaned,
        selection: TextSelection.collapsed(offset: cleaned.length),
      );
    }
    return newValue;
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

class _DecimalTextInputFormatter extends TextInputFormatter {
  final int maxIntegers;
  final int maxDecimals;

  _DecimalTextInputFormatter({
    required this.maxIntegers,
    required this.maxDecimals,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    final pattern = RegExp('^\\d{0,$maxIntegers}(\\.\\d{0,$maxDecimals})?\$');
    if (pattern.hasMatch(text)) {
      return newValue;
    }
    return oldValue;
  }
}
