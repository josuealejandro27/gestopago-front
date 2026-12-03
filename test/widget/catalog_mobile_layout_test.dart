import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_front/core/config/app_config.dart';
import 'package:gestopago_front/core/network/dio_client.dart';
import 'package:gestopago_front/core/security/secure_storage_service.dart';
import 'package:gestopago_front/core/theme/app_theme.dart';
import 'package:gestopago_front/data/repositories/auth_session_repository_impl.dart';
import 'package:gestopago_front/data/repositories/client_account_repository_impl.dart';
import 'package:gestopago_front/data/repositories/transaction_repository_impl.dart';
import 'package:gestopago_front/domain/entities/client_account_entity.dart';
import 'package:gestopago_front/domain/entities/product_entity.dart';
import 'package:gestopago_front/domain/entities/transaction_entity.dart';
import 'package:gestopago_front/domain/repositories/catalog_repository.dart';
import 'package:gestopago_front/presentation/providers/auth_session_provider.dart';
import 'package:gestopago_front/presentation/providers/catalog_provider.dart';
import 'package:gestopago_front/presentation/providers/purchase_provider.dart';
import 'package:gestopago_front/presentation/screens/auth/client_registration_screen.dart';
import 'package:gestopago_front/presentation/screens/catalog/catalog_screen.dart';
import 'package:gestopago_front/presentation/screens/purchase/purchase_modal_sheet.dart';
import 'package:gestopago_front/presentation/widgets/recibo_transaccion_widget.dart';
import 'package:provider/provider.dart';

class _TestAuthSessionProvider extends AuthSessionProvider {
  final List<CuentaBancariaEntity> _testCuentas;

  _TestAuthSessionProvider({
    required super.authRepository,
    required super.clientRepository,
    required super.dioClient,
    required List<CuentaBancariaEntity> testCuentas,
  }) : _testCuentas = testCuentas;

  @override
  List<CuentaBancariaEntity> get cuentas => _testCuentas;

  @override
  CuentaBancariaEntity? get selectedCuenta =>
      _testCuentas.isNotEmpty ? _testCuentas.first : null;
}

class _FakeCatalogRepository implements CatalogRepository {
  final List<ProductEntity> products;

  _FakeCatalogRepository(this.products);

  @override
  Future<CatalogSnapshotEntity> getCatalog({bool forceRefresh = false}) async {
    return CatalogSnapshotEntity(
      total: products.length,
      fechaActualizacion: DateTime(2026, 11, 30, 16, 0),
      productos: products,
    );
  }

  @override
  void clearCache() {}
}

List<ProductEntity> _buildSampleProducts() {
  final items = <ProductEntity>[];
  for (var i = 1; i <= 26; i++) {
    items.add(
      ProductEntity(
        idProducto: i,
        producto: 'Paquete Telcel $i',
        servicio: 'Telcel Datos',
        precio: i.isEven ? 20.0 : 10.0,
        idServicio: 100 + i,
        tipoReferencia: 't',
        activo: true,
        logoUrl: '',
      ),
    );
  }
  items.add(
    const ProductEntity(
      idProducto: 99,
      producto: 'Pago de Luz CFE',
      servicio: 'CFE',
      precio: 0.0,
      idServicio: 201,
      tipoReferencia: 'n',
      activo: true,
      logoUrl: '',
    ),
  );
  return items;
}

void main() {
  testWidgets(
    'CatalogScreen en móvil (360x640) oculta filtros por defecto, desliza cabecera y compacta paginación',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final storage = SecureStorageService(useMemoryOnly: true);
      final config = AppConfig(initialBaseUrl: 'http://localhost:8080');
      final dioClient = DioClient(appConfig: config, secureStorage: storage);

      final authRepo = AuthSessionRepositoryImpl(
        dioClient: dioClient,
        secureStorage: storage,
      );
      final clientRepo = ClientAccountRepositoryImpl(dioClient: dioClient);
      final txRepo = TransactionRepositoryImpl(dioClient: dioClient);

      final authProvider = AuthSessionProvider(
        authRepository: authRepo,
        clientRepository: clientRepo,
        dioClient: dioClient,
      );
      final catalogProvider = CatalogProvider(
        catalogRepository: _FakeCatalogRepository(_buildSampleProducts()),
      );
      final purchaseProvider = PurchaseProvider(
        transactionRepository: txRepo,
        authRepository: authRepo,
        secureStorage: storage,
        appConfig: config,
      );

      addTearDown(() {
        authProvider.dispose();
        catalogProvider.dispose();
        purchaseProvider.dispose();
        dioClient.dispose();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppConfig>.value(value: config),
            ChangeNotifierProvider<AuthSessionProvider>.value(
              value: authProvider,
            ),
            ChangeNotifierProvider<CatalogProvider>.value(
              value: catalogProvider,
            ),
            ChangeNotifierProvider<PurchaseProvider>.value(
              value: purchaseProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: SafeArea(child: CatalogScreen()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Sin errores de overflow y productos visibles desde la carga inicial
      expect(tester.takeException(), isNull);
      expect(find.text('Catálogo Oficial GestoPago'), findsOneWidget);
      expect(find.text('Paquete Telcel 1'), findsOneWidget);
      expect(find.text('Paquete Telcel 2'), findsOneWidget);

      // Filtros de operador/monto colapsados inicialmente en móvil
      expect(find.text('Operador:'), findsNothing);
      expect(find.text('Monto:'), findsNothing);

      // 2. Barra de paginación compacta cabe sin recortes dentro de 360px
      expect(find.text('Página 1 de 2'), findsOneWidget);
      final anteriorRect = tester.getRect(find.text('Anterior'));
      final siguienteRect = tester.getRect(find.text('Siguiente'));
      expect(anteriorRect.left, greaterThan(0));
      expect(siguienteRect.right, lessThanOrEqualTo(360.0));

      // 3. Al tocar el botón de Filtros se expanden Operador y Monto sin overflow
      await tester.tap(find.byKey(const Key('mobile_catalog_filters_toggle')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Operador:'), findsOneWidget);
      expect(find.text('Monto:'), findsOneWidget);

      // Colapsar nuevamente
      await tester.tap(find.byKey(const Key('mobile_catalog_filters_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Operador:'), findsNothing);

      // 4. Deslizar hacia abajo mueve la cabecera fuera/hacia arriba de la pantalla
      final headerTopBefore =
          tester.getTopLeft(find.text('Catálogo Oficial GestoPago')).dy;
      await tester.drag(
        find.byType(CustomScrollView),
        const Offset(0, -260),
      );
      await tester.pumpAndSettle();

      final headerFinder = find.text('Catálogo Oficial GestoPago');
      if (headerFinder.evaluate().isNotEmpty) {
        final headerTopAfter = tester.getTopLeft(headerFinder).dy;
        expect(headerTopAfter, lessThan(headerTopBefore));
      }
      expect(find.text('Paquete Telcel 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PurchaseModalSheet en móvil (360x640) muestra cuenta y saldo abajo sin salirse del recuadro',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final storage = SecureStorageService(useMemoryOnly: true);
      final config = AppConfig(initialBaseUrl: 'http://localhost:8080');
      final dioClient = DioClient(appConfig: config, secureStorage: storage);

      final authRepo = AuthSessionRepositoryImpl(
        dioClient: dioClient,
        secureStorage: storage,
      );
      final clientRepo = ClientAccountRepositoryImpl(dioClient: dioClient);
      final txRepo = TransactionRepositoryImpl(dioClient: dioClient);

      const testAccounts = [
        CuentaBancariaEntity(
          id: 1,
          numeroCuenta: '8446981266341466',
          saldo: 1500.0,
          estatus: 'ACTIVA',
        ),
        CuentaBancariaEntity(
          id: 2,
          numeroCuenta: '1234567890123456',
          saldo: 250.5,
          estatus: 'ACTIVA',
        ),
      ];

      final authProvider = _TestAuthSessionProvider(
        authRepository: authRepo,
        clientRepository: clientRepo,
        dioClient: dioClient,
        testCuentas: testAccounts,
      );
      final purchaseProvider = PurchaseProvider(
        transactionRepository: txRepo,
        authRepository: authRepo,
        secureStorage: storage,
        appConfig: config,
      );

      purchaseProvider.startNewPurchaseIntent(
        product: const ProductEntity(
          idProducto: 10,
          producto: 'Recarga \$10',
          servicio: 'AT-T',
          precio: 10.0,
          idServicio: 25,
          tipoReferencia: 't',
          activo: true,
          logoUrl: '',
        ),
        defaultNumeroCuenta: '8446981266341466',
      );

      addTearDown(() {
        authProvider.dispose();
        purchaseProvider.dispose();
        dioClient.dispose();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppConfig>.value(value: config),
            ChangeNotifierProvider<AuthSessionProvider>.value(
              value: authProvider,
            ),
            ChangeNotifierProvider<PurchaseProvider>.value(
              value: purchaseProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: PurchaseModalSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final dropdownFinder = find.byType(DropdownButtonFormField<String>);
      expect(dropdownFinder, findsOneWidget);
      final dropdownRect = tester.getRect(dropdownFinder);

      final accountTextFinder = find.descendant(
        of: dropdownFinder,
        matching: find.text('8446981266341466'),
      );
      final saldoTextFinder = find.descendant(
        of: dropdownFinder,
        matching: find.text('Saldo: \$1,500.00 MXN'),
      );
      expect(accountTextFinder, findsOneWidget);
      expect(saldoTextFinder, findsOneWidget);

      final accountRect = tester.getRect(accountTextFinder);
      final saldoRect = tester.getRect(saldoTextFinder);
      expect(accountRect.right, lessThanOrEqualTo(dropdownRect.right));
      expect(saldoRect.right, lessThanOrEqualTo(dropdownRect.right));
      expect(saldoRect.top, greaterThan(accountRect.top));

      // Para recarga: teléfono editable y referencia automática rellenada con 1s y bloqueada
      final phoneField = tester.widget<TextFormField>(
        find.byKey(const Key('purchase_phone_field')),
      );
      final refField = tester.widget<TextFormField>(
        find.byKey(const Key('purchase_reference_field')),
      );
      expect(phoneField.enabled, isTrue);
      expect(refField.enabled, isFalse);
      expect(refField.controller?.text, equals('111111111111111'));

      // Abrir el menú desplegable y verificar que las opciones también se muestran sin overflow
      await tester.tap(dropdownFinder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('1234567890123456'), findsWidgets);
    },
  );

  testWidgets(
    'PurchaseModalSheet en servicio (CFE) bloquea teléfono en 1111111111 y valida referencia de solo números (15 a 30) bloqueando letras',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final storage = SecureStorageService(useMemoryOnly: true);
      final config = AppConfig(initialBaseUrl: 'http://localhost:8080');
      final dioClient = DioClient(appConfig: config, secureStorage: storage);

      final authRepo = AuthSessionRepositoryImpl(
        dioClient: dioClient,
        secureStorage: storage,
      );
      final clientRepo = ClientAccountRepositoryImpl(dioClient: dioClient);
      final txRepo = TransactionRepositoryImpl(dioClient: dioClient);

      final authProvider = _TestAuthSessionProvider(
        authRepository: authRepo,
        clientRepository: clientRepo,
        dioClient: dioClient,
        testCuentas: const [
          CuentaBancariaEntity(
            id: 1,
            numeroCuenta: '8446981266341466',
            saldo: 1500.0,
            estatus: 'ACTIVA',
          ),
        ],
      );
      final purchaseProvider = PurchaseProvider(
        transactionRepository: txRepo,
        authRepository: authRepo,
        secureStorage: storage,
        appConfig: config,
      );

      purchaseProvider.startNewPurchaseIntent(
        product: const ProductEntity(
          idProducto: 99,
          producto: 'Pago de Luz CFE',
          servicio: 'CFE',
          precio: 0.0,
          idServicio: 201,
          tipoReferencia: 'n',
          activo: true,
          logoUrl: '',
        ),
        defaultNumeroCuenta: '8446981266341466',
      );

      addTearDown(() {
        authProvider.dispose();
        purchaseProvider.dispose();
        dioClient.dispose();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppConfig>.value(value: config),
            ChangeNotifierProvider<AuthSessionProvider>.value(
              value: authProvider,
            ),
            ChangeNotifierProvider<PurchaseProvider>.value(
              value: purchaseProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: PurchaseModalSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final phoneField = tester.widget<TextFormField>(
        find.byKey(const Key('purchase_phone_field')),
      );
      final refFieldWidget = tester.widget<TextFormField>(
        find.byKey(const Key('purchase_reference_field')),
      );
      expect(phoneField.enabled, isFalse);
      expect(phoneField.controller?.text, equals('1111111111'));
      expect(refFieldWidget.enabled, isTrue);

      // Si intenta ingresar letras, el formatter solo deja pasar números
      await tester.enterText(
        find.byKey(const Key('purchase_reference_field')),
        '12345ABCDE6789012345',
      );
      await tester.pump();
      expect(
        refFieldWidget.controller?.text,
        equals('123456789012345'),
      );
      expect(
        find.textContaining('La referencia del servicio solo debe contener números'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ClientRegistrationScreen valida campo por campo, avanza en 4 etapas bloqueando incompletos y autocompleta por CP',
    (WidgetTester tester) async {
      final params = ClienteRegistrationParams(
        nombre: 'Juan',
        apellidoPaterno: 'Perez',
        apellidoMaterno: 'Lopez',
        fechaNacimiento: DateTime(1998, 5, 20),
        curp: 'PELJ980520HDFRRN01',
        rfc: 'PELJ980520AB1',
        generoId: 1,
        nacionalidadId: 1,
        estadoCivilId: 1,
        correo: 'juan@outlook.com',
        lada: 52,
        numeroTelefono: 5512345678,
        calle: 'Av Reforma',
        noExterior: 100,
        colonia: 'Centro',
        municipio: 'Cuernavaca',
        estado: 'Morelos',
        cp: 62000,
        pais: 'México',
        ocupacion: 'Empleado',
        empresa: 'Empresa SA',
        ingresoMensual: 25000.0,
        password: 'Password123!',
      );
      expect(params.saldoInicial, 500.0);
      expect(params.toJson()['saldoInicial'], 500.0);

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final storage = SecureStorageService(useMemoryOnly: true);
      final config = AppConfig(initialBaseUrl: 'http://localhost:8080');
      final dioClient = DioClient(appConfig: config, secureStorage: storage);
      final authProvider = AuthSessionProvider(
        authRepository: AuthSessionRepositoryImpl(
          dioClient: dioClient,
          secureStorage: storage,
        ),
        clientRepository: ClientAccountRepositoryImpl(dioClient: dioClient),
        dioClient: dioClient,
      );

      addTearDown(() {
        authProvider.dispose();
        dioClient.dispose();
      });

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthSessionProvider>.value(
          value: authProvider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ClientRegistrationScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Etapa 1 visible, cero overflow y sin campo "México" al inicio
      expect(tester.takeException(), isNull);
      expect(find.text('1. Datos Personales'), findsOneWidget);
      expect(find.text('Paso 1 de 4 — Datos Personales'), findsOneWidget);
      expect(find.text('Nacionalidad / País *'), findsNothing);
      expect(find.text('México'), findsNothing);
      expect(find.text('2. Contacto (Correo y Teléfonos)'), findsNothing);

      // Validación uno por uno: escribir valor inválido en Primer Nombre SOLO muestra error de nombre
      await tester.enterText(find.byKey(const Key('reg_nombre_field')), 'Jo');
      await tester.pump();
      expect(
        find.text('El nombre debe tener entre 3 y 52 caracteres (actual: 2)'),
        findsOneWidget,
      );
      expect(find.text('El apellido paterno es obligatorio'), findsNothing);
      expect(find.text('La CURP es obligatoria'), findsNothing);
      expect(find.text('El RFC es obligatorio'), findsNothing);

      // Corregir nombre y presionar Siguiente: bloquea avance y marca SOLO apellido paterno
      await tester.enterText(find.byKey(const Key('reg_nombre_field')), 'Juan');
      await tester.pump();
      final nextBtn = find.byKey(const Key('reg_next_step_button'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('1. Datos Personales'), findsOneWidget);
      expect(find.text('2. Contacto (Correo y Teléfonos)'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('reg_apellido_paterno_field')),
          matching: find.text('El apellido paterno es obligatorio'),
        ),
        findsOneWidget,
      );
      expect(find.text('La CURP es obligatoria'), findsNothing);

      // Llenar todos los campos obligatorios de Etapa 1 y avanzar a Etapa 2
      await tester.enterText(
        find.byKey(const Key('reg_apellido_paterno_field')),
        'Perez',
      );
      await tester.enterText(
        find.byKey(const Key('reg_apellido_materno_field')),
        'Lopez',
      );
      await tester.enterText(
        find.byKey(const Key('reg_curp_field')),
        'PELJ980520HDFRRN01',
      );
      await tester.enterText(
        find.byKey(const Key('reg_rfc_field')),
        'PELJ980520AB1',
      );
      await tester.pump();
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('2. Contacto (Correo y Teléfonos)'), findsOneWidget);

      // Bloquear avance en Etapa 2 vacía
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
      expect(find.text('2. Contacto (Correo y Teléfonos)'), findsOneWidget);
      expect(find.text('3. Domicilio del Titular'), findsNothing);

      // Llenar Etapa 2: la LADA se detecta automáticamente y no se puede editar
      await tester.enterText(
        find.byKey(const Key('reg_correo_field')),
        'juan.perez@outlook.com',
      );
      final ladaInput = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('reg_lada_field')),
          matching: find.byType(TextField),
        ),
      );
      expect(ladaInput.enabled, isFalse);
      expect(ladaInput.readOnly, isTrue);

      await tester.enterText(
        find.byKey(const Key('reg_telefono_field')),
        '4181234567',
      );
      await tester.pump();
      expect(ladaInput.controller?.text, contains('LADA 418'));

      await tester.enterText(
        find.byKey(const Key('reg_telefono_field')),
        '2125551234',
      );
      await tester.pump();
      expect(ladaInput.controller?.text, contains('Estados Unidos'));

      await tester.enterText(
        find.byKey(const Key('reg_telefono_field')),
        '5512345678',
      );
      await tester.pump();
      expect(ladaInput.controller?.text, contains('LADA 55'));

      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('3. Domicilio del Titular'), findsOneWidget);

      // Bloquear avance en Etapa 3 vacía
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
      expect(find.text('3. Domicilio del Titular'), findsOneWidget);
      expect(find.text('4. Datos Laborales y Contraseña Segura'), findsNothing);

      // Capturar CP 37800: autocompleta y bloquea País, Estado y Municipio; deja Colonia y Calle editables
      final cpField = find.byKey(const Key('reg_cp_field'));
      await tester.ensureVisible(cpField);
      await tester.enterText(cpField, '37800');
      await tester.pumpAndSettle();

      expect(find.text('México'), findsOneWidget);
      expect(find.text('Guanajuato'), findsOneWidget);
      expect(find.text('Dolores Hidalgo'), findsOneWidget);
      expect(find.byKey(const Key('reg_colonia_field')), findsOneWidget);

      final paisDropdown = tester.widget<DropdownButton<String>>(
        find.descendant(
          of: find.byKey(const Key('reg_pais_field')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      final estadoDropdown = tester.widget<DropdownButton<String>>(
        find.descendant(
          of: find.byKey(const Key('reg_estado_field')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      final municipioDropdown = tester.widget<DropdownButton<String>>(
        find.descendant(
          of: find.byKey(const Key('reg_municipio_field')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      final coloniaDropdown = tester.widget<DropdownButton<String>>(
        find.descendant(
          of: find.byKey(const Key('reg_colonia_field')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      expect(paisDropdown.onChanged, isNull);
      expect(estadoDropdown.onChanged, isNull);
      expect(municipioDropdown.onChanged, isNull);
      expect(coloniaDropdown.onChanged, isNotNull);

      // Escribir Calle libre y No. Exterior y avanzar a Etapa 4
      final calleField = find.byKey(const Key('reg_calle_field'));
      await tester.ensureVisible(calleField);
      await tester.enterText(calleField, 'Hidalgo');
      final noExtField = find.byKey(const Key('reg_no_exterior_field'));
      await tester.ensureVisible(noExtField);
      await tester.enterText(noExtField, '42');
      await tester.pump();

      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.text('4. Datos Laborales y Contraseña Segura'),
        findsOneWidget,
      );
      expect(find.text('Saldo Inicial de Cuenta (MXN) *'), findsNothing);
      final incomeField = find.byKey(const Key('reg_ingreso_mensual_field'));
      expect(incomeField, findsOneWidget);
      await tester.ensureVisible(incomeField);
      await tester.tap(incomeField);
      await tester.pumpAndSettle();
      expect(find.text('Menor a \$5,000 MXN'), findsOneWidget);
      expect(find.text('Mayor a \$30,000 MXN'), findsOneWidget);
      await tester.tap(find.text('Mayor a \$30,000 MXN').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reg_submit_button')), findsOneWidget);

      // Regresar a Etapa 3 conserva el CP y la calle capturados
      final prevBtn = find.byKey(const Key('reg_prev_step_button'));
      await tester.ensureVisible(prevBtn);
      await tester.tap(prevBtn);
      await tester.pumpAndSettle();

      expect(find.text('3. Domicilio del Titular'), findsOneWidget);
      expect(find.text('37800'), findsOneWidget);
      expect(find.text('Hidalgo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ReciboTransaccionWidget en 360x640 muestra leyenda del producto y UPC alfanumérico de 10 caracteres sin overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const recibo = ComprobanteReciboEntity(
        tituloRecibo: 'PAGO EXITOSO',
        folio: 'folio-recibo-001',
        numeroCuenta: '1234567890123456',
        cuentaCargoEnmascarada: '************3456',
        monto: 100.0,
        moneda: 'MXN',
        estado: 'EXITOSA',
        nombreServicio: 'Telcel',
        nombreProducto: 'Telcel 100',
        logoUrl: '',
        referencia: '5512345678',
        upc: 'K7M2P9X4Q8',
        autorizacion: 'AUT-999111',
        codigoRespuestaProveedor: '00',
        respuestaProveedor: 'TRANSACCION EXITOSA',
        mensajeProveedor: 'TRANSACCION EXITOSA',
        leyenda: 'Incluye llamadas y SMS ilimitados por 15 días.',
      );

      final config = AppConfig(initialBaseUrl: 'http://localhost:8080');
      await tester.pumpWidget(
        ChangeNotifierProvider<AppConfig>.value(
          value: config,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(8),
                child: ReciboTransaccionWidget(recibo: recibo),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('recibo_leyenda_producto')), findsOneWidget);
      expect(
        find.text('Incluye llamadas y SMS ilimitados por 15 días.'),
        findsOneWidget,
      );
      expect(find.text('K7M2P9X4Q8'), findsOneWidget);
    },
  );
}
