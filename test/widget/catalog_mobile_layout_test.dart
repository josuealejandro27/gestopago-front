import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_front/core/config/app_config.dart';
import 'package:gestopago_front/core/network/dio_client.dart';
import 'package:gestopago_front/core/security/secure_storage_service.dart';
import 'package:gestopago_front/core/theme/app_theme.dart';
import 'package:gestopago_front/data/repositories/auth_session_repository_impl.dart';
import 'package:gestopago_front/data/repositories/client_account_repository_impl.dart';
import 'package:gestopago_front/data/repositories/transaction_repository_impl.dart';
import 'package:gestopago_front/domain/entities/product_entity.dart';
import 'package:gestopago_front/domain/repositories/catalog_repository.dart';
import 'package:gestopago_front/presentation/providers/auth_session_provider.dart';
import 'package:gestopago_front/presentation/providers/catalog_provider.dart';
import 'package:gestopago_front/presentation/providers/purchase_provider.dart';
import 'package:gestopago_front/presentation/screens/catalog/catalog_screen.dart';
import 'package:provider/provider.dart';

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
}
