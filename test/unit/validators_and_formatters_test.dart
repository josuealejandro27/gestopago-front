import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_front/core/data/mexico_geography_data.dart';
import 'package:gestopago_front/core/validators/input_formatters.dart';
import 'package:gestopago_front/core/validators/input_validators.dart';

void main() {
  group('6.1 Pruebas Unitarias - Validadores Estrictos y Formateadores', () {
    test(
      'Nombres y apellidos: solo acepta letras (mínimo 3 y máximo 52 caracteres), rechaza números y símbolos',
      () {
        // Casos válidos
        expect(
          InputValidators.validateNameOrSurname(
            'Josué Alejandro',
            fieldName: 'El nombre',
          ),
          isNull,
        );
        expect(
          InputValidators.validateNameOrSurname(
            'Hernández',
            fieldName: 'El apellido paterno',
          ),
          isNull,
        );
        expect(
          InputValidators.validateNameOrSurname(
            'Ana',
            fieldName: 'El nombre',
          ),
          isNull, // Exactamente 3 caracteres
        );
        expect(
          InputValidators.validateNameOrSurname(
            'A' * 52,
            fieldName: 'El nombre',
          ),
          isNull, // Exactamente 52 caracteres
        );

        // Casos inválidos: menos de 3 o más de 52 caracteres
        expect(
          InputValidators.validateNameOrSurname('Al', fieldName: 'El nombre'),
          contains('entre 3 y 52 caracteres'),
        );
        expect(
          InputValidators.validateNameOrSurname(
            'A' * 53,
            fieldName: 'El nombre',
          ),
          contains('entre 3 y 52 caracteres'),
        );

        // Casos inválidos: contiene números o símbolos
        expect(
          InputValidators.validateNameOrSurname(
            'Josue123',
            fieldName: 'El nombre',
          ),
          contains('solo puede contener letras'),
        );
        expect(
          InputValidators.validateNameOrSurname(
            'Pérez@',
            fieldName: 'El apellido',
          ),
          contains('solo puede contener letras'),
        );
      },
    );

    test(
      'Formateador en tiempo real lettersOnly bloquea números y símbolos al escribir',
      () {
        final formatters = AppInputFormatters.lettersOnly(maxLength: 52);
        TextEditingValue value = const TextEditingValue(text: '');
        const attempted = TextEditingValue(text: 'Juan123@# Pérez45');

        TextEditingValue current = attempted;
        for (final formatter in formatters) {
          current = formatter.formatEditUpdate(value, current);
        }

        expect(current.text, equals('Juan Pérez'));
      },
    );

    test(
      'Formateador en tiempo real digitsOnly bloquea letras y símbolos en campos numéricos',
      () {
        final formatters = AppInputFormatters.digitsOnly(maxLength: 10);
        const oldVal = TextEditingValue(text: '');
        const attempted = TextEditingValue(text: '55abc1234-5678xyz');

        TextEditingValue current = attempted;
        for (final formatter in formatters) {
          current = formatter.formatEditUpdate(oldVal, current);
        }

        expect(current.text, equals('5512345678'));
      },
    );

    test(
      'Correo electrónico: funciona con Outlook, Hotmail, Live, Gmail e institucionales y rechaza inválidos',
      () {
        expect(InputValidators.validateEmail('usuario@outlook.com'), isNull);
        expect(InputValidators.validateEmail('usuario.2026@outlook.es'), isNull);
        expect(InputValidators.validateEmail('cliente@hotmail.com'), isNull);
        expect(InputValidators.validateEmail('cliente@live.com.mx'), isNull);
        expect(InputValidators.validateEmail('cliente@gmail.com'), isNull);
        expect(InputValidators.validateEmail('alumno@utez.edu.mx'), isNull);

        expect(InputValidators.validateEmail(''), isNotNull);
        expect(InputValidators.validateEmail('correo_sin_arroba.com'), isNotNull);
        expect(InputValidators.validateEmail('usuario@dominio'), isNotNull);
        expect(InputValidators.validateEmail('<script>@outlook.com'), isNotNull);
      },
    );

    test(
      'Campos exclusivamente numéricos: Teléfono (10 dígitos), LADA (1-999), CP (5 dígitos), Cuenta (16 dígitos), OTP (6 dígitos)',
      () {
        // Teléfono
        expect(InputValidators.validatePhone10Digits('5512345678'), isNull);
        expect(InputValidators.validatePhone10Digits('551234567'), isNotNull);
        expect(InputValidators.validatePhone10Digits('55123456789'), isNotNull);
        expect(InputValidators.validatePhone10Digits('551234567A'), isNotNull);
        expect(InputValidators.validatePhone10Digits('0512345678'), isNotNull);

        // LADA
        expect(InputValidators.validateLada('52'), isNull);
        expect(InputValidators.validateLada('777'), isNull);
        expect(InputValidators.validateLada('0'), isNotNull);
        expect(InputValidators.validateLada('1000'), isNotNull);
        expect(InputValidators.validateLada('5A'), isNotNull);

        // Código Postal
        expect(InputValidators.validatePostalCode('62000'), isNull);
        expect(InputValidators.validatePostalCode('01000'), isNull);
        expect(InputValidators.validatePostalCode('1234'), isNotNull);
        expect(InputValidators.validatePostalCode('6200A'), isNotNull);

        // Cuenta Bancaria 16 dígitos
        expect(
          InputValidators.validateBankAccount16Digits('1234567890123456'),
          isNull,
        );
        expect(
          InputValidators.validateBankAccount16Digits('123456789012345A'),
          isNotNull,
        );
        expect(
          InputValidators.validateBankAccount16Digits('123456789012'),
          isNotNull,
        );

        // Código OTP 6 dígitos
        expect(InputValidators.validateOtpCode('492810'), isNull);
        expect(InputValidators.validateOtpCode('12345'), isNotNull);
        expect(InputValidators.validateOtpCode('12345A'), isNotNull);
      },
    );

    test(
      'CURP (18 caracteres), RFC (13 caracteres), Mayoría de Edad (18+) y Contraseña Segura',
      () {
        expect(InputValidators.validateCurp('PERJ900520HDFRPN09'), isNull);
        expect(InputValidators.validateCurp('PERJ900520'), isNotNull);

        expect(InputValidators.validateRfc('PERJ900520AB1'), isNull);
        expect(InputValidators.validateRfc('PERJ900520'), isNull); // Válido con 10 caracteres sin homoclave
        expect(InputValidators.validateRfc('PERJ90052'), isNotNull); // Inválido: menos de 10 caracteres
        expect(InputValidators.validateRfc('PERJ900520AB'), isNotNull); // Inválido: 12 caracteres

        final now = DateTime(2026, 11, 24);
        expect(
          InputValidators.validateAdultBirthDate(
            DateTime(2000, 1, 1),
            now: now,
          ),
          isNull,
        );
        expect(
          InputValidators.validateAdultBirthDate(
            DateTime(2015, 1, 1),
            now: now,
          ),
          contains('mayor de edad'),
        );

        expect(
          InputValidators.validateRegistrationPassword('Seguridad2026!'),
          isNull,
        );
        expect(
          InputValidators.validateRegistrationPassword('debil123'),
          isNotNull,
        );
        expect(InputValidators.validateSecurityPin('0000'), isNotNull);
      },
    );

    test(
      'Referencia de pago GestoPago según tipoReferencia del producto (t, n, a)',
      () {
        // Telefónica ('t')
        expect(
          InputValidators.validatePaymentReference(
            '5588990011',
            tipoReferencia: 't',
          ),
          isNull,
        );
        expect(
          InputValidators.validatePaymentReference(
            '558899',
            tipoReferencia: 't',
          ),
          isNotNull,
        );

        // Numérica ('n')
        expect(
          InputValidators.validatePaymentReference(
            '123456789012',
            tipoReferencia: 'n',
          ),
          isNull,
        );
        expect(
          InputValidators.validatePaymentReference(
            'ABC12345',
            tipoReferencia: 'n',
          ),
          isNotNull,
        );

        // Alfanumérica ('a')
        expect(
          InputValidators.validatePaymentReference(
            'CFE-2026-9988',
            tipoReferencia: 'a',
          ),
          isNull,
        );
      },
    );

    test(
      'UPC opcional de pago: acepta null/vacío y cadena alfanumérica de 10 caracteres con letras, rechaza solo números y longitudes diferentes',
      () {
        expect(InputValidators.validateUpcOptional(null), isNull);
        expect(InputValidators.validateUpcOptional(''), isNull);
        expect(InputValidators.validateUpcOptional('   '), isNull);
        expect(InputValidators.validateUpcOptional('GPZ8315ZT1'), isNull);
        expect(InputValidators.validateUpcOptional('K7M2P9X4Q8'), isNull);

        expect(InputValidators.validateUpcOptional('7501430289'), isNotNull);
        expect(InputValidators.validateUpcOptional('12345'), isNotNull);
        expect(InputValidators.validateUpcOptional('GPZ8315ZT12'), isNotNull);
        expect(InputValidators.validateUpcOptional('GPZ-8315ZT'), isNotNull);
      },
    );

    test(
      'Referencia de servicio (solo letras entre 15 y 36 caracteres según servicio)',
      () {
        expect(
          InputValidators.validateServiceReferenceLetters(
            'REFERENCIALUZCFESINNUMEROS',
            minLength: 15,
            maxLength: 30,
          ),
          isNull,
        );
        expect(
          InputValidators.validateServiceReferenceLetters(
            'CORTA',
            minLength: 15,
            maxLength: 30,
          ),
          isNotNull,
        );
        expect(
          InputValidators.validateServiceReferenceLetters(
            'REFERENCIACON123NUMEROS',
            minLength: 15,
            maxLength: 30,
          ),
          isNotNull,
        );
        expect(
          InputValidators.validateServiceReferenceLetters(
            'REFERENCIAMUYLARGAQUEEXCEDETREINTACARACTERES',
            minLength: 15,
            maxLength: 30,
          ),
          isNotNull,
        );
      },
    );

    test(
      'Detección automática de LADA por prefijo telefónico (México, EE.UU. e internacional)',
      () {
        final mxDolores = MexicoGeographyData.detectLadaFromPhone('4181234567');
        expect(mxDolores, isNotNull);
        expect(mxDolores!.lada, 52);
        expect(mxDolores.country, 'México');
        expect(mxDolores.displayLabel, contains('418'));

        final mxSanFelipe = MexicoGeographyData.detectLadaFromPhone('4281234567');
        expect(mxSanFelipe, isNotNull);
        expect(mxSanFelipe!.lada, 52);
        expect(mxSanFelipe.displayLabel, contains('428'));

        final mxCdmx = MexicoGeographyData.detectLadaFromPhone('5512345678');
        expect(mxCdmx, isNotNull);
        expect(mxCdmx!.lada, 52);
        expect(mxCdmx.displayLabel, contains('55'));

        final usNy = MexicoGeographyData.detectLadaFromPhone('2125551234');
        expect(usNy, isNotNull);
        expect(usNy!.lada, 1);
        expect(usNy.country, 'Estados Unidos');

        final es = MexicoGeographyData.detectLadaFromPhone('3461234567');
        expect(es, isNotNull);
        expect(es!.lada, 34);
        expect(es.country, 'España');

        final co = MexicoGeographyData.detectLadaFromPhone('5730012345');
        expect(co, isNotNull);
        expect(co!.lada, 57);
        expect(co.country, 'Colombia');
      },
    );

    test(
      'Catálogo de rango de ingreso mensual aumenta en incrementos de 5,000 MXN',
      () {
        expect(MexicoGeographyData.rangosIngresoMensual.length, 7);
        expect(
          MexicoGeographyData.rangosIngresoMensual.first.label,
          'Menor a \$5,000 MXN',
        );
        expect(
          MexicoGeographyData.rangosIngresoMensual.last.label,
          'Mayor a \$30,000 MXN',
        );
      },
    );

    test(
      'Catálogo de Geografía y Opciones Desplegables: contiene 32 estados y todas las opciones cumplen con validación estricta de letras del backend',
      () {
        expect(MexicoGeographyData.estados.length, 32);

        final backendStrictLettersRegex = RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s.]+$');

        // Todos los estados deben cumplir la regex
        for (final estado in MexicoGeographyData.estados) {
          expect(
            backendStrictLettersRegex.hasMatch(estado),
            isTrue,
            reason: 'Estado inválido: $estado',
          );
        }

        // Todos los municipios principales deben cumplir la regex
        for (final entry in MexicoGeographyData.municipiosPorEstado.entries) {
          for (final mun in entry.value) {
            expect(
              backendStrictLettersRegex.hasMatch(mun),
              isTrue,
              reason: 'Municipio inválido: $mun en estado ${entry.key}',
            );
          }
        }

        // Todas las ocupaciones deben cumplir la regex
        for (final ocupacion in MexicoGeographyData.ocupaciones) {
          expect(
            backendStrictLettersRegex.hasMatch(ocupacion),
            isTrue,
            reason: 'Ocupación inválida: $ocupacion',
          );
        }

        // Todos los países deben cumplir la regex
        for (final pais in MexicoGeographyData.paises) {
          expect(
            backendStrictLettersRegex.hasMatch(pais),
            isTrue,
            reason: 'País inválido: $pais',
          );
        }

        // LADAs y códigos postales deben ser números válidos
        for (final lada in MexicoGeographyData.ladas) {
          final ladaNum = lada['lada'] as int;
          expect(ladaNum, greaterThanOrEqualTo(1));
          expect(ladaNum, lessThanOrEqualTo(999));
        }

        expect(MexicoGeographyData.getCodigoPostalSugerido('Cuernavaca'), 62000);
        expect(MexicoGeographyData.getMunicipios('Morelos'), contains('Cuernavaca'));
        expect(MexicoGeographyData.getColonias('Cuernavaca'), contains('Centro'));
      },
    );

    test(
      'Autocompletado offline por Código Postal SEPOMEX resuelve Estado, Municipio y Colonias válidas',
      () {
        final dolores = MexicoGeographyData.lookupPostalCodeOffline('37800');
        expect(dolores, isNotNull);
        expect(dolores!.estado, 'Guanajuato');
        expect(dolores.municipio, 'Dolores Hidalgo');
        expect(dolores.colonias, isNotEmpty);

        final roma = MexicoGeographyData.lookupPostalCodeOffline('06700');
        expect(roma, isNotNull);
        expect(roma!.estado, 'Ciudad de México');
        expect(roma.municipio, 'Cuauhtémoc');
        expect(roma.colonias, contains('Roma Norte'));

        final cuerna = MexicoGeographyData.lookupPostalCodeOffline('62000');
        expect(cuerna, isNotNull);
        expect(cuerna!.estado, 'Morelos');
        expect(cuerna.municipio, 'Cuernavaca');

        final gdl = MexicoGeographyData.lookupPostalCodeOffline('44100');
        expect(gdl, isNotNull);
        expect(gdl!.estado, 'Jalisco');
        expect(gdl.municipio, 'Guadalajara');

        final mty = MexicoGeographyData.lookupPostalCodeOffline('64000');
        expect(mty, isNotNull);
        expect(mty!.estado, 'Nuevo León');
        expect(mty.municipio, 'Monterrey');

        expect(
          MexicoGeographyData.normalizeEstadoName('Distrito Federal'),
          'Ciudad de México',
        );
        expect(
          MexicoGeographyData.normalizeEstadoName('Veracruz-Llave'),
          'Veracruz',
        );
      },
    );
  });
}
