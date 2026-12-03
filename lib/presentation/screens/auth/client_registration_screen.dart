import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/data/mexico_geography_data.dart';
import '../../../core/services/postal_code_lookup_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validators/input_formatters.dart';
import '../../../core/validators/input_validators.dart';
import '../../../domain/entities/client_account_entity.dart';
import '../../providers/auth_session_provider.dart';

/// Pantalla responsiva de Registro de Cliente Bancario (`POST /clientes/agregar`)
/// estructurada en 4 etapas secuenciales con validación campo por campo.
///
/// Etapas obligatorias:
/// 1. Datos Personales (identidad, fecha de nacimiento, CURP y RFC)
/// 2. Contacto (correo 2FA, LADA y teléfonos)
/// 3. Domicilio (autocompletado desde Código Postal + catálogos y calle libre)
/// 4. Datos Laborales y Contraseña Segura (saldo inicial $500.00 MXN por defecto)
class ClientRegistrationScreen extends StatefulWidget {
  const ClientRegistrationScreen({super.key});

  @override
  State<ClientRegistrationScreen> createState() =>
      _ClientRegistrationScreenState();
}

class _ValidatedFieldRef {
  final GlobalKey<FormFieldState<String>> key;
  final FocusNode focusNode;

  const _ValidatedFieldRef(this.key, this.focusNode);
}

class _ClientRegistrationScreenState extends State<ClientRegistrationScreen> {
  static const List<String> _stepFullTitles = [
    'Datos Personales',
    'Contacto',
    'Domicilio',
    'Laboral y Seguridad',
  ];

  static const List<String> _stepShortTitles = [
    'Datos',
    'Contacto',
    'Domicilio',
    'Seguridad',
  ];

  final _scrollController = ScrollController();
  int _currentStep = 0;
  bool _isValidatingStep = false;

  final List<GlobalKey<FormState>> _stepFormKeys =
      List.generate(4, (_) => GlobalKey<FormState>());

  // Etapa 1: Datos Personales
  final _nombreFieldKey = GlobalKey<FormFieldState<String>>();
  final _segundoNombreFieldKey = GlobalKey<FormFieldState<String>>();
  final _apellidoPaternoFieldKey = GlobalKey<FormFieldState<String>>();
  final _apellidoMaternoFieldKey = GlobalKey<FormFieldState<String>>();
  final _curpFieldKey = GlobalKey<FormFieldState<String>>();
  final _rfcFieldKey = GlobalKey<FormFieldState<String>>();

  final _nombreFocusNode = FocusNode();
  final _segundoNombreFocusNode = FocusNode();
  final _apellidoPaternoFocusNode = FocusNode();
  final _apellidoMaternoFocusNode = FocusNode();
  final _curpFocusNode = FocusNode();
  final _rfcFocusNode = FocusNode();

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

  DateTime? _fechaNacimiento = DateTime(1998, 5, 20);
  int _selectedGeneroId = 1;
  int _selectedEstadoCivilId = 1;

  // Etapa 2: Contacto
  final _correoFieldKey = GlobalKey<FormFieldState<String>>();
  final _telefonoFieldKey = GlobalKey<FormFieldState<String>>();
  final _telefono2FieldKey = GlobalKey<FormFieldState<String>>();

  final _correoFocusNode = FocusNode();
  final _telefonoFocusNode = FocusNode();
  final _telefono2FocusNode = FocusNode();

  final _correoCtrl = TextEditingController();
  String? _emailInUseError;
  bool _isCheckingEmail = false;
  Timer? _emailDebounceTimer;
  int _selectedLada = 52;
  final _ladaDisplayCtrl = TextEditingController(
    text: 'Se detectará al escribir el teléfono',
  );
  final _telefonoCtrl = TextEditingController();
  final _telefono2Ctrl = TextEditingController();

  // Etapa 3: Domicilio (CP automático + catálogos, calle libre)
  final _cpFieldKey = GlobalKey<FormFieldState<String>>();
  final _calleFieldKey = GlobalKey<FormFieldState<String>>();
  final _noExteriorFieldKey = GlobalKey<FormFieldState<String>>();
  final _noInteriorFieldKey = GlobalKey<FormFieldState<String>>();

  final _cpFocusNode = FocusNode();
  final _calleFocusNode = FocusNode();
  final _noExteriorFocusNode = FocusNode();
  final _noInteriorFocusNode = FocusNode();

  final _cpCtrl = TextEditingController();
  final _calleCtrl = TextEditingController();
  final _noExteriorCtrl = TextEditingController();
  final _noInteriorCtrl = TextEditingController();

  String _selectedPais = 'México';
  String _selectedEstado = 'Morelos';
  late List<String> _municipios;
  String _selectedMunicipio = 'Cuernavaca';
  late List<String> _colonias;
  String _selectedColonia = 'Centro';
  String _selectedTipoVialidad = 'Avenida';

  Timer? _cpDebounceTimer;
  bool _isLookingUpCp = false;
  bool _isGeoLockedByCp = false;
  String? _cpLookupFeedback;
  int _cpLookupSeq = 0;

  // Etapa 4: Perfil laboral y seguridad
  final _empresaFieldKey = GlobalKey<FormFieldState<String>>();
  final _passwordFieldKey = GlobalKey<FormFieldState<String>>();

  final _empresaFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  String _selectedOcupacion = 'Empleado del Sector Privado';
  final _empresaCtrl = TextEditingController(text: 'Corporativo Nacional');
  double _selectedIngresoMensual =
      MexicoGeographyData.rangosIngresoMensual[1].amount;
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _municipios = MexicoGeographyData.getMunicipios(_selectedEstado);
    _colonias = MexicoGeographyData.getColonias(_selectedMunicipio);
    _selectedColonia = _colonias.isNotEmpty ? _colonias.first : 'Centro';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthSessionProvider>().loadDemographicCatalogs();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nombreFocusNode.dispose();
    _segundoNombreFocusNode.dispose();
    _apellidoPaternoFocusNode.dispose();
    _apellidoMaternoFocusNode.dispose();
    _curpFocusNode.dispose();
    _rfcFocusNode.dispose();
    _correoFocusNode.dispose();
    _telefonoFocusNode.dispose();
    _telefono2FocusNode.dispose();
    _cpFocusNode.dispose();
    _calleFocusNode.dispose();
    _noExteriorFocusNode.dispose();
    _noInteriorFocusNode.dispose();
    _empresaFocusNode.dispose();
    _passwordFocusNode.dispose();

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
    _ladaDisplayCtrl.dispose();
    _telefonoCtrl.dispose();
    _telefono2Ctrl.dispose();
    _cpDebounceTimer?.cancel();
    _cpCtrl.dispose();
    _calleCtrl.dispose();
    _noExteriorCtrl.dispose();
    _noInteriorCtrl.dispose();
    _empresaCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  void _showSnackBar(String message, Color backgroundColor) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 2200),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 76),
        ),
      );
  }

  bool _validateFieldsSequentially(List<_ValidatedFieldRef> fields) {
    for (final field in fields) {
      final state = field.key.currentState;
      if (state == null) continue;
      if (!state.validate()) {
        field.focusNode.requestFocus();
        final ctx = field.key.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 200),
            alignment: 0.25,
          );
        }
        _showSnackBar(
          state.errorText ?? 'Completa este campo para continuar.',
          AppTheme.crimsonError,
        );
        return false;
      }
    }
    return true;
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
      _curpFieldKey.currentState?.validate();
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
      _rfcFieldKey.currentState?.validate();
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
      _correoFieldKey.currentState?.validate();
    });
  }

  void _onPhoneChanged(String value) {
    final detected = MexicoGeographyData.detectLadaFromPhone(value);
    setState(() {
      if (detected != null) {
        _selectedLada = detected.lada;
        _ladaDisplayCtrl.text = detected.displayLabel;
      } else {
        _selectedLada = 52;
        _ladaDisplayCtrl.text = 'Se detectará al escribir el teléfono';
      }
    });
  }

  void _applyPostalCodeResult(PostalCodeLookupResult result) {
    final validEstados = MexicoGeographyData.estados;
    final estado = validEstados.contains(result.estado)
        ? result.estado
        : validEstados.first;
    final municipios = MexicoGeographyData.getMunicipios(estado);
    final municipio = municipios.contains(result.municipio)
        ? result.municipio
        : municipios.first;
    final colonias = result.colonias.isNotEmpty
        ? result.colonias
        : MexicoGeographyData.getColonias(municipio);

    setState(() {
      _selectedPais = 'México';
      _selectedEstado = estado;
      _municipios = municipios;
      _selectedMunicipio = municipio;
      _colonias = colonias;
      _selectedColonia = colonias.first;
      _isGeoLockedByCp = true;
      _cpLookupFeedback =
          'Autocompletado: $estado, $municipio (País, Estado y Municipio bloqueados)';
    });
  }

  void _onPostalCodeChanged(String value) {
    _cpDebounceTimer?.cancel();
    final trimmed = value.trim();
    if (trimmed.length != 5 || !RegExp(r'^\d{5}$').hasMatch(trimmed)) {
      _cpLookupSeq++;
      if (_cpLookupFeedback != null || _isLookingUpCp || _isGeoLockedByCp) {
        setState(() {
          _cpLookupFeedback = null;
          _isLookingUpCp = false;
          _isGeoLockedByCp = false;
        });
      }
      return;
    }

    final seq = ++_cpLookupSeq;
    final offline = MexicoGeographyData.lookupPostalCodeOffline(trimmed);
    if (offline != null) {
      _applyPostalCodeResult(offline);
    }

    _cpDebounceTimer = Timer(const Duration(milliseconds: 250), () async {
      if (!mounted || seq != _cpLookupSeq) return;
      setState(() => _isLookingUpCp = true);
      final online = await PostalCodeLookupService.lookup(trimmed);
      if (!mounted || seq != _cpLookupSeq) return;
      setState(() => _isLookingUpCp = false);
      if (online != null) {
        _applyPostalCodeResult(online);
      }
    });
  }

  Future<bool> _flushPendingCurpCheck(AuthSessionProvider auth) async {
    if (_curpDebounceTimer?.isActive != true) return true;
    _curpDebounceTimer?.cancel();
    final trimmed = _curpCtrl.text.trim().toUpperCase();
    if (InputValidators.validateCurp(trimmed) != null) return true;

    setState(() {
      _isValidatingStep = true;
      _isCheckingCurp = true;
    });
    final exists = await auth.checkCurpExists(trimmed);
    if (!mounted) return false;
    setState(() {
      _isValidatingStep = false;
      _isCheckingCurp = false;
      _curpInUseError =
          exists ? 'Esta CURP ya se encuentra registrada en otra cuenta' : null;
    });
    return !exists;
  }

  Future<bool> _flushPendingRfcCheck(AuthSessionProvider auth) async {
    if (_rfcDebounceTimer?.isActive != true) return true;
    _rfcDebounceTimer?.cancel();
    final trimmed = _rfcCtrl.text.trim().toUpperCase();
    if (InputValidators.validateRfc(trimmed) != null) return true;

    setState(() {
      _isValidatingStep = true;
      _isCheckingRfc = true;
    });
    final exists = await auth.checkRfcExists(trimmed);
    if (!mounted) return false;
    setState(() {
      _isValidatingStep = false;
      _isCheckingRfc = false;
      _rfcInUseError =
          exists ? 'Este RFC ya se encuentra registrado en otra cuenta' : null;
    });
    return !exists;
  }

  Future<bool> _flushPendingEmailCheck(AuthSessionProvider auth) async {
    if (_emailDebounceTimer?.isActive != true) return true;
    _emailDebounceTimer?.cancel();
    final trimmed = _correoCtrl.text.trim();
    if (InputValidators.validateEmail(trimmed) != null) return true;

    setState(() {
      _isValidatingStep = true;
      _isCheckingEmail = true;
    });
    final exists = await auth.checkEmailExists(trimmed);
    if (!mounted) return false;
    setState(() {
      _isValidatingStep = false;
      _isCheckingEmail = false;
      _emailInUseError = exists
          ? 'Este correo ya se encuentra registrado en otra cuenta'
          : null;
    });
    return !exists;
  }

  Future<void> _handleNextStep() async {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthSessionProvider>();
    auth.clearError();

    if (_currentStep == 0) {
      final topFieldsValid = _validateFieldsSequentially([
        _ValidatedFieldRef(_nombreFieldKey, _nombreFocusNode),
        _ValidatedFieldRef(_segundoNombreFieldKey, _segundoNombreFocusNode),
        _ValidatedFieldRef(
          _apellidoPaternoFieldKey,
          _apellidoPaternoFocusNode,
        ),
        _ValidatedFieldRef(
          _apellidoMaternoFieldKey,
          _apellidoMaternoFocusNode,
        ),
      ]);
      if (!topFieldsValid) return;

      final birthError =
          InputValidators.validateAdultBirthDate(_fechaNacimiento);
      if (birthError != null) {
        _showSnackBar(birthError, AppTheme.crimsonError);
        return;
      }

      await _flushPendingCurpCheck(auth);
      if (!mounted) return;
      await _flushPendingRfcCheck(auth);
      if (!mounted) return;

      if (_isCheckingCurp || _isCheckingRfc) {
        _showSnackBar(
          'Verificando disponibilidad de CURP y RFC, espera un momento...',
          AppTheme.amberWarning,
        );
        return;
      }

      final identityFieldsValid = _validateFieldsSequentially([
        _ValidatedFieldRef(_curpFieldKey, _curpFocusNode),
        _ValidatedFieldRef(_rfcFieldKey, _rfcFocusNode),
      ]);
      if (!identityFieldsValid) return;
    } else if (_currentStep == 1) {
      await _flushPendingEmailCheck(auth);
      if (!mounted) return;

      if (_isCheckingEmail) {
        _showSnackBar(
          'Verificando disponibilidad del correo electrónico, espera un momento...',
          AppTheme.amberWarning,
        );
        return;
      }

      final contactValid = _validateFieldsSequentially([
        _ValidatedFieldRef(_correoFieldKey, _correoFocusNode),
        _ValidatedFieldRef(_telefonoFieldKey, _telefonoFocusNode),
        _ValidatedFieldRef(_telefono2FieldKey, _telefono2FocusNode),
      ]);
      if (!contactValid) return;
    } else if (_currentStep == 2) {
      final addressValid = _validateFieldsSequentially([
        _ValidatedFieldRef(_cpFieldKey, _cpFocusNode),
        _ValidatedFieldRef(_calleFieldKey, _calleFocusNode),
        _ValidatedFieldRef(_noExteriorFieldKey, _noExteriorFocusNode),
        _ValidatedFieldRef(_noInteriorFieldKey, _noInteriorFocusNode),
      ]);
      if (!addressValid) return;

      if (_selectedPais.trim().isEmpty ||
          _selectedEstado.trim().isEmpty ||
          _selectedMunicipio.trim().isEmpty ||
          _selectedColonia.trim().isEmpty) {
        _showSnackBar(
          'Selecciona País, Estado, Municipio y Colonia para continuar.',
          AppTheme.crimsonError,
        );
        return;
      }
    }

    if (!mounted || _currentStep >= 3) return;
    setState(() => _currentStep++);
    _scrollToTop();
  }

  void _handlePreviousStep() {
    if (_currentStep <= 0) return;
    FocusScope.of(context).unfocus();
    setState(() => _currentStep--);
    _scrollToTop();
  }

  Future<void> _submitRegistration() async {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthSessionProvider>();
    auth.clearError();

    final workFieldsValid = _validateFieldsSequentially([
      _ValidatedFieldRef(_empresaFieldKey, _empresaFocusNode),
      _ValidatedFieldRef(_passwordFieldKey, _passwordFocusNode),
    ]);
    if (!workFieldsValid) return;

    final birthError = InputValidators.validateAdultBirthDate(_fechaNacimiento);
    if (birthError != null) {
      setState(() => _currentStep = 0);
      _showSnackBar(birthError, AppTheme.crimsonError);
      return;
    }

    if (_isCheckingCurp || _isCheckingRfc || _isCheckingEmail) {
      _showSnackBar(
        'Verificando disponibilidad de datos, espera un momento...',
        AppTheme.amberWarning,
      );
      return;
    }

    if (_curpInUseError != null || _rfcInUseError != null) {
      setState(() => _currentStep = 0);
      _showSnackBar(
        _curpInUseError ?? _rfcInUseError!,
        AppTheme.crimsonError,
      );
      return;
    }

    if (_emailInUseError != null) {
      setState(() => _currentStep = 1);
      _showSnackBar(_emailInUseError!, AppTheme.crimsonError);
      return;
    }

    final fullCalle =
        '$_selectedTipoVialidad ${_calleCtrl.text.trim()}'.trim();
    final matchedPais = auth.paises.where(
      (p) => p.nombre.trim().toLowerCase() == _selectedPais.trim().toLowerCase(),
    );
    final nacionalidadId = matchedPais.isNotEmpty ? matchedPais.first.id : 1;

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
      nacionalidadId: nacionalidadId,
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
      colonia: _selectedColonia,
      municipio: _selectedMunicipio,
      estado: _selectedEstado,
      cp: int.parse(_cpCtrl.text.trim()),
      pais: _selectedPais,
      ocupacion: _selectedOcupacion,
      empresa: _empresaCtrl.text.trim(),
      ingresoMensual: _selectedIngresoMensual,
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
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 600;

    final generos = auth.generos.isNotEmpty
        ? auth.generos
        : const [
            CatalogOptionEntity(id: 1, nombre: 'Masculino'),
            CatalogOptionEntity(id: 2, nombre: 'Femenino'),
            CatalogOptionEntity(id: 3, nombre: 'Otro'),
            CatalogOptionEntity(id: 10, nombre: 'Prefiero no decirlo'),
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
          controller: _scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(isCompact ? 12 : 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(isCompact ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Alta de Cliente Bancario',
                      style: TextStyle(
                        fontSize: isCompact ? 18 : 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    _buildStepProgressHeader(screenWidth < 560),
                    const SizedBox(height: 18),

                    if (auth.errorMessage != null ||
                        (auth.fieldErrors != null &&
                            auth.fieldErrors!.isNotEmpty)) ...[
                      _buildServerErrorBanner(auth),
                      const SizedBox(height: 16),
                    ],

                    Form(
                      key: _stepFormKeys[_currentStep],
                      autovalidateMode: AutovalidateMode.disabled,
                      child: _buildActiveStepContent(
                        generos: generos,
                        estadosCiviles: estadosCiviles,
                      ),
                    ),

                    const SizedBox(height: 20),
                    _buildStepNavigationButtons(
                      auth,
                      isCompact: isCompact,
                      isVeryNarrow: screenWidth < 520,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepProgressHeader(bool useShortLabels) {
    final progress = (_currentStep + 1) / 4;
    final pct = ((_currentStep + 1) * 25);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Paso ${_currentStep + 1} de 4 — ${_stepFullTitles[_currentStep]}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Text(
                '$pct%',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.royalBlue,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: const Color(0xFFE2E8F0),
            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.royalBlue),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(7, (slot) {
            if (slot.isOdd) {
              final leftStep = slot ~/ 2;
              final completed = leftStep < _currentStep;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 13),
                  child: Container(
                    height: 2,
                    color: completed
                        ? AppTheme.emeraldSuccess
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              );
            }

            final stepIndex = slot ~/ 2;
            final isCompleted = stepIndex < _currentStep;
            final isActive = stepIndex == _currentStep;
            final label = useShortLabels
                ? _stepShortTitles[stepIndex]
                : _stepFullTitles[stepIndex];

            final badge = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCompleted
                        ? AppTheme.emeraldSuccess
                        : isActive
                            ? AppTheme.royalBlue
                            : const Color(0xFFF1F5F9),
                    border: Border.all(
                      color: isCompleted
                          ? AppTheme.emeraldSuccess
                          : isActive
                              ? AppTheme.royalBlue
                              : const Color(0xFFCBD5E1),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: isCompleted
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: Colors.white,
                          )
                        : Text(
                            '${stepIndex + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isActive
                                  ? Colors.white
                                  : AppTheme.textSecondary,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                        isActive || isCompleted ? FontWeight.w700 : FontWeight.w500,
                    color: isCompleted
                        ? AppTheme.emeraldSuccess
                        : isActive
                            ? AppTheme.royalBlue
                            : const Color(0xFF94A3B8),
                  ),
                ),
              ],
            );

            return Expanded(
              flex: 2,
              child: isCompleted
                  ? InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        setState(() => _currentStep = stepIndex);
                        _scrollToTop();
                      },
                      child: badge,
                    )
                  : badge,
            );
          }),
        ),
      ],
    );
  }

  Widget _buildServerErrorBanner(AuthSessionProvider auth) {
    return Container(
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
              const Icon(
                Icons.error_outline_rounded,
                color: AppTheme.crimsonError,
                size: 20,
              ),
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
          if (auth.fieldErrors != null && auth.fieldErrors!.isNotEmpty) ...[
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
    );
  }

  Widget _buildActiveStepContent({
    required List<CatalogOptionEntity> generos,
    required List<CatalogOptionEntity> estadosCiviles,
  }) {
    switch (_currentStep) {
      case 0:
        return _buildStep1PersonalData(
          generos: generos,
          estadosCiviles: estadosCiviles,
        );
      case 1:
        return _buildStep2ContactData();
      case 2:
        return _buildStep3AddressData();
      default:
        return _buildStep4WorkAndSecurity();
    }
  }

  Widget _buildStep1PersonalData({
    required List<CatalogOptionEntity> generos,
    required List<CatalogOptionEntity> estadosCiviles,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(Icons.badge_rounded, '1. Datos Personales'),
        const SizedBox(height: 14),
        _buildResponsiveGrid([
          KeyedSubtree(
            key: const Key('reg_nombre_field'),
            child: TextFormField(
              key: _nombreFieldKey,
              focusNode: _nombreFocusNode,
              controller: _nombreCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              inputFormatters: AppInputFormatters.lettersOnly(maxLength: 52),
              decoration: const InputDecoration(
                labelText: 'Primer Nombre *',
                hintText: 'Ej. Juan',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => InputValidators.validateNameOrSurname(
                v,
                fieldName: 'El nombre',
              ),
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_segundo_nombre_field'),
            child: TextFormField(
              key: _segundoNombreFieldKey,
              focusNode: _segundoNombreFocusNode,
              controller: _segundoNombreCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              inputFormatters: AppInputFormatters.lettersOnly(maxLength: 52),
              decoration: const InputDecoration(
                labelText: 'Segundo Nombre (Opcional)',
                hintText: 'Ej. Carlos',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => InputValidators.validateOptionalSecondName(v),
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_apellido_paterno_field'),
            child: TextFormField(
              key: _apellidoPaternoFieldKey,
              focusNode: _apellidoPaternoFocusNode,
              controller: _apellidoPaternoCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              inputFormatters: AppInputFormatters.lettersOnly(maxLength: 52),
              decoration: const InputDecoration(
                labelText: 'Apellido Paterno *',
                hintText: 'Ej. Pérez',
                prefixIcon: Icon(Icons.family_restroom_rounded),
              ),
              validator: (v) => InputValidators.validateNameOrSurname(
                v,
                fieldName: 'El apellido paterno',
              ),
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_apellido_materno_field'),
            child: TextFormField(
              key: _apellidoMaternoFieldKey,
              focusNode: _apellidoMaternoFocusNode,
              controller: _apellidoMaternoCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              inputFormatters: AppInputFormatters.lettersOnly(maxLength: 52),
              decoration: const InputDecoration(
                labelText: 'Apellido Materno *',
                hintText: 'Ej. López',
                prefixIcon: Icon(Icons.family_restroom_rounded),
              ),
              validator: (v) => InputValidators.validateNameOrSurname(
                v,
                fieldName: 'El apellido materno',
              ),
            ),
          ),
        ]),
        _buildResponsiveGrid([
          InkWell(
            onTap: _pickBirthDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Fecha de Nacimiento (Mayor de 18 años) *',
                prefixIcon: const Icon(Icons.calendar_today_rounded),
                errorText: InputValidators.validateAdultBirthDate(
                  _fechaNacimiento,
                ),
              ),
              child: Text(
                _fechaNacimiento != null
                    ? DateFormat('yyyy-MM-dd').format(_fechaNacimiento!)
                    : 'Seleccionar fecha',
                style: const TextStyle(fontSize: 15),
              ),
            ),
          ),
          DropdownButtonFormField<int>(
            initialValue: generos.any((g) => g.id == _selectedGeneroId)
                ? _selectedGeneroId
                : generos.first.id,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Género *',
              prefixIcon: Icon(Icons.wc_rounded),
            ),
            items: generos
                .map(
                  (g) => DropdownMenuItem(
                    value: g.id,
                    child: Text(g.nombre, overflow: TextOverflow.ellipsis),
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
                estadosCiviles.any((e) => e.id == _selectedEstadoCivilId)
                    ? _selectedEstadoCivilId
                    : estadosCiviles.first.id,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Estado Civil *',
              prefixIcon: Icon(Icons.favorite_border_rounded),
            ),
            items: estadosCiviles
                .map(
                  (e) => DropdownMenuItem(
                    value: e.id,
                    child: Text(e.nombre, overflow: TextOverflow.ellipsis),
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
        _buildResponsiveGrid([
          KeyedSubtree(
            key: const Key('reg_curp_field'),
            child: TextFormField(
              key: _curpFieldKey,
              focusNode: _curpFocusNode,
              controller: _curpCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onChanged: _onCurpChanged,
              inputFormatters:
                  AppInputFormatters.upperCaseAlphanumeric(maxLength: 18),
              decoration: InputDecoration(
                labelText: 'CURP (18 caracteres) *',
                hintText: 'PERJ980520HDFRRN09',
                prefixIcon: const Icon(Icons.assignment_ind_outlined),
                suffixIcon: _isCheckingCurp
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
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
          ),
          KeyedSubtree(
            key: const Key('reg_rfc_field'),
            child: TextFormField(
              key: _rfcFieldKey,
              focusNode: _rfcFocusNode,
              controller: _rfcCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onChanged: _onRfcChanged,
              inputFormatters:
                  AppInputFormatters.upperCaseAlphanumeric(maxLength: 13),
              decoration: InputDecoration(
                labelText: 'RFC con Homoclave (13 caracteres) *',
                hintText: 'PERJ980520AB1',
                prefixIcon: const Icon(Icons.receipt_long_outlined),
                suffixIcon: _isCheckingRfc
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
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
          ),
        ]),
      ],
    );
  }

  Widget _buildStep2ContactData() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          Icons.contact_mail_rounded,
          '2. Contacto (Correo y Teléfonos)',
        ),
        const SizedBox(height: 14),
        _buildResponsiveGrid([
          KeyedSubtree(
            key: const Key('reg_correo_field'),
            child: TextFormField(
              key: _correoFieldKey,
              focusNode: _correoFocusNode,
              controller: _correoCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onChanged: _onEmailChanged,
              keyboardType: TextInputType.emailAddress,
              inputFormatters: AppInputFormatters.noSpaces(maxLength: 100),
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
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
              validator: (val) {
                final formatErr = InputValidators.validateEmail(val);
                if (formatErr != null) return formatErr;
                if (_emailInUseError != null) {
                  return _emailInUseError;
                }
                return null;
              },
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_telefono_field'),
            child: TextFormField(
              key: _telefonoFieldKey,
              focusNode: _telefonoFocusNode,
              controller: _telefonoCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onChanged: _onPhoneChanged,
              keyboardType: TextInputType.phone,
              inputFormatters: AppInputFormatters.digitsOnly(maxLength: 10),
              decoration: const InputDecoration(
                labelText: 'Teléfono Principal (10 dígitos) *',
                hintText: 'Ej. 4181234567 o 5512345678',
                prefixIcon: Icon(Icons.phone_android_rounded),
              ),
              validator: (v) => InputValidators.validatePhone10Digits(v),
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_lada_field'),
            child: TextFormField(
              controller: _ladaDisplayCtrl,
              readOnly: true,
              enabled: false,
              decoration: const InputDecoration(
                labelText: 'LADA Telefónica (Automática) *',
                prefixIcon: Icon(Icons.dialpad_rounded),
                suffixIcon: Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: AppTheme.textSecondary,
                ),
                filled: true,
                fillColor: Color(0xFFF1F5F9),
                helperText:
                    'Detectada automáticamente según el teléfono (no editable)',
                helperMaxLines: 2,
              ),
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_telefono2_field'),
            child: TextFormField(
              key: _telefono2FieldKey,
              focusNode: _telefono2FocusNode,
              controller: _telefono2Ctrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              keyboardType: TextInputType.phone,
              inputFormatters: AppInputFormatters.digitsOnly(maxLength: 10),
              decoration: const InputDecoration(
                labelText: 'Teléfono Alternativo (Opcional)',
                hintText: '10 dígitos numéricos',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) => InputValidators.validatePhone10Digits(
                v,
                required: false,
                fieldName: 'El teléfono alternativo',
              ),
            ),
          ),
        ]),
      ],
    );
  }

  Widget _buildStep3AddressData() {
    final effectivePais = MexicoGeographyData.paises.contains(_selectedPais)
        ? _selectedPais
        : MexicoGeographyData.paises.first;
    final effectiveEstado =
        MexicoGeographyData.estados.contains(_selectedEstado)
            ? _selectedEstado
            : MexicoGeographyData.estados.first;
    final effectiveMunicipio = _municipios.contains(_selectedMunicipio)
        ? _selectedMunicipio
        : _municipios.first;
    final effectiveColonia = _colonias.contains(_selectedColonia)
        ? _selectedColonia
        : _colonias.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          Icons.home_work_outlined,
          '3. Domicilio del Titular',
        ),
        const SizedBox(height: 14),
        _buildResponsiveGrid([
          KeyedSubtree(
            key: const Key('reg_cp_field'),
            child: TextFormField(
              key: _cpFieldKey,
              focusNode: _cpFocusNode,
              controller: _cpCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onChanged: _onPostalCodeChanged,
              keyboardType: TextInputType.number,
              inputFormatters: AppInputFormatters.digitsOnly(maxLength: 5),
              decoration: InputDecoration(
                labelText: 'Código Postal (5 dígitos) *',
                hintText: 'Ej. 37800',
                helperText: _cpLookupFeedback ??
                    'Ingresa 5 dígitos para autocompletar o usa los catálogos',
                helperMaxLines: 2,
                prefixIcon: const Icon(Icons.markunread_mailbox_outlined),
                suffixIcon: _isLookingUpCp
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
              validator: InputValidators.validatePostalCode,
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_pais_field'),
            child: DropdownButtonFormField<String>(
              key: ValueKey('pais_${effectivePais}_$_isGeoLockedByCp'),
              initialValue: effectivePais,
              isExpanded: true,
              disabledHint: Text(
                effectivePais,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
              decoration: InputDecoration(
                labelText: 'País *',
                prefixIcon: const Icon(Icons.public_rounded),
                filled: _isGeoLockedByCp,
                fillColor: _isGeoLockedByCp ? const Color(0xFFF1F5F9) : null,
                suffixIcon: _isGeoLockedByCp
                    ? const Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: AppTheme.textSecondary,
                      )
                    : null,
                helperText:
                    _isGeoLockedByCp ? 'Bloqueado por Código Postal' : null,
              ),
              items: MexicoGeographyData.paises
                  .map(
                    (p) => DropdownMenuItem<String>(
                      value: p,
                      child: Text(p, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: _isGeoLockedByCp
                  ? null
                  : (v) {
                      if (v != null) {
                        setState(() => _selectedPais = v);
                      }
                    },
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_estado_field'),
            child: DropdownButtonFormField<String>(
              key: ValueKey('estado_${effectiveEstado}_$_isGeoLockedByCp'),
              initialValue: effectiveEstado,
              isExpanded: true,
              disabledHint: Text(
                effectiveEstado,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
              decoration: InputDecoration(
                labelText: 'Estado *',
                prefixIcon: const Icon(Icons.place_outlined),
                filled: _isGeoLockedByCp,
                fillColor: _isGeoLockedByCp ? const Color(0xFFF1F5F9) : null,
                suffixIcon: _isGeoLockedByCp
                    ? const Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: AppTheme.textSecondary,
                      )
                    : null,
                helperText:
                    _isGeoLockedByCp ? 'Bloqueado por Código Postal' : null,
              ),
              items: MexicoGeographyData.estados
                  .map(
                    (e) => DropdownMenuItem<String>(
                      value: e,
                      child: Text(e, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: _isGeoLockedByCp
                  ? null
                  : (v) {
                      if (v != null) {
                        _cpDebounceTimer?.cancel();
                        _cpLookupSeq++;
                        final newMunicipios =
                            MexicoGeographyData.getMunicipios(v);
                        final newMunicipio = newMunicipios.first;
                        final newColonias =
                            MexicoGeographyData.getColonias(newMunicipio);
                        final suggestedCp = MexicoGeographyData
                                .getCodigoPostalSugerido(newMunicipio)
                            .toString()
                            .padLeft(5, '0');
                        setState(() {
                          _isLookingUpCp = false;
                          _cpLookupFeedback = null;
                          _selectedEstado = v;
                          _municipios = newMunicipios;
                          _selectedMunicipio = newMunicipio;
                          _colonias = newColonias;
                          _selectedColonia = newColonias.first;
                          _cpCtrl.text = suggestedCp;
                        });
                        _cpFieldKey.currentState?.validate();
                      }
                    },
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_municipio_field'),
            child: DropdownButtonFormField<String>(
              key: ValueKey(
                'municipio_${effectiveEstado}_${effectiveMunicipio}_$_isGeoLockedByCp',
              ),
              initialValue: effectiveMunicipio,
              isExpanded: true,
              disabledHint: Text(
                effectiveMunicipio,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
              decoration: InputDecoration(
                labelText: 'Municipio / Alcaldía *',
                prefixIcon: const Icon(Icons.map_outlined),
                filled: _isGeoLockedByCp,
                fillColor: _isGeoLockedByCp ? const Color(0xFFF1F5F9) : null,
                suffixIcon: _isGeoLockedByCp
                    ? const Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: AppTheme.textSecondary,
                      )
                    : null,
                helperText:
                    _isGeoLockedByCp ? 'Bloqueado por Código Postal' : null,
              ),
              items: _municipios
                  .map(
                    (m) => DropdownMenuItem<String>(
                      value: m,
                      child: Text(m, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: _isGeoLockedByCp
                  ? null
                  : (v) {
                      if (v != null) {
                        _cpDebounceTimer?.cancel();
                        _cpLookupSeq++;
                        final newColonias =
                            MexicoGeographyData.getColonias(v);
                        final suggestedCp =
                            MexicoGeographyData.getCodigoPostalSugerido(v)
                                .toString()
                                .padLeft(5, '0');
                        setState(() {
                          _isLookingUpCp = false;
                          _cpLookupFeedback = null;
                          _selectedMunicipio = v;
                          _colonias = newColonias;
                          _selectedColonia = newColonias.first;
                          _cpCtrl.text = suggestedCp;
                        });
                        _cpFieldKey.currentState?.validate();
                      }
                    },
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_colonia_field'),
            child: DropdownButtonFormField<String>(
              key: ValueKey(
                'colonia_${effectiveEstado}_${effectiveMunicipio}_${effectiveColonia}_${_colonias.length}',
              ),
              initialValue: effectiveColonia,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Colonia *',
                prefixIcon: Icon(Icons.location_city_rounded),
              ),
              items: _colonias
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c,
                      child: Text(c, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  setState(() => _selectedColonia = v);
                }
              },
            ),
          ),
          DropdownButtonFormField<String>(
            initialValue: _selectedTipoVialidad,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Tipo de Vialidad *',
              prefixIcon: Icon(Icons.alt_route_rounded),
            ),
            items: MexicoGeographyData.tiposVialidad
                .map(
                  (v) => DropdownMenuItem<String>(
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
          KeyedSubtree(
            key: const Key('reg_calle_field'),
            child: TextFormField(
              key: _calleFieldKey,
              focusNode: _calleFocusNode,
              controller: _calleCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              inputFormatters: AppInputFormatters.safeText(maxLength: 100),
              decoration: const InputDecoration(
                labelText: 'Nombre de la Calle / Vía *',
                hintText: 'Ej. Revolución, Juárez, Morelos',
                prefixIcon: Icon(Icons.signpost_outlined),
              ),
              validator: (v) => InputValidators.validateSafeAddressOrCompany(
                v,
                fieldName: 'La calle',
              ),
            ),
          ),
          KeyedSubtree(
            key: const Key('reg_no_exterior_field'),
            child: TextFormField(
              key: _noExteriorFieldKey,
              focusNode: _noExteriorFocusNode,
              controller: _noExteriorCtrl,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              keyboardType: TextInputType.number,
              inputFormatters: AppInputFormatters.digitsOnly(maxLength: 5),
              decoration: const InputDecoration(
                labelText: 'No. Exterior *',
                hintText: '100',
                prefixIcon: Icon(Icons.numbers_rounded),
              ),
              validator: (v) => InputValidators.validateBuildingNumber(
                v,
                fieldName: 'El número exterior',
              ),
            ),
          ),
          TextFormField(
            key: _noInteriorFieldKey,
            focusNode: _noInteriorFocusNode,
            controller: _noInteriorCtrl,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            keyboardType: TextInputType.number,
            inputFormatters: AppInputFormatters.digitsOnly(maxLength: 5),
            decoration: const InputDecoration(
              labelText: 'No. Interior (Opcional)',
              hintText: '2',
              prefixIcon: Icon(Icons.numbers_rounded),
            ),
            validator: (v) => InputValidators.validateBuildingNumber(
              v,
              fieldName: 'El número interior',
              required: false,
            ),
          ),
        ]),
      ],
    );
  }

  Widget _buildStep4WorkAndSecurity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          Icons.account_balance_rounded,
          '4. Datos Laborales y Contraseña Segura',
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
            key: _empresaFieldKey,
            focusNode: _empresaFocusNode,
            controller: _empresaCtrl,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            inputFormatters: AppInputFormatters.safeText(maxLength: 250),
            decoration: const InputDecoration(
              labelText: 'Empresa o Institución *',
              prefixIcon: Icon(Icons.business_rounded),
            ),
            validator: (v) => InputValidators.validateSafeAddressOrCompany(
              v,
              fieldName: 'La empresa',
              maxLength: 250,
            ),
          ),
          DropdownButtonFormField<double>(
            key: const Key('reg_ingreso_mensual_field'),
            initialValue: _selectedIngresoMensual,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Ingreso Mensual (MXN) *',
              prefixIcon: Icon(Icons.attach_money_rounded),
              helperText: 'Selecciona tu rango de ingreso mensual',
            ),
            items: MexicoGeographyData.rangosIngresoMensual
                .map(
                  (r) => DropdownMenuItem<double>(
                    value: r.amount,
                    child: Text(r.label, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() => _selectedIngresoMensual = v);
              }
            },
            validator: (v) =>
                v == null ? 'Selecciona tu rango de ingreso mensual' : null,
          ),
        ]),
        KeyedSubtree(
          key: const Key('reg_password_field'),
          child: TextFormField(
            key: _passwordFieldKey,
            focusNode: _passwordFocusNode,
            controller: _passwordCtrl,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            obscureText: _obscurePassword,
            inputFormatters: [
              LengthLimitingTextInputFormatter(100),
            ],
            decoration: InputDecoration(
              labelText: 'Contraseña y PIN de Autorización Financiera *',
              hintText: 'Ej. Seguridad2026!',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              helperText:
                  'Mínimo 8 caracteres, 1 mayúscula, 1 minúscula, 1 número y 1 símbolo (@\$!%*?&)',
              helperMaxLines: 2,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: InputValidators.validateRegistrationPassword,
          ),
        ),
      ],
    );
  }

  Widget _buildStepNavigationButtons(
    AuthSessionProvider auth, {
    required bool isCompact,
    required bool isVeryNarrow,
  }) {
    final busy = auth.isLoading || _isValidatingStep;

    if (_currentStep == 0) {
      final nextBtn = ElevatedButton.icon(
        key: const Key('reg_next_step_button'),
        onPressed: busy ? null : _handleNextStep,
        icon: _isValidatingStep
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.arrow_forward_rounded, size: 18),
        iconAlignment: IconAlignment.end,
        label: Text(_isValidatingStep ? 'Validando...' : 'Siguiente'),
      );

      if (isCompact) {
        return SizedBox(width: double.infinity, child: nextBtn);
      }
      return Align(alignment: Alignment.centerRight, child: nextBtn);
    }

    final prevBtn = OutlinedButton.icon(
      key: const Key('reg_prev_step_button'),
      onPressed: busy ? null : _handlePreviousStep,
      icon: const Icon(Icons.arrow_back_rounded, size: 18),
      label: const Text('Anterior'),
      style: isCompact
          ? OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            )
          : null,
    );

    if (_currentStep < 3) {
      final nextBtn = ElevatedButton.icon(
        key: const Key('reg_next_step_button'),
        onPressed: busy ? null : _handleNextStep,
        icon: _isValidatingStep
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.arrow_forward_rounded, size: 18),
        iconAlignment: IconAlignment.end,
        label: Text(_isValidatingStep ? 'Validando...' : 'Siguiente'),
      );

      return Row(
        children: [
          prevBtn,
          const SizedBox(width: 12),
          if (isCompact)
            Expanded(child: nextBtn)
          else ...[
            const Spacer(),
            nextBtn,
          ],
        ],
      );
    }

    final submitBtn = ElevatedButton.icon(
      key: const Key('reg_submit_button'),
      onPressed: busy ? null : _submitRegistration,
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
            ? 'Registrando...'
            : isVeryNarrow
                ? 'Completar Registro'
                : 'Completar Registro y Abrir Cuenta Bancaria',
        overflow: TextOverflow.ellipsis,
      ),
    );

    return Row(
      children: [
        prevBtn,
        const SizedBox(width: 12),
        Expanded(child: submitBtn),
      ],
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
