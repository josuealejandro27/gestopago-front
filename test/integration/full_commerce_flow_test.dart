import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_front/core/config/app_config.dart';
import 'package:gestopago_front/core/network/api_endpoints.dart';
import 'package:gestopago_front/core/network/dio_client.dart';
import 'package:gestopago_front/core/security/secure_storage_service.dart';
import 'package:gestopago_front/main.dart';

/// Adaptador HTTP simulado para pruebas de integración y funcionales de los 5 módulos
/// respetando los contratos JSON `ApiResponse<T>` del backend (`prueba`).
class _MockBackendAdapter implements HttpClientAdapter {
  bool simulateSessionReplacedOnNextCall = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;

    if (simulateSessionReplacedOnNextCall &&
        path != ApiEndpoints.authLogin &&
        path != ApiEndpoints.authLogout) {
      return _jsonResponse(
        statusCode: 401,
        body: {
          'code': 'SESION_INVALIDA',
          'message':
              'La sesión no es válida, ha expirado o fue abierta en otro dispositivo',
          'timestamp': '2026-11-24T19:00:00',
          'data': null,
        },
      );
    }

    switch (path) {
      case ApiEndpoints.authLogin:
        return _jsonResponse(
          statusCode: 200,
          body: {
            'code': '200',
            'message': 'Operación exitosa',
            'timestamp': '2026-11-24T19:00:00',
            'data': {
              'token': 'jwt.token.valido.prueba',
              'tipo': 'Bearer',
              'usuarioId': 1,
              'clienteId': 1,
              'correo': 'josue@outlook.com',
              'nombre': 'Josué Hernández',
            },
          },
        );

      case ApiEndpoints.sesionActiva:
        return _jsonResponse(
          statusCode: 200,
          body: {
            'code': '200',
            'message': 'Operación exitosa',
            'timestamp': '2026-11-24T19:00:00',
            'data': {
              'sessionId': 'sess-uuid-1234',
              'usuarioId': 1,
              'correo': 'josue@outlook.com',
              'plataforma': 'FLUTTER_WEB',
              'estado': 'ACTIVA',
              'fechaCreacion': '2026-11-24T18:50:00',
              'fechaExpiracion': '2026-11-25T18:50:00',
              'ultimaActividad': '2026-11-24T19:00:00',
            },
          },
        );

      case ApiEndpoints.otpGenerar:
        return _jsonResponse(
          statusCode: 200,
          body: {
            'code': '200',
            'message': 'Operación exitosa',
            'timestamp': '2026-11-24T19:00:00',
            'data': {
              'desafioId': 'desafio-otp-001',
              'proposito': 'LOGIN',
              'expiraEnSegundos': 300,
              'maxIntentos': 3,
              'codigoSimulado': '654321',
              'mensaje': 'Desafío OTP generado exitosamente.',
            },
          },
        );

      case ApiEndpoints.otpValidar:
        return _jsonResponse(
          statusCode: 200,
          body: {
            'code': '200',
            'message': 'Operación exitosa',
            'timestamp': '2026-11-24T19:00:00',
            'data': {
              'desafioId': 'desafio-otp-001',
              'valido': true,
              'proposito': 'LOGIN',
              'authorizationToken': 'otp-auth-sealed-token-xyz',
              'mensaje': 'Código OTP validado exitosamente',
            },
          },
        );

      case ApiEndpoints.clientesConsultar:
        return _jsonResponse(
          statusCode: 200,
          body: {
            'code': '200',
            'message': 'Operación exitosa',
            'timestamp': '2026-11-24T19:00:00',
            'data': {
              'id': 1,
              'nombre': 'Josué',
              'apellidoPaterno': 'Hernández',
              'apellidoMaterno': 'López',
              'curp': 'HELJ980520HDFRRN09',
              'rfc': 'HELJ980520AB1',
              'correo': 'josue@outlook.com',
              'numeroCuenta': '4444000000000101',
              'saldo': 500.0,
              'activo': true,
            },
          },
        );

      case ApiEndpoints.cuentasBuscar:
        return _jsonResponse(
          statusCode: 200,
          body: {
            'code': '200',
            'message': 'Operación exitosa',
            'timestamp': '2026-11-24T19:00:00',
            'data': {
              'contenido': [
                {
                  'id': 1,
                  'numeroCuenta': '4444000000000101',
                  'saldo': 500.0,
                  'estatus': 'ACTIVA',
                  'clienteId': 1,
                  'nombreCliente': 'Josué Hernández',
                },
              ],
              'pagina': 0,
              'tamano': 20,
              'totalElementos': 1,
              'totalPaginas': 1,
              'esUltima': true,
            },
          },
        );

      case ApiEndpoints.catalogoProductos:
        return _jsonResponse(
          statusCode: 200,
          body: {
            'code': '200',
            'message': 'Operación exitosa',
            'timestamp': '2026-11-24T19:00:00',
            'data': {
              'total': 1,
              'fechaActualizacion': '2026-11-24T18:00:00',
              'productos': [
                {
                  'idproducto': 201,
                  'idservicio': 105,
                  'producto': 'Recarga Telcel 100',
                  'servicio': 'Telcel',
                  'precio': 100.0,
                  'tiporeferencia': 't',
                  'upc': '750100201',
                  'activo': true,
                  'logourl': '',
                },
              ],
            },
          },
        );

      case ApiEndpoints.historialConsultar:
        return _jsonResponse(
          statusCode: 200,
          body: {
            'code': '200',
            'message': 'Operación exitosa',
            'timestamp': '2026-11-24T19:00:00',
            'data': {
              'paginaActual': 0,
              'totalPaginas': 1,
              'totalElementos': 1,
              'elementosPorPagina': 10,
              'transacciones': [
                {
                  'folio': 'folio-hist-001',
                  'idempotencyKey': 'tx-gp-001',
                  'numeroCuenta': '4444000000000101',
                  'monto': 100.0,
                  'estado': 'EXITOSA',
                  'idServicio': 105,
                  'nombreServicio': 'Telcel',
                  'idProducto': 201,
                  'nombreProducto': 'Recarga Telcel 100',
                  'referencia': '5512345678',
                  'folioProveedor': 'GP-789012',
                  'fechaCreacion': '2026-11-24T18:55:00',
                },
              ],
            },
          },
        );

      default:
        return _jsonResponse(
          statusCode: 200,
          body: {
            'code': '200',
            'message': 'OK',
            'timestamp': '2026-11-24T19:00:00',
            'data': {},
          },
        );
    }
  }

  ResponseBody _jsonResponse({
    required int statusCode,
    required Map<String, dynamic> body,
  }) {
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('6.2 y 6.3 Pruebas de Integración y Flujo Funcional Completo', () {
    testWidgets(
      'Flujo E2E: Control de acceso -> Login (Outlook) -> 2FA OTP -> Catálogo -> Detección de Sesión Reemplazada en otro dispositivo',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final storage = SecureStorageService(useMemoryOnly: true);
        final config = AppConfig(initialBaseUrl: 'http://localhost:8080');
        final customDio = Dio(BaseOptions(baseUrl: config.baseUrl));
        final mockAdapter = _MockBackendAdapter();
        customDio.httpClientAdapter = mockAdapter;

        final dioClient = DioClient(
          appConfig: config,
          secureStorage: storage,
          customDio: customDio,
        );

        await tester.pumpWidget(
          GestoPagoCommerceApp(
            appConfig: config,
            secureStorage: storage,
            dioClient: dioClient,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verificar que sin autenticación se protege el acceso mostrando LoginScreen
        expect(find.byKey(const Key('login_submit_button')), findsOneWidget);

        // 2. Ingresar correo Outlook válido y contraseña
        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'josue@outlook.com',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'Seguridad2026!',
        );
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        // 3. Verificar que exige obligatoriamente el Segundo Factor (2FA OTP) antes de mostrar el catálogo
        expect(find.text('Autenticación Multifactor (OTP)'), findsOneWidget);

        // 4. Ingresar el código OTP de 6 dígitos y validar con el servidor
        await tester.enterText(
          find.byKey(const Key('otp_code_field')),
          '654321',
        );
        final verifyBtn = find.byKey(const Key('otp_verify_button'));
        await tester.ensureVisible(verifyBtn);
        await tester.pump();
        await tester.tap(verifyBtn);
        await tester.pumpAndSettle();

        // 5. Verificar que entra al Catálogo de Productos GestoPago y muestra el producto
        expect(find.text('Catálogo Oficial GestoPago'), findsOneWidget);
        expect(find.text('Recarga Telcel 100'), findsOneWidget);

        // 6. Simular que el usuario inicia sesión en otro dispositivo (el servidor devuelve 401 SESION_INVALIDA)
        mockAdapter.simulateSessionReplacedOnNextCall = true;
        await tester.tap(find.text('Actualizar'));
        await tester.pumpAndSettle();

        // 7. Verificar que el acceso anterior deja de estar autorizado y regresa a Login con la alerta de sesión única
        expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
        expect(
          find.textContaining('Control de Sesión Única'),
          findsOneWidget,
        );

        dioClient.dispose();
      },
    );
  });
}
