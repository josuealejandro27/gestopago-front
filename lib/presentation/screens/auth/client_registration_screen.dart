import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/data/mexico_geography_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validators/input_formatters.dart';
import '../../../core/validators/input_validators.dart';
import '../../../domain/entities/client_account_entity.dart';
import '../../providers/auth_session_provider.dart';

/// Pantalla responsiva de Registro de Cliente Bancario (`POST /clientes/agregar`).
///
/// Implementa todas las validaciones estrictas de formulario y tipos de datos:
/// - Nombre, Segundo Nombre, Apellido Paterno y Apellido Materno:
///   EXCLUSIVAMENTE letras y espacios (bloquea números y símbolos), mínimo 3 y máximo 52 caracteres.
/// - Teléfono (10 dígitos), Teléfono 2 (10 dígitos), LADA (1-3 dígitos), Código Postal (5 dígitos),
///   No. Exterior y No. Interior: EXCLUSIVAMENTE números (bloquea letras).
/// - Ingreso Mensual y Saldo Inicial: EXCLUSIVAMENTE números decimales positivos.
/// - Correo electrónico: formato válido compatible con Outlook, Hotmail, Gmail y dominios corporativos.
/// - Fecha de nacimiento: validación de mayoría de edad (18+ años).
/// - CURP (18 caracteres) y RFC (13 caracteres) con formato oficial.
class ClientRegistrationScreen extends StatefulWidget {
  const ClientRegistrationScreen({super.key});

  @override
  State<ClientRegistrationScreen> createState() =>
      _ClientRegistrationScreenState();
}

class _ClientRegistrationScreenState extends State<ClientRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _apellidoPaternoCtrl = TextEditingController();
  final _apellidoMaternoCtrl = TextEditingController();
  final _curpCtrl = TextEditingController();
  String? _curpInUseError;
  bool _isCheckingCurp = false;
  Timer? _curpDebounceTimer;

  final _rfcCtrl = TextEditingController();
  String? _rfcInUseError;
  bool _isCheckingRfc = false;
  Timer? _rfcDebounceTimer;

  final _correoCtrl = TextEditingController();
  String? _emailInUseError;
  bool _isCheckingEmail = false;
  Timer? _emailDebounceTimer;
  int _selectedLada = 55;
  final _telefonoCtrl = TextEditingController();
  final _telefono2Ctrl = TextEditingController();

  // Domicilio asistido con listas desplegables
  String _selectedTipoVialidad = 'Avenida';
  final _calleCtrl = TextEditingController(text: 'Revolución');
  final _noExteriorCtrl = TextEditingController(text: '100');
  final _noInteriorCtrl = TextEditingController();
  final _cpCtrl = TextEditingController(text: '62000');

  String _selectedEstado = 'Morelos';
  late List<String> _municipios;
  String _selectedMunicipio = 'Cuernavaca';
  late List<String> _colonias;
  final _coloniaCtrl = TextEditingController(text: 'Centro');
  final _coloniaFocusNode = FocusNode();
  final _paisCtrl = TextEditingController(text: 'México');
  final _paisFocusNode = FocusNode();

  // Perfil laboral y bancario
  String _selectedOcupacion = 'Empleado del Sector Privado';
  final _empresaCtrl = TextEditingController(text: 'Corporativo Nacional');
  final _ingresoMensualCtrl = TextEditingController(text: '25000.00');
  final _saldoInicialCtrl = TextEditingController(text: '1500.00');
  final _passwordCtrl = TextEditingController();

  DateTime? _fechaNacimiento = DateTime(1998, 5, 20);
  int _selectedGeneroId = 1;
  int _selectedNacionalidadId = 1;
  int _selectedEstadoCivilId = 1;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _municipios = MexicoGeographyData.getMunicipios(_selectedEstado);
    _colonias = MexicoGeographyData.getColonias(_selectedMunicipio);
    _coloniaCtrl.text = _colonias.isNotEmpty ? _colonias.first : 'Centro';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthSessionProvider>().loadDemographicCatalogs();
    });
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _segundoNombreCtrl.dispose();
    _apellidoPaternoCtrl.dispose();
    _apellidoMaternoCtrl.dispose();
    _curpDebounceTimer?.cancel();
    _curpCtrl.dispose();
    _rfcDebounceTimer?.cancel();
    _rfcCtrl.dispose();
    _emailDebounceTimer?.cancel();
    _correoCtrl.dispose();
    _telefonoCtrl.dispose();
    _telefono2Ctrl.dispose();
    _calleCtrl.dispose();
    _noExteriorCtrl.dispose();
    _noInteriorCtrl.dispose();
    _coloniaCtrl.dispose();
    _coloniaFocusNode.dispose();
    _paisCtrl.dispose();
    _paisFocusNode.dispose();
    _cpCtrl.dispose();
    _empresaCtrl.dispose();
    _ingresoMensualCtrl.dispose();
    _saldoInicialCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _onCurpChanged(String value) {
    _curpDebounceTimer?.cancel();
    final trimmed = value.trim().toUpperCase();
    if (InputValidators.validateCurp(trimmed) != null) {
      if (_curpInUseError != null) {
        setState(() => _curpInUseError = null);
      }
      return;
    }

    _curpDebounceTimer = Timer(const Duration(milliseconds: 400), () async {
      setState(() => _isCheckingCurp = true);
      final exists =
          await context.read<AuthSessionProvider>().checkCurpExists(trimmed);
      if (!mounted) return;
      setState(() {
        _isCheckingCurp = false;
        _curpInUseError = exists
            ? 'Esta CURP ya se encuentra registrada en otra cuenta'
            : null;
      });
      _formKey.currentState?.validate();
    });
  }

  void _onRfcChanged(String value) {
    _rfcDebounceTimer?.cancel();
    final trimmed = value.trim().toUpperCase();
    if (InputValidators.validateRfc(trimmed) != null) {
      if (_rfcInUseError != null) {
        setState(() => _rfcInUseError = null);
      }
      return;
    }

    _rfcDebounceTimer = Timer(const Duration(milliseconds: 400), () async {
      setState(() => _isCheckingRfc = true);
      final exists =
          await context.read<AuthSessionProvider>().checkRfcExists(trimmed);
      if (!mounted) return;
      setState(() {
        _isCheckingRfc = false;
        _rfcInUseError = exists
            ? 'Este RFC ya se encuentra registrado en otra cuenta'
            : null;
      });
      _formKey.currentState?.validate();
    });
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final eighteenYearsAgo = DateTime(now.year - 18, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaNacimiento ?? DateTime(1998, 5, 20),
      firstDate: DateTime(1920),
      lastDate: eighteenYearsAgo,
      helpText: 'Selecciona fecha de nacimiento (Mayor de 18 años)',
    );
    if (picked != null) {
      setState(() => _fechaNacimiento = picked);
    }
  }

  void _onEmailChanged(String value) {
    _emailDebounceTimer?.cancel();
    final trimmed = value.trim();
    if (InputValidators.validateEmail(trimmed) != null) {
      if (_emailInUseError != null) {
        setState(() => _emailInUseError = null);
      }
      return;
    }

    _emailDebounceTimer = Timer(const Duration(milliseconds: 400), () async {
      setState(() => _isCheckingEmail = true);
      final exists =
          await context.read<AuthSessionProvider>().checkEmailExists(trimmed);
      if (!mounted) return;
      setState(() {
        _isCheckingEmail = false;
        _emailInUseError = exists
            ? 'Este correo ya se encuentra registrado en otra cuenta'
            : null;
      });
      _formKey.currentState?.validate();
    });
  }

  Future<void> _submitRegistration() async {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthSessionProvider>();
    auth.clearError();

    final birthError = InputValidators.validateAdultBirthDate(_fechaNacimiento);
    if (birthError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(birthError),
          backgroundColor: AppTheme.crimsonError,
        ),
      );
      return;
    }

    if (_isCheckingCurp || _isCheckingRfc || _isCheckingEmail) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Verificando disponibilidad de datos, espera un momento...',
          ),
          backgroundColor: AppTheme.amberWarning,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Por favor corrige los campos marcados en rojo antes de continuar.',
          ),
          backgroundColor: AppTheme.crimsonError,
        ),
      );
      return;
    }

    final fullCalle =
        '$_selectedTipoVialidad ${_calleCtrl.text.trim()}'.trim();
    final coloniaFinal = _coloniaCtrl.text.trim();
    final paisFinal =
        _paisCtrl.text.trim().isNotEmpty ? _paisCtrl.text.trim() : 'México';

    final params = ClienteRegistrationParams(
      nombre: _nombreCtrl.text.trim(),
      segundoNombre: _segundoNombreCtrl.text.trim().isEmpty
          ? null
          : _segundoNombreCtrl.text.trim(),
      apellidoPaterno: _apellidoPaternoCtrl.text.trim(),
      apellidoMaterno: _apellidoMaternoCtrl.text.trim(),
      fechaNacimiento: _fechaNacimiento!,
      curp: _curpCtrl.text.trim().toUpperCase(),
      rfc: _rfcCtrl.text.trim().toUpperCase(),
      generoId: _selectedGeneroId,
      nacionalidadId: _selectedNacionalidadId,
      estadoCivilId: _selectedEstadoCivilId,
      correo: _correoCtrl.text.trim(),
      lada: _selectedLada,
      numeroTelefono: int.parse(_telefonoCtrl.text.trim()),
      numeroTelefono2: _telefono2Ctrl.text.trim().isEmpty
          ? null
          : int.parse(_telefono2Ctrl.text.trim()),
      calle: fullCalle,
      noExterior: int.parse(_noExteriorCtrl.text.trim()),
      noInterior: _noInteriorCtrl.text.trim().isEmpty
          ? null
          : int.parse(_noInteriorCtrl.text.trim()),
      colonia: coloniaFinal,
      municipio: _selectedMunicipio,
      estado: _selectedEstado,
      cp: int.parse(_cpCtrl.text.trim()),
      pais: paisFinal,
      ocupacion: _selectedOcupacion,
      empresa: _empresaCtrl.text.trim(),
      ingresoMensual: double.parse(_ingresoMensualCtrl.text.trim()),
      saldoInicial: double.parse(_saldoInicialCtrl.text.trim()),
      password: _passwordCtrl.text,
    );

    final created = await auth.registerClient(params);
    if (created != null && mounted) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: AppTheme.emeraldSuccess),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Cliente y Cuenta Registrados',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          content: Text(
            'El cliente ${created.nombreCompleto} fue registrado exitosamente.\n\n'
            '• Correo de acceso: ${created.correo}\n'
            '• Cuenta asignada: ${created.numeroCuenta ?? "Generada en servidor"}\n'
            '• Saldo disponible: \$${created.saldo.toStringAsFixed(2)} MXN\n\n'
            'Ahora puedes iniciar sesión con tu correo y contraseña y completar la verificación 2FA.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Ir a Iniciar Sesión'),
            ),
          ],
        ),
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionProvider>();
    final generos = auth.generos.isNotEmpty
        ? auth.generos
        : const [
            CatalogOptionEntity(id: 1, nombre: 'Masculino'),
            CatalogOptionEntity(id: 2, nombre: 'Femenino'),
            CatalogOptionEntity(id: 3, nombre: 'Otro'),
            CatalogOptionEntity(id: 10, nombre: 'Prefiero no decirlo'),
          ];
    final paises = auth.paises.isNotEmpty
        ? auth.paises
        : const [
            CatalogOptionEntity(id: 1, nombre: 'México'),
            CatalogOptionEntity(id: 2, nombre: 'Estados Unidos'),
            CatalogOptionEntity(id: 3, nombre: 'Canadá'),
            CatalogOptionEntity(id: 4, nombre: 'España'),
            CatalogOptionEntity(id: 5, nombre: 'Colombia'),
            CatalogOptionEntity(id: 6, nombre: 'Argentina'),
          ];
    final estadosCiviles = auth.estadosCiviles.isNotEmpty
        ? auth.estadosCiviles
        : const [
            CatalogOptionEntity(id: 1, nombre: 'Soltero(a)'),
            CatalogOptionEntity(id: 2, nombre: 'Casado(a)'),
            CatalogOptionEntity(id: 3, nombre: 'Divorciado(a)'),
            CatalogOptionEntity(id: 4, nombre: 'Viudo(a)'),
            CatalogOptionEntity(id: 11, nombre: 'Unión libre'),
            CatalogOptionEntity(id: 12, nombre: 'Separado(a)'),
            CatalogOptionEntity(id: 13, nombre: 'Concubinato'),
            CatalogOptionEntity(id: 14, nombre: 'Sociedad de convivencia'),
          ];

    return Scaffold(
      backgroundColor: AppTheme.surfaceSlate,
      appBar: AppBar(
        title: const Text(
          'Registro de Cliente y Apertura de Cuenta',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Alta de Cliente Bancario',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 18),

                      if (auth.errorMessage != null ||
                          (auth.fieldErrors != null &&
                              auth.fieldErrors!.isNotEmpty)) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.error_outline_rounded,
                                      color: AppTheme.crimsonError, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      auth.errorMessage ??
                                          'Se encontraron errores de validación (VALIDATION_ERROR)',
                                      style: const TextStyle(
                                        color: Color(0xFF991B1B),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (auth.fieldErrors != null &&
                                  auth.fieldErrors!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                const Divider(color: Color(0xFFFECACA)),
                                ...auth.fieldErrors!.entries.map(
                                  (e) => Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      '• ${e.key}: ${e.value}',
                                      style: const TextStyle(
                                        color: Color(0xFF7F1D1D),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // SECCIÓN 1: DATOS PERSONALES
                      _buildSectionHeader(
                        Icons.badge_rounded,
                        '1. Datos Personales',
                      ),
                      const SizedBox(height: 14),
                      _buildResponsiveGrid([
                        TextFormField(
                          key: const Key('reg_nombre_field'),
                          controller: _nombreCtrl,
                          inputFormatters:
                              AppInputFormatters.lettersOnly(maxLength: 52),
                          decoration: const InputDecoration(
                            labelText: 'Primer Nombre *',
                            hintText: 'Ej. Juan',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) =>
                              InputValidators.validateNameOrSurname(
                            v,
                            fieldName: 'El nombre',
                          ),
                        ),
                        TextFormField(
                          key: const Key('reg_segundo_nombre_field'),
                          controller: _segundoNombreCtrl,
                          inputFormatters:
                              AppInputFormatters.lettersOnly(maxLength: 52),
                          decoration: const InputDecoration(
                            labelText: 'Segundo Nombre (Opcional)',
                            hintText: 'Ej. Carlos',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) =>
                              InputValidators.validateOptionalSecondName(v),
                        ),
                        TextFormField(
                          key: const Key('reg_apellido_paterno_field'),
                          controller: _apellidoPaternoCtrl,
                          inputFormatters:
                              AppInputFormatters.lettersOnly(maxLength: 52),
                          decoration: const InputDecoration(
                            labelText: 'Apellido Paterno *',
                            hintText: 'Ej. Pérez',
                            prefixIcon: Icon(Icons.family_restroom_rounded),
                          ),
                          validator: (v) =>
                              InputValidators.validateNameOrSurname(
                            v,
                            fieldName: 'El apellido paterno',
                          ),
                        ),
                        TextFormField(
                          key: const Key('reg_apellido_materno_field'),
                          controller: _apellidoMaternoCtrl,
                          inputFormatters:
                              AppInputFormatters.lettersOnly(maxLength: 52),
                          decoration: const InputDecoration(
                            labelText: 'Apellido Materno *',
                            hintText: 'Ej. López',
                            prefixIcon: Icon(Icons.family_restroom_rounded),
                          ),
                          validator: (v) =>
                              InputValidators.validateNameOrSurname(
                            v,
                            fieldName: 'El apellido materno',
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      _buildResponsiveGrid([
                        InkWell(
                          onTap: _pickBirthDate,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText:
                                  'Fecha de Nacimiento (Mayor de 18 años) *',
                              prefixIcon:
                                  const Icon(Icons.calendar_today_rounded),
                              errorText: InputValidators.validateAdultBirthDate(
                                _fechaNacimiento,
                              ),
                            ),
                            child: Text(
                              _fechaNacimiento != null
                                  ? DateFormat('yyyy-MM-dd')
                                      .format(_fechaNacimiento!)
                                  : 'Seleccionar fecha',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                        ),
                        DropdownButtonFormField<int>(
                          initialValue:
                              generos.any((g) => g.id == _selectedGeneroId)
                                  ? _selectedGeneroId
                                  : generos.first.id,
                          decoration: const InputDecoration(
                            labelText: 'Género *',
                            prefixIcon: Icon(Icons.wc_rounded),
                          ),
                          items: generos
                              .map(
                                (g) => DropdownMenuItem(
                                  value: g.id,
                                  child: Text(g.nombre),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedGeneroId = v);
                            }
                          },
                        ),
                        DropdownButtonFormField<int>(
                          initialValue:
                              paises.any((p) => p.id == _selectedNacionalidadId)
                                  ? _selectedNacionalidadId
                                  : paises.first.id,
                          decoration: const InputDecoration(
                            labelText: 'Nacionalidad / País *',
                            prefixIcon: Icon(Icons.flag_outlined),
                          ),
                          items: paises
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p.id,
                                  child: Text(p.nombre),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedNacionalidadId = v);
                            }
                          },
                        ),
                        DropdownButtonFormField<int>(
                          initialValue: estadosCiviles
                                  .any((e) => e.id == _selectedEstadoCivilId)
                              ? _selectedEstadoCivilId
                              : estadosCiviles.first.id,
                          decoration: const InputDecoration(
                            labelText: 'Estado Civil *',
                            prefixIcon: Icon(Icons.favorite_border_rounded),
                          ),
                          items: estadosCiviles
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e.id,
                                  child: Text(e.nombre),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedEstadoCivilId = v);
                            }
                          },
                        ),
                      ]),
                      const SizedBox(height: 14),
                      _buildResponsiveGrid([
                        TextFormField(
                          key: const Key('reg_curp_field'),
                          controller: _curpCtrl,
                          onChanged: _onCurpChanged,
                          inputFormatters:
                              AppInputFormatters.upperCaseAlphanumeric(
                            maxLength: 18,
                          ),
                          decoration: InputDecoration(
                            labelText: 'CURP (18 caracteres) *',
                            hintText: 'PERJ980520HDFRRN09',
                            prefixIcon:
                                const Icon(Icons.assignment_ind_outlined),
                            suffixIcon: _isCheckingCurp
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          validator: (val) {
                            final formatErr = InputValidators.validateCurp(val);
                            if (formatErr != null) return formatErr;
                            if (_curpInUseError != null) {
                              return _curpInUseError;
                            }
                            return null;
                          },
                        ),
                        TextFormField(
                          key: const Key('reg_rfc_field'),
                          controller: _rfcCtrl,
                          onChanged: _onRfcChanged,
                          inputFormatters:
                              AppInputFormatters.upperCaseAlphanumeric(
                            maxLength: 13,
                          ),
                          decoration: InputDecoration(
                            labelText: 'RFC con Homoclave (13 caracteres) *',
                            hintText: 'PERJ980520AB1',
                            prefixIcon:
                                const Icon(Icons.receipt_long_outlined),
                            suffixIcon: _isCheckingRfc
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          validator: (val) {
                            final formatErr = InputValidators.validateRfc(val);
                            if (formatErr != null) return formatErr;
                            if (_rfcInUseError != null) {
                              return _rfcInUseError;
                            }
                            return null;
                          },
                        ),
                      ]),

                      const SizedBox(height: 24),
                      // SECCIÓN 2: DATOS DE CONTACTO
                      _buildSectionHeader(
                        Icons.contact_mail_rounded,
                        '2. Contacto (Correo y Teléfonos)',
                      ),
                      const SizedBox(height: 14),
                      _buildResponsiveGrid([
                        TextFormField(
                          key: const Key('reg_correo_field'),
                          controller: _correoCtrl,
                          onChanged: _onEmailChanged,
                          keyboardType: TextInputType.emailAddress,
                          inputFormatters:
                              AppInputFormatters.noSpaces(maxLength: 100),
                          decoration: InputDecoration(
                            labelText: 'Correo Electrónico (2FA OTP) *',
                            hintText: 'usuario@outlook.com / usuario@gmail.com',
                            prefixIcon: const Icon(Icons.email_outlined),
                            suffixIcon: _isCheckingEmail
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          validator: (val) {
                            final formatErr =
                                InputValidators.validateEmail(val);
                            if (formatErr != null) return formatErr;
                            if (_emailInUseError != null) {
                              return _emailInUseError;
                            }
                            return null;
                          },
                        ),
                        DropdownButtonFormField<int>(
                          key: const Key('reg_lada_field'),
                          initialValue: _selectedLada,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'LADA Telefónica *',
                            prefixIcon: Icon(Icons.dialpad_rounded),
                          ),
                          items: MexicoGeographyData.ladas
                              .map(
                                (item) => DropdownMenuItem<int>(
                                  value: item['lada'] as int,
                                  child: Text(
                                    item['nombre'] as String,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedLada = v);
                            }
                          },
                        ),
                        TextFormField(
                          key: const Key('reg_telefono_field'),
                          controller: _telefonoCtrl,
                          keyboardType: TextInputType.phone,
                          inputFormatters:
                              AppInputFormatters.digitsOnly(maxLength: 10),
                          decoration: const InputDecoration(
                            labelText: 'Teléfono Principal (10 dígitos) *',
                            hintText: '5512345678',
                            prefixIcon: Icon(Icons.phone_android_rounded),
                          ),
                          validator: (v) =>
                              InputValidators.validatePhone10Digits(v),
                        ),
                        TextFormField(
                          key: const Key('reg_telefono2_field'),
                          controller: _telefono2Ctrl,
                          keyboardType: TextInputType.phone,
                          inputFormatters:
                              AppInputFormatters.digitsOnly(maxLength: 10),
                          decoration: const InputDecoration(
                            labelText: 'Teléfono Alternativo (Opcional)',
                            hintText: '10 dígitos numéricos',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: (v) =>
                              InputValidators.validatePhone10Digits(
                            v,
                            required: false,
                            fieldName: 'El teléfono alternativo',
                          ),
                        ),
                      ]),

                      const SizedBox(height: 24),
                      // SECCIÓN 3: DOMICILIO ASISTIDO CON LISTAS DESPLEGABLES
                      _buildSectionHeader(
                        Icons.home_work_outlined,
                        '3. Domicilio del Titular (Selección Asistida por Listas Desplegables)',
                      ),
                      const SizedBox(height: 14),
                      _buildResponsiveGrid([
                        DropdownButtonFormField<String>(
                          initialValue: _selectedTipoVialidad,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Tipo de Vialidad *',
                            prefixIcon: Icon(Icons.alt_route_rounded),
                          ),
                          items: MexicoGeographyData.tiposVialidad
                              .map(
                                (v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(v, overflow: TextOverflow.ellipsis),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedTipoVialidad = v);
                            }
                          },
                        ),
                        TextFormField(
                          controller: _calleCtrl,
                          inputFormatters:
                              AppInputFormatters.safeText(maxLength: 100),
                          decoration: const InputDecoration(
                            labelText: 'Nombre de la Calle / Vía *',
                            hintText: 'Ej. Revolución, Juárez, Morelos',
                            prefixIcon: Icon(Icons.signpost_outlined),
                          ),
                          validator: (v) =>
                              InputValidators.validateSafeAddressOrCompany(
                            v,
                            fieldName: 'La calle',
                          ),
                        ),
                        TextFormField(
                          controller: _noExteriorCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters:
                              AppInputFormatters.digitsOnly(maxLength: 5),
                          decoration: const InputDecoration(
                            labelText: 'No. Exterior *',
                            hintText: '100',
                            prefixIcon: Icon(Icons.numbers_rounded),
                          ),
                          validator: (v) =>
                              InputValidators.validateBuildingNumber(
                            v,
                            fieldName: 'El número exterior',
                          ),
                        ),
                        TextFormField(
                          controller: _noInteriorCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters:
                              AppInputFormatters.digitsOnly(maxLength: 5),
                          decoration: const InputDecoration(
                            labelText: 'No. Interior (Opcional)',
                            hintText: '2B',
                            prefixIcon: Icon(Icons.numbers_rounded),
                          ),
                          validator: (v) =>
                              InputValidators.validateBuildingNumber(
                            v,
                            fieldName: 'El número interior',
                            required: false,
                          ),
                        ),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedEstado,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Estado *',
                            prefixIcon: Icon(Icons.place_outlined),
                          ),
                          items: MexicoGeographyData.estados
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(e, overflow: TextOverflow.ellipsis),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() {
                                _selectedEstado = v;
                                _municipios =
                                    MexicoGeographyData.getMunicipios(v);
                                _selectedMunicipio = _municipios.first;
                                _colonias = MexicoGeographyData.getColonias(
                                    _selectedMunicipio);
                                _coloniaCtrl.text = _colonias.isNotEmpty
                                    ? _colonias.first
                                    : 'Centro';
                                _cpCtrl.text = MexicoGeographyData
                                        .getCodigoPostalSugerido(
                                            _selectedMunicipio)
                                    .toString()
                                    .padLeft(5, '0');
                              });
                            }
                          },
                        ),
                        DropdownButtonFormField<String>(
                          key: ValueKey('municipio_$_selectedEstado'),
                          initialValue: _municipios.contains(_selectedMunicipio)
                              ? _selectedMunicipio
                              : _municipios.first,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Municipio / Alcaldía *',
                            prefixIcon: Icon(Icons.map_outlined),
                          ),
                          items: _municipios
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m,
                                  child: Text(m, overflow: TextOverflow.ellipsis),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() {
                                _selectedMunicipio = v;
                                _colonias =
                                    MexicoGeographyData.getColonias(v);
                                _coloniaCtrl.text = _colonias.isNotEmpty
                                    ? _colonias.first
                                    : 'Centro';
                                _cpCtrl.text = MexicoGeographyData
                                        .getCodigoPostalSugerido(v)
                                    .toString()
                                    .padLeft(5, '0');
                              });
                            }
                          },
                        ),
                        RawAutocomplete<String>(
                          textEditingController: _coloniaCtrl,
                          focusNode: _coloniaFocusNode,
                          optionsBuilder: (TextEditingValue textEditingValue) {
                            final query =
                                textEditingValue.text.trim().toLowerCase();
                            if (query.isEmpty) {
                              return _colonias;
                            }
                            final starts = _colonias.where(
                              (c) => c.toLowerCase().startsWith(query),
                            );
                            final contains = _colonias.where(
                              (c) =>
                                  !c.toLowerCase().startsWith(query) &&
                                  c.toLowerCase().contains(query),
                            );
                            return [...starts, ...contains];
                          },
                          onSelected: (String selection) {
                            _coloniaCtrl.text = selection;
                          },
                          optionsViewBuilder: (context, onSelected, options) {
                            return Align(
                              alignment: Alignment.topLeft,
                              child: Material(
                                elevation: 6,
                                borderRadius: BorderRadius.circular(10),
                                color: Colors.white,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 220,
                                    maxWidth: 360,
                                  ),
                                  child: ListView.separated(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    shrinkWrap: true,
                                    itemCount: options.length,
                                    separatorBuilder: (_, __) =>
                                        const Divider(height: 1),
                                    itemBuilder: (context, index) {
                                      final opt = options.elementAt(index);
                                      return ListTile(
                                        dense: true,
                                        title: Text(
                                          opt,
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                        onTap: () => onSelected(opt),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            );
                          },
                          fieldViewBuilder:
                              (context, controller, focusNode, onFieldSubmitted) {
                            return TextFormField(
                              controller: controller,
                              focusNode: focusNode,
                              inputFormatters:
                                  AppInputFormatters.safeText(maxLength: 100),
                              decoration: const InputDecoration(
                                labelText: 'Colonia *',
                                hintText: 'Selecciona o escribe tu colonia',
                                prefixIcon: Icon(Icons.location_city_rounded),
                              ),
                              validator: (v) =>
                                  InputValidators.validateSafeAddressOrCompany(
                                v,
                                fieldName: 'La colonia',
                              ),
                            );
                          },
                        ),
                        TextFormField(
                          controller: _cpCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters:
                              AppInputFormatters.digitsOnly(maxLength: 5),
                          decoration: const InputDecoration(
                            labelText: 'Código Postal (5 dígitos) *',
                            hintText: '62000',
                            helperText: 'Autocompletado según municipio',
                            prefixIcon: Icon(Icons.markunread_mailbox_outlined),
                          ),
                          validator: InputValidators.validatePostalCode,
                        ),
                        RawAutocomplete<String>(
                          textEditingController: _paisCtrl,
                          focusNode: _paisFocusNode,
                          optionsBuilder: (TextEditingValue textEditingValue) {
                            final query =
                                textEditingValue.text.trim().toLowerCase();
                            final allPaises = MexicoGeographyData.paises;
                            if (query.isEmpty) {
                              return allPaises;
                            }
                            final starts = allPaises.where(
                              (p) => p.toLowerCase().startsWith(query),
                            );
                            final contains = allPaises.where(
                              (p) =>
                                  !p.toLowerCase().startsWith(query) &&
                                  p.toLowerCase().contains(query),
                            );
                            return [...starts, ...contains];
                          },
                          onSelected: (String selection) {
                            _paisCtrl.text = selection;
                          },
                          optionsViewBuilder: (context, onSelected, options) {
                            return Align(
                              alignment: Alignment.topLeft,
                              child: Material(
                                elevation: 6,
                                borderRadius: BorderRadius.circular(10),
                                color: Colors.white,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 220,
                                    maxWidth: 360,
                                  ),
                                  child: ListView.separated(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    shrinkWrap: true,
                                    itemCount: options.length,
                                    separatorBuilder: (_, __) =>
                                        const Divider(height: 1),
                                    itemBuilder: (context, index) {
                                      final opt = options.elementAt(index);
                                      return ListTile(
                                        dense: true,
                                        title: Text(
                                          opt,
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                        onTap: () => onSelected(opt),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            );
                          },
                          fieldViewBuilder:
                              (context, controller, focusNode, onFieldSubmitted) {
                            return TextFormField(
                              controller: controller,
                              focusNode: focusNode,
                              inputFormatters:
                                  AppInputFormatters.lettersOnly(
                                maxLength: 100,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'País *',
                                hintText:
                                    'Escribe para filtrar (ej. México, España...)',
                                prefixIcon: Icon(Icons.public_rounded),
                              ),
                              validator: (v) =>
                                  InputValidators.validateLettersField(
                                v,
                                fieldName: 'El país',
                                maxLength: 100,
                              ),
                            );
                          },
                        ),
                      ]),

                      const SizedBox(height: 24),
                      // SECCIÓN 4: INFORMACIÓN LABORAL, CUENTA Y CONTRASEÑA
                      _buildSectionHeader(
                        Icons.account_balance_rounded,
                        '4. Datos Laborales, Saldo Inicial y Contraseña Segura',
                      ),
                      const SizedBox(height: 14),
                      _buildResponsiveGrid([
                        DropdownButtonFormField<String>(
                          initialValue: _selectedOcupacion,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Ocupación / Profesión *',
                            prefixIcon: Icon(Icons.work_outline_rounded),
                          ),
                          items: MexicoGeographyData.ocupaciones
                              .map(
                                (o) => DropdownMenuItem(
                                  value: o,
                                  child: Text(o, overflow: TextOverflow.ellipsis),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedOcupacion = v);
                            }
                          },
                        ),
                        TextFormField(
                          controller: _empresaCtrl,
                          inputFormatters:
                              AppInputFormatters.safeText(maxLength: 250),
                          decoration: const InputDecoration(
                            labelText: 'Empresa o Institución *',
                            prefixIcon: Icon(Icons.business_rounded),
                          ),
                          validator: (v) =>
                              InputValidators.validateSafeAddressOrCompany(
                            v,
                            fieldName: 'La empresa',
                            maxLength: 250,
                          ),
                        ),
                        TextFormField(
                          controller: _ingresoMensualCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: AppInputFormatters.decimalAmount(
                            maxIntegers: 6,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Ingreso Mensual (MXN) *',
                            prefixIcon: Icon(Icons.attach_money_rounded),
                            helperText: 'Ingreso mensual bruto',
                          ),
                          validator: (v) =>
                              InputValidators.validateDecimalAmount(
                            v,
                            fieldName: 'El ingreso mensual',
                            maxIntegers: 6,
                          ),
                        ),
                        TextFormField(
                          controller: _saldoInicialCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: AppInputFormatters.decimalAmount(
                            maxIntegers: 8,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Saldo Inicial de Cuenta (MXN) *',
                            prefixIcon:
                                Icon(Icons.account_balance_wallet_outlined),
                            helperText: 'Saldo para realizar compras GestoPago',
                          ),
                          validator: (v) =>
                              InputValidators.validateDecimalAmount(
                            v,
                            fieldName: 'El saldo inicial',
                            maxIntegers: 8,
                            allowZero: true,
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('reg_password_field'),
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(100),
                        ],
                        decoration: InputDecoration(
                          labelText:
                              'Contraseña y PIN de Autorización Financiera *',
                          hintText: 'Ej. Seguridad2026!',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          helperText:
                              'Mínimo 8 caracteres, 1 mayúscula, 1 minúscula, 1 número y 1 símbolo (@\$!%*?&)',
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        validator: InputValidators.validateRegistrationPassword,
                      ),
                      const SizedBox(height: 24),

                      ElevatedButton.icon(
                        key: const Key('reg_submit_button'),
                        onPressed:
                            auth.isLoading ? null : _submitRegistration,
                        icon: auth.isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.how_to_reg_rounded),
                        label: Text(
                          auth.isLoading
                              ? 'Registrando cliente y cuenta en servidor...'
                              : 'Completar Registro y Abrir Cuenta Bancaria',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.royalBlue, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: AppTheme.royalBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponsiveGrid(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTwoColumns = constraints.maxWidth >= 560;
        if (!isTwoColumns) {
          return Column(
            children: children
                .map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: w,
                  ),
                )
                .toList(),
          );
        }

        final rows = <Widget>[];
        for (int i = 0; i < children.length; i += 2) {
          final first = children[i];
          final second = (i + 1 < children.length) ? children[i + 1] : null;
          rows.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: first),
                  const SizedBox(width: 14),
                  Expanded(child: second ?? const SizedBox.shrink()),
                ],
              ),
            ),
          );
        }
        return Column(children: rows);
      },
    );
  }
}
